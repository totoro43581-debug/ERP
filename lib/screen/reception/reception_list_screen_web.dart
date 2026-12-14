// lib/screen/reception/reception_list_screen_web.dart
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_table_style.dart';

class ReceptionListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String receptionId)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ReceptionListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ReceptionListScreenWeb> createState() => _ReceptionListScreenWebState();
}

class _ReceptionListScreenWebState extends State<ReceptionListScreenWeb> {
  Set<String> get _selectedDocs => __selectedDocs ??= {};
  Set<String>? __selectedDocs;

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _areaGroupIndex = 0;
  int _datePresetIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();
  bool get _isDirectInput => _datePresetIndex == 5;

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      selected ? _selectedDocs.add(docId) : _selectedDocs.remove(docId);
    });
  }

  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: 'receptions', docId: docId);
    }
    if (!mounted) return;
    setState(() => _selectedDocs.clear());
  }

  bool _notDeleted(Map<String, dynamic> data) => data['isDeleted'] != true;

  bool _matchQuery(Map<String, dynamic> data) {
    return WebListUtils.matchQuery(
      query: _query,
      candidates: <String>[
        _s(data['project']),
        _s(data['projectName']),
        _s(data['customerName']),
        _s(data['phone1']),
        _s(data['address1']),
        _s(data['address2']),
        _s(data['addressDetail']),
        _s(data['branch']),
        WebListUtils.assignedText(data),
      ],
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    return '${d.year % 100}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  // [+] 상세 정보 팝업 다이얼로그
  void _showDetailPopup(BuildContext context, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            '접수 상세 정보',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _popupRow('지점', _s(data['branch'])),
                  _popupRow('공실여부', _s(data['emptyStatus'])),
                  _popupRow('상담예약일', WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime'])),
                  _popupRow('상담방법', _s(data['consultMethod'])),
                  _popupRow('접수일자', WebListUtils.formatCreatedAt(data)),
                  _popupRow('접수유형', _s(data['receptionSource'] ?? data['receptionType'])),
                  _popupRow('프로젝트명', _s(data['project'] ?? data['projectName'])),
                  _popupRow('동/호수', _s(data['address2'] ?? data['addressDetail'])),
                  _popupRow('평수', _s(data['area'])),
                  _popupRow('고객명', _s(data['customerName'])),
                  _popupRow('연락처', _s(data['phone1'])),
                  _popupRow('상담/계약', WebListUtils.assignedText(data)),
                  _popupRow('메모', _s(data['memo'])),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('닫기', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _popupRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
          ),
          Expanded(
            child: Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(double screenWidth) {
    final bool isNarrow = screenWidth < 1400; // 1400픽셀 미만이면 좁은 화면으로 간주하여 [+] 팝업 제공

    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance
          .collection('receptions')
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('오류 발생'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs;
        final visible = raw
            .where((d) => _notDeleted(d.data() as Map<String, dynamic>))
            .toList();

        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final filteredAll =
        visible.where((d) => _matchQuery(d.data() as Map<String, dynamic>)).toList();
        final rows = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (rows.isEmpty) {
          return const Center(child: Text('표시할 접수 데이터가 없습니다.'));
        }

        Text _nw(String t, {TextAlign a = TextAlign.left}) => Text(
          t,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textAlign: a,
        );

        if (isNarrow) {
          // --- 좁은 화면: 핵심 컬럼 + [+] 버튼 (클릭 시 팝업창) ---
          return DataTable(
            headingRowColor: WebTableStyle.headingRowColor(),
            columnSpacing: 18,
            horizontalMargin: 12,
            headingRowHeight: 44,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 44,
            columns: const [
              DataColumn(label: Text('')), // [+] 버튼
              DataColumn(label: Text('')), // 체크박스
              DataColumn(label: Text('번호')),
              DataColumn(label: Text('고객명')),
              DataColumn(label: Text('연락처')),
              DataColumn(label: Text('프로젝트명')),
              DataColumn(label: Text('접수일자')),
              DataColumn(label: Text('관리')),
            ],
            rows: List.generate(rows.length, (index) {
              final doc = rows[index];
              final data = doc.data() as Map<String, dynamic>;
              final isSelected = _selectedDocs.contains(doc.id);

              final rowData = {...data, 'id': doc.id};
              void goDetail() => widget.onDetailTap?.call(rowData);

              return DataRow(
                selected: isSelected,
                cells: [
                  DataCell(
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 18, color: Colors.black),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => _showDetailPopup(context, data),
                    ),
                  ),
                  DataCell(
                    Checkbox(
                      value: isSelected,
                      onChanged: (v) => _toggleSelection(doc.id, v ?? false),
                    ),
                  ),
                  DataCell(_nw('${total - index}', a: TextAlign.center), onTap: goDetail),
                  DataCell(_nw(_s(data['customerName'])), onTap: goDetail),
                  DataCell(_nw(_s(data['phone1'])), onTap: goDetail),
                  DataCell(_nw(_s(data['project'] ?? data['projectName'])), onTap: goDetail),
                  DataCell(_nw(WebListUtils.formatCreatedAt(data)), onTap: goDetail),
                  DataCell(
                    WebCommonButton.pill(
                      text: '수정',
                      type: WebButtonType.edit,
                      minWidth: 52,
                      height: 28,
                      onPressed: () => widget.onEditTap?.call(doc.id),
                    ),
                  ),
                ],
              );
            }),
          );
        } else {
          // --- 넓은 화면(풀스크린): 모든 컬럼 직접 표시 ( [+] 버튼 없음 ) ---
          return DataTable(
            headingRowColor: WebTableStyle.headingRowColor(),
            columnSpacing: 18,
            horizontalMargin: 12,
            headingRowHeight: 44,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 44,
            columns: const [
              DataColumn(label: Text('')), // 체크박스
              DataColumn(label: Text('번호')),
              DataColumn(label: Text('지점')),
              DataColumn(label: Text('공실여부')),
              DataColumn(label: Text('상담예약일')),
              DataColumn(label: Text('상담방법')),
              DataColumn(label: Text('접수일자')),
              DataColumn(label: Text('접수유형')),
              DataColumn(label: Text('프로젝트명')),
              DataColumn(label: Text('동/호수')),
              DataColumn(label: Text('평수')),
              DataColumn(label: Text('고객명')),
              DataColumn(label: Text('연락처')),
              DataColumn(label: Text('상담/계약')),
              DataColumn(label: Text('관리')),
            ],
            rows: List.generate(rows.length, (index) {
              final doc = rows[index];
              final data = doc.data() as Map<String, dynamic>;
              final isSelected = _selectedDocs.contains(doc.id);

              final rowData = {...data, 'id': doc.id};
              void goDetail() => widget.onDetailTap?.call(rowData);

              return DataRow(
                selected: isSelected,
                cells: [
                  DataCell(
                    Checkbox(
                      value: isSelected,
                      onChanged: (v) => _toggleSelection(doc.id, v ?? false),
                    ),
                  ),
                  DataCell(_nw('${total - index}', a: TextAlign.center), onTap: goDetail),
                  DataCell(_nw(_s(data['branch'])), onTap: goDetail),
                  DataCell(_nw(_s(data['emptyStatus'])), onTap: goDetail),
                  DataCell(
                    _nw(WebListUtils.formatTimestamp(
                      data['reservationDate'] ?? data['reservationDateTime'],
                    )),
                    onTap: goDetail,
                  ),
                  DataCell(_nw(_s(data['consultMethod'])), onTap: goDetail),
                  DataCell(_nw(WebListUtils.formatCreatedAt(data)), onTap: goDetail),
                  DataCell(_nw(_s(data['receptionSource'] ?? data['receptionType'])), onTap: goDetail),
                  DataCell(_nw(_s(data['project'] ?? data['projectName'])), onTap: goDetail),
                  DataCell(_nw(_s(data['address2'] ?? data['addressDetail'])), onTap: goDetail),
                  DataCell(_nw(_s(data['area'])), onTap: goDetail),
                  DataCell(_nw(_s(data['customerName'])), onTap: goDetail),
                  DataCell(_nw(_s(data['phone1'])), onTap: goDetail),
                  DataCell(_nw(WebListUtils.assignedText(data)), onTap: goDetail),
                  DataCell(
                    WebCommonButton.pill(
                      text: '수정',
                      type: WebButtonType.edit,
                      minWidth: 56,
                      height: 28,
                      onPressed: () => widget.onEditTap?.call(doc.id),
                    ),
                  ),
                ],
              );
            }),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        return WebListScaffold(
          limit: _limit,
          onLimitChanged: (v) => setState(() => _limit = v),
          searchHint: '검색',
          onSearchChanged: (v) => setState(() => _query = v),
          onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
          showRegisterButton: true,
          onRegisterTap: widget.onRegisterTap,
          filters: _buildFilters(),
          childTable: _buildTable(screenWidth),
        );
      },
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _MiniToggleGroup(
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => setState(() => _spaceGroupIndex = i),
        ),
        _MiniToggleGroup(
          labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
          selectedIndex: _areaGroupIndex,
          onChanged: (i) => setState(() => _areaGroupIndex = i),
        ),
        _MiniToggleGroup(
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            setState(() {
              _datePresetIndex = i;
              if (!_isDirectInput) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_isDirectInput) ...[
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (d != null) setState(() => _fromDate = d);
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (d != null) setState(() => _toDate = d);
            },
          ),
          WebCommonButton.pill(
            text: '조회',
            onPressed: () {},
            type: WebButtonType.neutral,
            minWidth: 56,
            height: 28,
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------
// UI components
// ------------------------------------------------------------
class _MiniToggleGroup extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _MiniToggleGroup({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return SingleChildScrollView(scrollDirection:Axis.horizontal, primary:false, child:ToggleButtons(
      isSelected: isSelected,
      onPressed: onChanged,
      borderRadius: BorderRadius.circular(6),
      constraints: const BoxConstraints(minHeight: 28),
      borderWidth: 1,
      borderColor: const Color(0xFFDCEEFF),
      selectedBorderColor: const Color(0xFF000000),
      fillColor: Colors.white,
      selectedColor: Colors.black,
      color: const Color(0xFF000000),
      children: labels
          .map(
            (t) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            t,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      )
          .toList(),)
    );
  }
}

class _MiniBoxButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final VoidCallback onTap;

  const _MiniBoxButton({
    required this.text,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFDCEEFF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFDCEEFF), width: 1),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: enabled ? Colors.black87 : const Color(0xFF000000),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.calendar_today,
              size: 16,
              color: enabled ? Colors.black54 : const Color(0xFF000000),
            ),
          ],
        ),
      ),
    );
  }
}
