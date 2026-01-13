// lib/widget/web_list_scaffold.dart
// ===================================================================
// Web 공통 리스트 스캐폴드
// - 수정1차: 상단 액션바(삭제/등록/검색/갯수)
// - 수정2차: 갯수 팝업(10/25/50/100) + 화이트 배경
// - 수정3차: 모든 버튼 WebCommonButton.pill()로 통일
// - 수정4차: 가로 스크롤 기본 지원
// - 수정5차(누적): 삭제 버튼 "항상 표시" (onDeleteTap==null이면 비활성)
//               '전체' 텍스트는 옵션(기본 숨김)으로 변경 (원 UI 훼손 방지)
// - 수정6차(누적):
//   1) 반응형 폭 확장: 화면 가로가 커지면 리스트(테이블)도 같이 넓어지게 처리
//   2) 가로 스크롤은 유지(테이블이 더 넓을 때만 스크롤 발생)
//
// ✅ 수정7차(누적): TopBar에 filters 슬롯 주입(삭제/limit/filters/검색/등록 한 줄)
// ✅ 수정8차(누적): "TopBar+Table"을 하나의 가로 스크롤 덩어리로 묶음
//
// ✅ 수정22차(B안, 통합 가로 스크롤 안정형):
// - 목표: TopBar + Table을 "같은 가로 스크롤" 덩어리로 통합
// - Web에서 흰 화면/먹통 재발 원인 = 가로 스크롤 안에서 Spacer/Expanded/Flexible 사용
// - 해결: 통합 스크롤 내부에서는 flex 위젯(Spacer/Expanded/Flexible) 완전 금지
//         Row 정렬은 MainAxisAlignment.spaceBetween(유한 폭)로 처리
//         테이블 내부 가로스크롤은 제거하고, 바깥 통합 스크롤 1개만 사용
// ===================================================================

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';

class WebListScaffold extends StatelessWidget {
  final int limit;
  final ValueChanged<int> onLimitChanged;

  final String searchHint;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback? onDeleteTap;
  final bool showDeleteButton;

  final bool showRegisterButton;
  final VoidCallback? onRegisterTap;

  // ✅ 필터 슬롯
  final Widget? filters;

  // ✅ 테이블(리스트) 본문
  final Widget childTable;

  const WebListScaffold({
    super.key,
    required this.limit,
    required this.onLimitChanged,
    required this.searchHint,
    required this.onSearchChanged,
    this.onDeleteTap,
    this.showDeleteButton = true,
    this.showRegisterButton = false,
    this.onRegisterTap,
    this.filters,
    required this.childTable,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              if (showDeleteButton) ...[
                WebCommonButton.pill(
                  text: '삭제',
                  onPressed: onDeleteTap,
                  type: WebButtonType.delete,
                  minWidth: 64,
                  height: 28,
                ),
                const SizedBox(width: 8),
              ],
              _LimitDropdown(value: limit, onChanged: onLimitChanged),
              const SizedBox(width: 10),
              if (filters != null) ...[
                Expanded(child: Align(alignment: Alignment.centerLeft, child: filters!)),
                const SizedBox(width: 10),
              ] else ...[
                const Spacer(),
              ],
              SizedBox(
                width: 200,
                height: 30,
                child: TextField(
                  onChanged: onSearchChanged,
                  decoration: InputDecoration(
                    hintText: searchHint,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    suffixIcon: const Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (showRegisterButton)
                WebCommonButton.pill(
                  text: '등록',
                  onPressed: onRegisterTap,
                  type: WebButtonType.register,
                  minWidth: 64,
                  height: 28,
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: Scrollbar(
            thumbVisibility: true,
            notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Align(
                alignment: Alignment.topLeft,
                child: childTable,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ===================================================================
// ✅ B안: TopBar + Table 통합 가로 스크롤(안정형)
// - flex 위젯 금지(Spacer/Expanded/Flexible 사용하지 않음)
// - TopBar는 spaceBetween으로 좌/우 그룹 정렬
// - 바깥 가로스크롤 1개만 사용(테이블 내부 가로스크롤 제거 권장)
// ===================================================================
class WebListScaffoldUnifiedScroll extends StatelessWidget {
  final int limit;
  final ValueChanged<int> onLimitChanged;

  final String searchHint;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback? onDeleteTap;
  final bool showDeleteButton;

  final bool showRegisterButton;
  final VoidCallback? onRegisterTap;

  final Widget? filters;
  final Widget childTable;

  /// ✅ 통합 스크롤 최소 폭(TopBar + Table이 이 폭을 기준으로 같이 움직임)
  /// - 접수 화면은 필터 버튼이 많아서 2000 정도 권장
  final double minContentWidth;

  const WebListScaffoldUnifiedScroll({
    super.key,
    required this.limit,
    required this.onLimitChanged,
    required this.searchHint,
    required this.onSearchChanged,
    this.onDeleteTap,
    this.showDeleteButton = true,
    this.showRegisterButton = false,
    this.onRegisterTap,
    this.filters,
    required this.childTable,
    this.minContentWidth = 2000,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final rawW = c.maxWidth;
        final safeW = (rawW.isFinite && rawW > 0) ? rawW : minContentWidth;
        final contentW = math.max(safeW, minContentWidth);

        final rawH = c.maxHeight;
        final safeH = (rawH.isFinite && rawH > 0) ? rawH : 700;

        // TopBar(패딩+Row) + Divider 높이 여유분
        const double topAreaH = 62;
        final double tableAreaH = math.max(200, safeH - topAreaH);

        return Scrollbar(
          thumbVisibility: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: contentW, // ✅ 유한 폭 확정 → spaceBetween 안전
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // =========================
                  // TopBar (통합 스크롤 내부, flex 금지)
                  // =========================
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween, // ✅ Spacer 대신
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ---- Left group
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showDeleteButton) ...[
                              WebCommonButton.pill(
                                text: '삭제',
                                onPressed: onDeleteTap,
                                type: WebButtonType.delete,
                                minWidth: 64,
                                height: 28,
                              ),
                              const SizedBox(width: 8),
                            ],
                            _LimitDropdown(value: limit, onChanged: onLimitChanged),
                            const SizedBox(width: 10),
                            if (filters != null) filters!,
                          ],
                        ),

                        // ---- Right group
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 200,
                              height: 30,
                              child: TextField(
                                onChanged: onSearchChanged,
                                decoration: InputDecoration(
                                  hintText: searchHint,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  suffixIcon: const Icon(Icons.search, size: 18),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (showRegisterButton)
                              WebCommonButton.pill(
                                text: '등록',
                                onPressed: onRegisterTap,
                                type: WebButtonType.register,
                                minWidth: 64,
                                height: 28,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // =========================
                  // Table 영역 (세로 스크롤은 여기서만)
                  // - 바깥이 가로 스크롤 담당
                  // =========================
                  SizedBox(
                    height: tableAreaH,
                    child: Scrollbar(
                      thumbVisibility: true,
                      notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: childTable,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ===================================================================
// 갯수 선택 드롭다운 (박스 처리)
// ===================================================================
class _LimitDropdown extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _LimitDropdown({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
      ),
      child: Center(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(8),
            icon: const Icon(Icons.arrow_drop_down, size: 20),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
            items: const [
              DropdownMenuItem(value: 10, child: Text('10')),
              DropdownMenuItem(value: 25, child: Text('25')),
              DropdownMenuItem(value: 50, child: Text('50')),
              DropdownMenuItem(value: 100, child: Text('100')),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}
