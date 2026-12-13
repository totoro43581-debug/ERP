// lib/screen/estimate/estimate_list_screen_web.dart
// ===================================================================
// 견적 리스트 (Web) — 화이트 테마 + "풀스크린 유동폭" 구현
//
// ✅ 수정3차(이번, 핵심):
// - DataTable은 남는 폭을 컬럼에 분배하지 못해 "유동/꽉참"이 깨짐
// - 해결: Table(FlexColumnWidth) 기반 커스텀 테이블로 교체
//   1) 견적서/주소 컬럼을 Flex로 설정 → 풀스크린에서 남는 폭 흡수
//   2) 작은 화면일 때만 가로 스크롤: minContentWidth를 최소폭 기준으로 설정
// - 체크박스/삭제/검색/등록/필터 구조는 기존 유지
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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

  int _spaceGroupIndex = 0; // 전체/주거/상업 (UI만)
  int _datePresetIndex = 0; // 전체/오늘/7일/30일/이번달/직접입력 (UI만)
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

  // -------------------------------------------------------------------
  // ✅ 커스텀 테이블(유동폭) 구성
  // - FlexColumnWidth로 "주소/견적서"가 남는 폭을 먹음
  // - 고정폭 컬럼은 FixedColumnWidth
  // -------------------------------------------------------------------

  // 최소폭(작아졌을 때 이 값 밑이면 스크롤이 생기도록)
  // 체크(42) + 번호(60) + 고객명(110) + 연락처(140) + 이메일(180) +
  // 면적(70) + 매니저(100) + 시작(120) + 마감(120) + 등록일(130) + 관리(140)
  // + (견적서/주소 flex 최소를 고려한 여유 420)
  static const double _minWidth = 1630;

  Map<int, TableColumnWidth> _colWidths() {
    return const <int, TableColumnWidth>{
      0: FixedColumnWidth(42),   // 체크
      1: FixedColumnWidth(60),   // 번호
      2: FixedColumnWidth(110),  // 고객명
      3: FixedColumnWidth(140),  // 연락처
      4: FlexColumnWidth(2),     // 견적서(유동)
      5: FixedColumnWidth(180),  // 이메일
      6: FlexColumnWidth(3),     // 주소(유동)
      7: FixedColumnWidth(70),   // 면적
      8: FixedColumnWidth(100),  // 매니저
      9: FixedColumnWidth(120),  // 공사시작일
      10: FixedColumnWidth(120), // 공사마감일
      11: FixedColumnWidth(130), // 등록일
      12: FixedColumnWidth(140), // 관리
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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(kCollection).snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('오류 발생: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs.toList();
        final visible = raw.where((d) => _notDeleted(d.data() as Map<String, dynamic>)).toList();

        // createdAt desc
        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final filteredAll = visible.where((d) => _matchQuery(d.data() as Map<String, dynamic>)).toList();
        final filtered = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (filtered.isEmpty) {
          return const Center(child: Text('표시할 견적 데이터가 없습니다.'));
        }

        final rows = <TableRow>[];

        // 헤더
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

        // 헤더 하단 라인
        rows.add(_dividerRow());

        // 바디
        for (int i = 0; i < filtered.length; i++) {
          final doc = filtered[i];
          final data = doc.data() as Map<String, dynamic>;
          final isSelected = _selectedDocs.contains(doc.id);

          final customerName = _s(data['customerName']);
          final phone = _s(data['phone1'] ?? data['phone']);
          final estimateTitle = _s(data['estimateTitle'] ?? data['estimateNo'] ?? data['estimateName']);
          final email = _s(data['email']);

          final address = _s(data['address1']).isNotEmpty
              ? '${_s(data['address1'])} ${_s(data['address2'])}'.trim()
              : _s(data['address']);

          // 면적: area(기존) or areaSupply/areaExclusive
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

          void goEdit() => widget.onEditTap?.call(doc.id);

          rows.add(
            TableRow(
              decoration: BoxDecoration(color: isSelected ? const Color(0xFFF3F4FF) : Colors.white),
              children: [
                _td(
                  Checkbox(
                    value: isSelected,
                    onChanged: (v) => _toggleSelection(doc.id, v ?? false),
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

          // 행 하단 라인
          rows.add(_dividerRow());
        }

        // ✅ 핵심: 작은 화면일 때만 가로 스크롤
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
    // ✅ minContentWidth를 "최소폭"으로만 걸어줌
    // 풀스크린(예: 1920)에서는 스크롤 없이 꽉 차고,
    // 작은 화면에서만 스크롤이 생깁니다.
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

// ===================================================================
// UI 컴포넌트
// ===================================================================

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
