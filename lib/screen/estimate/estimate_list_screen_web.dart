// lib/screen/estimate/estimate_list_screen_web.dart
// ===================================================================
// 견적 리스트 (Web) — 2번 이미지 레이아웃(화이트) + B안(TopBar+Table 동일 가로 스크롤)
//
// ✅ 목표
// - 접수/상담과 동일한 리스트 프레임(WebListScaffoldUnifiedScroll) 사용
// - TopBar(삭제/limit/필터/검색/등록) + 테이블이 동일 가로 스크롤 공유
// - 2번 이미지 레이아웃 구성요소를 화이트 테마로 반영
//   (다크모드 제외, 버튼/칩/정렬 아이콘/컬럼 구성 중심)
//
// ✅ 수정1차(이번):
// - estimates 컬렉션 Stream 로드
// - 소프트삭제 SoftDeleteService 사용(접수/상담과 동일)
// - DataCell 텍스트 1줄 고정(ellipsis) + 테이블 minWidth=2000
// - 정렬 아이콘(▲▼)은 UI만(정렬 로직은 다음 단계에서)
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/web_table_style.dart';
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

  // ✅ 2번 이미지 필터 UI(현재는 UI만, 기능은 다음 단계)
  int _spaceGroupIndex = 0; // 전체/주거/상업
  int _datePresetIndex = 0; // 전체/오늘/7일/30일/이번달/직접입력/...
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
        _s(data['phone1']),
        _s(data['address1']),
        _s(data['address2']),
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
    // ✅ 2번 이미지 느낌(칩/그룹 버튼) - 화이트 테마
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

  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(kCollection).snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('오류 발생: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs.toList();

        final visible = raw.where((d) => _notDeleted(d.data() as Map<String, dynamic>)).toList();

        // createdAt desc (없으면 0)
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

        // ✅ TopBar와 동일 폭 기준으로 맞춤
        const double tableMinWidth = 2000;

        return ConstrainedBox(
          constraints: const BoxConstraints(minWidth: tableMinWidth),
          child: DataTable(
            headingRowColor: WebTableStyle.headingRowColor(),
            columnSpacing: 18,
            horizontalMargin: 12,
            headingRowHeight: 44,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 44,
            columns: const [
              DataColumn(label: Text('')),
              DataColumn(label: Text('번호')),
              DataColumn(label: Text('고객명')),
              DataColumn(label: Text('연락처')),
              DataColumn(label: Text('견적서')),
              DataColumn(label: Text('이메일')),
              DataColumn(label: Text('주소')),
              DataColumn(label: Text('면적')),
              DataColumn(label: Text('매니저')),
              DataColumn(label: Text('공사시작일')),
              DataColumn(label: Text('공사마감일')),
              DataColumn(label: Text('등록일')),
              DataColumn(label: Text('관리')),
            ],
            rows: List.generate(filtered.length, (index) {
              final doc = filtered[index];
              final data = doc.data() as Map<String, dynamic>;
              final isSelected = _selectedDocs.contains(doc.id);

              // 안전 매핑(필드 없으면 빈 값)
              final customerName = _s(data['customerName']);
              final phone1 = _s(data['phone1']);
              final estimateTitle = _s(data['estimateTitle'] ?? data['estimateNo'] ?? data['estimateName']);
              final email = _s(data['email']);
              final address = _s(data['address1']).isNotEmpty
                  ? '${_s(data['address1'])} ${_s(data['address2'])}'.trim()
                  : _s(data['address']);
              final area = _s(data['area']);
              final managerName = _s(data['managerName'] ?? data['manager']);
              final startDate = _s(data['constructionStart'] ?? data['startDate']);
              final endDate = _s(data['constructionEnd'] ?? data['endDate']);
              final createdAtText = WebListUtils.formatCreatedAt(data);

              void goEdit() => widget.onEditTap?.call(doc.id);

              return DataRow(
                selected: isSelected,
                cells: [
                  DataCell(
                    Checkbox(
                      value: isSelected,
                      onChanged: (v) => _toggleSelection(doc.id, v ?? false),
                    ),
                  ),
                  DataCell(_nw('${total - index}', align: TextAlign.center)),
                  DataCell(_nw(customerName)),
                  DataCell(_nw(phone1)),
                  DataCell(_nw(estimateTitle)),
                  DataCell(_nw(email)),
                  DataCell(_nw(address)),
                  DataCell(_nw(area, align: TextAlign.center)),
                  DataCell(_nw(managerName)),
                  DataCell(_nw(startDate)),
                  DataCell(_nw(endDate)),
                  DataCell(_nw(createdAtText)),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WebCommonButton.pill(
                          text: '계약',
                          onPressed: () {},
                          type: WebButtonType.neutral,
                          minWidth: 56,
                          height: 28,
                        ),
                        const SizedBox(width: 8),
                        WebCommonButton.pill(
                          text: '수정',
                          onPressed: goEdit,
                          type: WebButtonType.edit,
                          minWidth: 56,
                          height: 28,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ 2번 이미지처럼 "등록 버튼 + 삭제 + 필터 + 검색" 포함
    return WebListScaffoldUnifiedScroll(
      minContentWidth: 2000,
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
// UI 컴포넌트 (접수/상담과 동일 스타일 계열)
// ===================================================================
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
