// lib/screen/consultation/consultation_list_screen_web.dart
// ===================================================================
// 상담 리스트 (Web)
//
// ✅ 목표
// - "상담"은 consultations 컬렉션이 아니라,
//   receptions 컬렉션 중 "배정(담당자 존재)된 건"만 상담으로 취급한다.
// ===================================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/service/soft_delete_service.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_table_style.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ConsultationListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap; // 호환용(사용 안함)
  final void Function(String docId)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ConsultationListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ConsultationListScreenWeb> createState() => _ConsultationListScreenWebState();
}

class _ConsultationListScreenWebState extends State<ConsultationListScreenWeb> {
  static const String kCollection = 'receptions';

  final Set<String> _selectedDocs = {};

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _datePresetIndex = 0;
  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();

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
      await SoftDeleteService.softDelete(
        collection: kCollection,
        docId: docId,
      );
    }
    setState(() => _selectedDocs.clear());
  }

  bool _notDeleted(Map<String, dynamic> data) {
    return (data['isDeleted'] == true) ? false : true;
  }

  Text _nw(String text, {TextAlign align = TextAlign.left}) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
    );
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
              if (i != 5) {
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

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: false,
      onRegisterTap: null,
      filters: _filters(),
      childTable: StreamBuilder<List<Map<String, dynamic>>>(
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

          final assignedAll = visible
              .where((data) => WebListUtils.isAssigned(data))
              .where((data) => _matchQuery(data))
              .toList();

          final total = assignedAll.length;
          final assigned = assignedAll.take(_limit).toList();

          if (assigned.isEmpty) {
            return const Center(child: Text('표시할 상담(배정) 데이터가 없습니다.'));
          }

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
            rows: List.generate(assigned.length, (index) {
              final data = assigned[index];
              final docId = _s(data['id']);
              final isSelected = _selectedDocs.contains(docId);

              final rowData = <String, dynamic>{
                ...data,
                'id': docId,
              };

              void goEdit() => widget.onEditTap?.call(docId);
              void goDetail() => widget.onDetailTap?.call(rowData);

              return DataRow(
                selected: isSelected,
                cells: [
                  DataCell(
                    Checkbox(
                      value: isSelected,
                      onChanged: (v) => _toggleSelection(docId, v ?? false),
                    ),
                  ),
                  DataCell(_nw('${total - index}', align: TextAlign.center), onTap: goDetail),
                  DataCell(_nw(_s(data['branch'])), onTap: goDetail),
                  DataCell(_nw(_s(data['emptyStatus'])), onTap: goDetail),
                  DataCell(
                    _nw(WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime'])),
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
                      onPressed: goEdit,
                      minWidth: 60,
                      height: 30,
                      type: WebButtonType.edit,
                    ),
                  ),
                ],
              );
            }),
          );
        },
      ),
    );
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
