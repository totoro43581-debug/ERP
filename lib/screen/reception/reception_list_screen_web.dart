// lib/screen/reception/reception_list_screen_web.dart
import 'package:cloud_firestore/cloud_firestore.dart';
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
  final Set<String> _selectedDocs = {};
  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _areaGroupIndex = 0;
  int _datePresetIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();
  bool get _isDirectInput => _datePresetIndex == 5;

  // ------------------------------------------------------------
  // selection / delete
  // ------------------------------------------------------------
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

  // ------------------------------------------------------------
  // date helpers
  // ------------------------------------------------------------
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

  // ------------------------------------------------------------
  // table
  // ------------------------------------------------------------
  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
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

        // ✅ minWidth 강제 제거 (상담과 동일)
        return DataTable(
          headingRowColor: WebTableStyle.headingRowColor(),
          columnSpacing: 18,
          horizontalMargin: 12,
          headingRowHeight: 44,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 44,
          columns: const [
            DataColumn(label: Text('')),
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
      },
    );
  }

  // ------------------------------------------------------------
  // build
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      // ✅ minContentWidth 제거 (상담/견적과 동일 정책)
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: true,
      onRegisterTap: widget.onRegisterTap,
      filters: _buildFilters(),
      childTable: _buildTable(),
    );
  }

  // ------------------------------------------------------------
  // filters
  // ------------------------------------------------------------
  Widget _buildFilters() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniToggleGroup(
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => setState(() => _spaceGroupIndex = i),
        ),
        const SizedBox(width: 10),
        _MiniToggleGroup(
          labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
          selectedIndex: _areaGroupIndex,
          onChanged: (i) => setState(() => _areaGroupIndex = i),
        ),
        const SizedBox(width: 10),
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
          const SizedBox(width: 10),
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (d != null) setState(() => _fromDate = d);
            },
          ),
          const SizedBox(width: 8),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (d != null) setState(() => _toDate = d);
            },
          ),
          const SizedBox(width: 8),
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

    return ToggleButtons(
      isSelected: isSelected,
      onPressed: onChanged,
      borderRadius: BorderRadius.circular(6),
      constraints: const BoxConstraints(minHeight: 28),
      borderWidth: 1,
      borderColor: const Color(0xFFCBD5E1),
      selectedBorderColor: const Color(0xFF111827),
      fillColor: Colors.white,
      selectedColor: Colors.black,
      color: const Color(0xFF111827),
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
          .toList(),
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
          color: enabled ? Colors.white : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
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
                color: enabled ? Colors.black87 : const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.calendar_today,
              size: 16,
              color: enabled ? Colors.black54 : const Color(0xFF9CA3AF),
            ),
          ],
        ),
      ),
    );
  }
}
