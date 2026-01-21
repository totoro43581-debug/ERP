// lib/screen/consultation/consultation_list_screen_web.dart
// ===================================================================
// 상담 리스트 (Web)
//
// ✅ 목표
// - "상담"은 consultations 컬렉션이 아니라,
//   receptions 컬렉션 중 "배정(담당자 존재)된 건"만 상담으로 취급한다.
//
// ✅ 수정3차(누적):
//   1) 접수/상담 리스트 UI 완전 동일화: 체크박스 컬럼 추가
//   2) 삭제 버튼 동일 노출 + 선택 없으면 비활성
//   3) "전체" 텍스트 제거(공통 스캐폴드 수정2차 반영)
//   4) 갯수 10/25/50/100 실제 limit 적용
//
// ✅ 수정4차:
//   - 수정버튼 제외 클릭 = 상세(onDetailTap)
//   - 수정버튼만 수정(onEditTap)
//
// ✅ 수정5차:
//   1) 상담 삭제 "실삭제(batch.delete)" 금지 → 소프트삭제로 통일(접수와 동일)
//   2) 서버 limit을 먼저 자르면 '배정건'이 뒤에 있을 때 리스트가 비어보일 수 있음
//      → 서버 limit 제거, 클라이언트에서: 정렬 → 배정필터 → 검색 → take(limit)
//   3) isDeleted 필드가 null인 문서도 노출되도록 처리(null/false=표시, true=숨김)
//
// ✅ 수정6차:
//   - 접수 리스트 표준 유틸(WebListUtils) + 테이블 스타일(WebTableStyle) 적용
//   - formatTimestamp/pickCreatedAt/matchQuery 중복 제거
//
// ✅ 수정7차(이번, 경량화):
//   - DateFormat 직접 사용 제거 → WebListUtils.formatCreatedAt() 사용
//   - 배정 판정/담당자 표기 로직(_isAssigned/_assignedText) 제거 → WebListUtils로 통일
//   - 결과: Screen 파일은 "UI/흐름"만 남기고, 반복 로직은 utils로 이동
//
// ✅ 수정8차(이번, B안 통합 가로 스크롤/오버플로우 해결):
//   - WebListScaffold → WebListScaffoldUnifiedScroll 로 교체(TopBar+Table 같은 가로 스크롤)
//   - DataTable을 ConstrainedBox(minWidth: 2000)로 고정(접수와 동일 기준)
//   - 모든 DataCell 텍스트를 1줄 고정(softWrap=false + ellipsis)로 통일 → 세로 찢김/RenderFlex overflow 제거
//
// ✅ 수정9차(이번, 필터 복구 + 풀스크린 정책 정리):
//   1) 상담 화면에도 주거/상업/기간 필터를 TopBar(filters 슬롯)로 복구
//   2) minContentWidth:2000 / tableMinWidth:2000 강제 제거 (풀스크린에서 불필요한 가로 스크롤 방지)
//   3) 기존 로직(배정건만/소프트삭제/정렬/검색/limit)은 그대로 유지
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:hoho/service/soft_delete_service.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_table_style.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ConsultationListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap; // 호환용(사용 안함)
  final void Function(String docId)? onEditTap;

  // ✅ 수정4차: 상세 진입 콜백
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
  // ✅ 상담은 receptions 컬렉션(배정건만 필터)로 통일
  static const String kCollection = 'receptions';

  // 체크 선택(삭제 대상)
  final Set<String> _selectedDocs = {};

  // WebListScaffold에서 내려오는 limit / 검색어
  int _limit = 25;
  String _query = '';

  // ✅ 수정9차: 상담 필터 UI 복구(주거/상업 + 기간)
  int _spaceGroupIndex = 0; // 전체/주거/상업 (UI만, 기능은 추후 연결 가능)
  int _datePresetIndex = 0; // 전체/오늘/7일/30일/이번달/직접입력 (UI만)
  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();

  // ✅ 수정6차: 검색은 WebListUtils.matchQuery 사용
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
        // ✅ 수정7차: 담당자 표기 공통화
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

  // ============================================================
  // ✅ 수정5차: 실삭제 금지 → 소프트삭제로 통일(접수와 동일)
  // ============================================================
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
    // ✅ 수정5차: isDeleted == true 만 숨김, null/false는 표시
    return (data['isDeleted'] == true) ? false : true;
  }

  // ✅ 수정8차: 1줄 고정 텍스트(세로 찢김 방지)
  Text _nw(String text, {TextAlign align = TextAlign.left}) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
    );
  }

  // ✅ 수정9차: 필터 UI (접수/견적과 동일 계열)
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
      // ✅ 수정9차: 2000 강제 제거(풀스크린에서 불필요한 가로 스크롤 방지)
      // minContentWidth: 2000,  <-- 제거

      // 상단 공통 프레임(갯수/검색/삭제버튼)
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),

      // ✅ 선택 없으면 삭제 비활성
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,

      // 상담 리스트는 등록 버튼 없음
      showRegisterButton: false,
      onRegisterTap: null,

      // ✅ 수정9차: 상담도 filters 슬롯 사용(버튼 복구)
      filters: _filters(),

      childTable: StreamBuilder<QuerySnapshot>(
        // ✅ 수정5차: 서버 limit 제거(배정건이 뒤에 있어도 항상 잡히게)
        stream: FirebaseFirestore.instance.collection(kCollection).snapshots(includeMetadataChanges: true),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('오류 발생: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final raw = snapshot.data!.docs.toList();

          // ✅ 수정5차: isDeleted 필터(클라)
          final visible = raw.where((d) => _notDeleted(d.data() as Map<String, dynamic>)).toList();

          // ✅ 수정5차: createdAt 기준 내림차순 정렬(클라)
          visible.sort((a, b) {
            final A = WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
            final B = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
            return B.compareTo(A);
          });

          // ✅ 상담=배정건만 + 검색
          final assignedAll = visible
          // ✅ 수정7차: 배정 판정 공통화
              .where((d) => WebListUtils.isAssigned(d.data() as Map<String, dynamic>))
              .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
              .toList();

          final total = assignedAll.length;

          // ✅ 수정5차: 화면 표시용 limit 적용(클라)
          final assigned = assignedAll.take(_limit).toList();

          if (assigned.isEmpty) {
            return const Center(child: Text('표시할 상담(배정) 데이터가 없습니다.'));
          }

          // ✅ 수정9차: 테이블 minWidth=2000 강제 제거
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
              final doc = assigned[index];
              final data = doc.data() as Map<String, dynamic>;
              final isSelected = _selectedDocs.contains(doc.id);

              // ✅ 상세 진입용 rowData (id 포함)
              final rowData = <String, dynamic>{
                ...data,
                'id': doc.id,
              };

              // ✅ 수정4차: 수정 버튼만 edit
              void goEdit() => widget.onEditTap?.call(doc.id);

              // ✅ 수정4차: 나머지 클릭은 detail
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

                  // ===== 여기부터 전부 onTap: goDetail (1줄 고정 텍스트) =====
                  DataCell(_nw('${total - index}', align: TextAlign.center), onTap: goDetail),
                  DataCell(_nw(_s(data['branch'])), onTap: goDetail),
                  DataCell(_nw(_s(data['emptyStatus'])), onTap: goDetail),
                  DataCell(
                    _nw(WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime'])),
                    onTap: goDetail,
                  ),
                  DataCell(_nw(_s(data['consultMethod'])), onTap: goDetail),

                  // ✅ 수정7차: DateFormat 직접 사용 제거
                  DataCell(_nw(WebListUtils.formatCreatedAt(data)), onTap: goDetail),

                  DataCell(_nw(_s(data['receptionSource'] ?? data['receptionType'])), onTap: goDetail),
                  DataCell(_nw(_s(data['project'] ?? data['projectName'])), onTap: goDetail),
                  DataCell(_nw(_s(data['address2'] ?? data['addressDetail'])), onTap: goDetail),
                  DataCell(_nw(_s(data['area'])), onTap: goDetail),
                  DataCell(_nw(_s(data['customerName'])), onTap: goDetail),
                  DataCell(_nw(_s(data['phone1'])), onTap: goDetail),

                  // ✅ 수정7차: 담당자 표기 공통화
                  DataCell(_nw(WebListUtils.assignedText(data)), onTap: goDetail),

                  // ===== 관리 컬럼: 수정 버튼만 goEdit =====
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

// ===================================================================
// ✅ 수정9차: 상담 필터 UI 컴포넌트(견적과 동일 계열)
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
