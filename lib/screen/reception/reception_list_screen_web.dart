// lib/screen/reception/reception_list_screen_web.dart
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

import 'package:hoho/widget/list/web_list_utils.dart';
import 'reception_grid.dart';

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
      await SoftDeleteService.softDelete(
          collection: 'receptions', docId: docId);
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

  Widget _buildTable(double screenWidth) {
    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance
          .collection('receptions')
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('오류 발생'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs;
        final visible = raw
            .where((d) => _notDeleted(d.data() as Map<String, dynamic>))
            .toList();

        visible.sort((a, b) {
          final A =
              WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B =
              WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final filteredAll = visible
            .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
            .toList();
        final rows = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (rows.isEmpty) {
          return const Center(child: Text('표시할 접수 데이터가 없습니다.'));
        }

        return ReceptionGrid(
            width: screenWidth,
            selected: _selectedDocs,
            onSelect: _toggleSelection,
            onEdit: widget.onEditTap,
            onDetail: widget.onDetailTap,
            entries: List.generate(rows.length, (i) {
              final doc = rows[i];
              final data = doc.data() as Map<String, dynamic>;
              return (
                id: doc.id,
                data: {...data, 'id': doc.id},
                values: <String, String>{
                  '번호': (total - i).toString(),
                  '지점': _s(data['branch']),
                  '공실여부': _s(data['emptyStatus']),
                  '상담예약일': WebListUtils.formatTimestamp(
                      data['reservationDate'] ?? data['reservationDateTime']),
                  '상담방법': _s(data['consultMethod']),
                  '접수일자': WebListUtils.formatCreatedAt(data),
                  '접수유형': _s(data['receptionSource'] ?? data['receptionType']),
                  '프로젝트명': _s(data['project'] ?? data['projectName']),
                  '동/호수': _s(data['address2'] ?? data['addressDetail']),
                  '평수': _s(data['area']),
                  '고객명': _s(data['customerName']),
                  '연락처': _s(data['phone1']),
                  '상담/계약': WebListUtils.assignedText(data),
                  '메모': _s(data['memo']),
                }
              );
            }));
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
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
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
    final isSelected =
        List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        primary: false,
        child: ToggleButtons(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    t,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              )
              .toList(),
        ));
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
