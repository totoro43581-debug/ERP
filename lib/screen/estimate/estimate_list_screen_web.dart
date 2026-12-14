// lib/screen/estimate/estimate_list_screen_web.dart
// ===================================================================
// 견적 리스트 (Web) — 화이트 테마 + "풀스크린 유동폭" 구현
// ===================================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/service/soft_delete_service.dart';

class EstimateListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String estimateId)? onEditTap;

  const EstimateListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
  });

  @override
  State<EstimateListScreenWeb> createState() => _EstimateListScreenWebState();
}

class _EstimateListScreenWebState extends State<EstimateListScreenWeb> {
  static const String kCollection = 'estimates';

  final Set<String> _selectedDocs = {};

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _datePresetIndex = 0;
  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();

  Text _nw(String text, {TextAlign align = TextAlign.left}) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
      style: const TextStyle(fontSize: 13),
    );
  }

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      if (selected) {
        _selectedDocs.add(docId);
      } else {
        _selectedDocs.remove(docId);
      }
    });
  }

  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: kCollection, docId: docId);
    }
    if (!mounted) return;
    setState(() => _selectedDocs.clear());
  }

  bool _notDeleted(Map<String, dynamic> data) => (data['isDeleted'] == true) ? false : true;

  bool _matchQuery(Map<String, dynamic> data) {
    return WebListUtils.matchQuery(
      query: _query,
      candidates: <String>[
        _s(data['customerName']),
        _s(data['phone1'] ?? data['phone']),
        _s(data['address1']),
        _s(data['address2']),
        _s(data['address']),
        _s(data['projectName']),
        _s(data['managerName']),
        _s(data['estimateNo']),
        _s(data['email']),
      ],
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    final init = initial ?? DateTime(now.year, now.month, now.day);
    return showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    final yy = (d.year % 100).toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yy-$mm-$dd';
  }

  Widget _filters() {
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
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            setState(() {
              _datePresetIndex = i;
              if (_datePresetIndex != 5) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_datePresetIndex == 5) ...[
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

  static const double _minWidth = 1630;

  Map<int, TableColumnWidth> _colWidths() {
    return const <int, TableColumnWidth>{
      0: FixedColumnWidth(42),
      1: FixedColumnWidth(60),
      2: FixedColumnWidth(110),
      3: FixedColumnWidth(140),
      4: FlexColumnWidth(2),
      5: FixedColumnWidth(180),
      6: FlexColumnWidth(3),
      7: FixedColumnWidth(70),
      8: FixedColumnWidth(100),
      9: FixedColumnWidth(120),
      10: FixedColumnWidth(120),
      11: FixedColumnWidth(130),
      12: FixedColumnWidth(140),
    };
  }

  Widget _th(String text, {TextAlign align = TextAlign.left}) {
    return Container(
      height: 44,
      alignment: align == TextAlign.center ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        textAlign: align,
      ),
    );
  }

  Widget _td(Widget child, {TextAlign align = TextAlign.left}) {
    return Container(
      height: 44,
      alignment: align == TextAlign.center ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: child,
    );
  }

  TableRow _dividerRow() {
    return const TableRow(children: [
      _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(),
      _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(), _RowDivider(),
    ]);
  }

  Widget _buildTable() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from(kCollection)
          .stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('오류 발생: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!;
        final visible = raw.where((data) => _notDeleted(data)).toList();

        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a);
          final B = WebListUtils.pickCreatedAt(b);
          return B.compareTo(A);
        });

        final filteredAll = visible.where((data) => _matchQuery(data)).toList();
        final filtered = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (filtered.isEmpty) {
          return const Center(child: Text('표시할 견적 데이터가 없습니다.'));
        }

        final rows = <TableRow>[];

        rows.add(
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF5F6F8)),
            children: [
              _th('', align: TextAlign.center),
              _th('번호', align: TextAlign.center),
              _th('고객명'),
              _th('연락처'),
              _th('견적서'),
              _th('이메일'),
              _th('주소'),
              _th('면적', align: TextAlign.center),
              _th('매니저'),
              _th('공사시작일'),
              _th('공사마감일'),
              _th('등록일'),
              _th('관리', align: TextAlign.center),
            ],
          ),
        );

        rows.add(_dividerRow());

        for (int i = 0; i < filtered.length; i++) {
          final data = filtered[i];
          final docId = _s(data['id']);
          final isSelected = _selectedDocs.contains(docId);

          final customerName = _s(data['customerName']);
          final phone = _s(data['phone1'] ?? data['phone']);
          final estimateTitle = _s(data['estimateTitle'] ?? data['estimateNo'] ?? data['estimateName']);
          final email = _s(data['email']);

          final address = _s(data['address1']).isNotEmpty
              ? '${_s(data['address1'])} ${_s(data['address2'])}'.trim()
              : _s(data['address']);

          final area = _s(data['area']).isNotEmpty
              ? _s(data['area'])
              : (() {
            final s = _s(data['areaSupply']);
            final e = _s(data['areaExclusive']);
            if (s.isEmpty && e.isEmpty) return '';
            if (s.isNotEmpty && e.isNotEmpty) return '$s/$e';
            return s.isNotEmpty ? s : e;
          })();

          final managerName = _s(data['managerName'] ?? data['manager']);
          final startDate = _s(data['constructionStart'] ?? data['startDate']);
          final endDate = _s(data['constructionEnd'] ?? data['endDate']);
          final createdAtText = WebListUtils.formatCreatedAt(data);

          void goEdit() => widget.onEditTap?.call(docId);

          rows.add(
            TableRow(
              decoration: BoxDecoration(color: isSelected ? const Color(0xFFF3F4FF) : Colors.white),
              children: [
                _td(
                  Checkbox(
                    value: isSelected,
                    onChanged: (v) => _toggleSelection(docId, v ?? false),
                  ),
                  align: TextAlign.center,
                ),
                _td(_nw('${total - i}', align: TextAlign.center), align: TextAlign.center),
                _td(_nw(customerName)),
                _td(_nw(phone)),
                _td(_nw(estimateTitle)),
                _td(_nw(email)),
                _td(_nw(address)),
                _td(_nw(area, align: TextAlign.center), align: TextAlign.center),
                _td(_nw(managerName)),
                _td(_nw(startDate)),
                _td(_nw(endDate)),
                _td(_nw(createdAtText)),
                _td(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      WebCommonButton.pill(
                        text: '계약',
                        onPressed: () {},
                        type: WebButtonType.neutral,
                        minWidth: 52,
                        height: 28,
                      ),
                      const SizedBox(width: 6),
                      WebCommonButton.pill(
                        text: '수정',
                        onPressed: goEdit,
                        type: WebButtonType.edit,
                        minWidth: 52,
                        height: 28,
                      ),
                    ],
                  ),
                  align: TextAlign.center,
                ),
              ],
            ),
          );

          rows.add(_dividerRow());
        }

        return ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _minWidth),
          child: Table(
            columnWidths: _colWidths(),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: rows,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      minContentWidth: _minWidth,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: true,
      onRegisterTap: () => widget.onRegisterTap?.call(),
      filters: _filters(),
      childTable: _buildTable(),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: const Color(0xFFE5E7EB));
  }
}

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
