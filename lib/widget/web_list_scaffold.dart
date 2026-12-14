// lib/widget/web_list_scaffold.dart
// ===================================================================
// Web 공통 리스트 스캐폴드 (단일형으로 통합)
// - 수정1차: 상단 액션바(삭제/등록/검색/갯수)
// - 수정2차: 갯수 팝업(10/25/50/100) + 화이트 배경
// - 수정3차: 모든 버튼 WebCommonButton.pill()로 통일
// - 수정4차: 가로 스크롤 기본 지원
// - 수정5차(누적): 삭제 버튼 "항상 표시" (onDeleteTap==null이면 비활성)
//               '전체' 텍스트는 옵션(기본 숨김)으로 변경 (원 UI 훼손 방지)
// - 수정6차(누적):
//   1) 반응형 폭 확장: 화면 가로가 커지면 리스트(테이블)도 같이 넓어지게 처리
//   2) 가로 스크롤은 유지(테이블이 더 넓을 때만 스크롤 발생)
// - 수정7차(누적): TopBar에 filters 슬롯 주입(삭제/limit/filters/검색/등록 한 줄)
// - 수정8차(누적): "TopBar+Table"을 하나의 가로 스크롤 덩어리로 묶음
//
// ✅ 수정24차(통합/경량화):
// - 기존 WebListScaffold / WebListScaffoldUnifiedScroll "2개 유형" 제거 → 단일형으로 통합
// - 목표 UX:
//   1) 풀스크린(폭 충분)에서는 가로 스크롤이 생기지 않는다.
//   2) 화면이 좁아질 때만(폭 부족) 가로 스크롤이 생긴다.
// - 구현:
//   - LayoutBuilder로 현재 폭(safeW) 확보
//   - safeW < minContentWidth 일 때만 수평 스크롤 래핑
//   - 수평 스크롤 내부에서는 Spacer/Expanded/Flexible 금지(먹통 방지)
//   - Row는 spaceBetween + 그룹 Row(mainAxisSize.min)로 정렬
//
// ✅ 수정26차(이번):
// - LayoutBuilder constraints 값은 double이지만,
//   조건연산자에서 1200/700을 int로 두면 safeW/safeH가 num으로 추론되어
//   math.max 및 double 대입에서 타입 에러 발생.
// - 1200.0 / 700.0 / 200.0 으로 고정하여 safeW/safeH/tableAreaH를 double로 보장.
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

  /// ✅ 필터 슬롯(버튼들)
  final Widget? filters;

  /// ✅ 테이블(리스트) 본문
  final Widget childTable;

  /// ✅ (핵심) 폭 기준
  /// - 기존 구조 유지: 화면별로 "강제 최소폭"이 필요할 때만 사용
  /// - 0이면: 강제 최소폭 없음(콘텐츠가 화면을 넘을 때만 자연 발생)
  final double minContentWidth;

  /// ✅ 가로 스크롤 허용 여부 (true: 기존처럼 가로스크롤 허용, false: 유동형 화면에 맞춤)
  final bool allowHorizontalScroll;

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
    this.minContentWidth = 0,
    this.allowHorizontalScroll = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final double rawW = c.maxWidth;
        final double safeW = (rawW.isFinite && rawW > 0) ? rawW : 1200.0; // ✅ 수정26차

        final double rawH = c.maxHeight;
        final double safeH = (rawH.isFinite && rawH > 0) ? rawH : 700.0; // ✅ 수정26차

        // TopBar(패딩+Row) + Divider 높이 여유분
        const double topAreaH = 62;
        final double tableAreaH = math.max(200.0, safeH - topAreaH).toDouble(); // ✅ 수정26차

        // ✅ 수정25차:
        // - 가로 스크롤을 "minContentWidth 숫자"로 강제 판단하지 않음
        // - TopBar+Table을 하나의 수평 스크롤 컨테이너로 묶고,
        //   콘텐츠가 화면을 넘을 때만 스크롤이 자연스럽게 생기게 함
        // - 다만 minContentWidth>0 이면, 그 값까지는 최소폭 강제로 확보(옵션)
        final double minW = (minContentWidth > 0)
            ? math.max(minContentWidth.toDouble(), safeW).toDouble()
            : safeW;

        Widget topBar = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ---- Left group (Expanded + Horizontal Scroll)
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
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
                ),
              ),
              const SizedBox(width: 12),

              // ---- Right group (flex 금지)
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
        );

        Widget tableArea = SizedBox(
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
        );

        // ✅ 수정25차: TopBar + Table 동일 수평 스크롤 컨테이너
        // - ConstrainedBox(minWidth: 화면폭) + IntrinsicWidth
        //   -> 풀스크린이면 스크롤이 안 생기고
        //   -> 콘텐츠가 더 넓으면 그때만 수평 스크롤이 자연 발생
        final Widget content = ConstrainedBox(
          constraints: BoxConstraints(minWidth: minW),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                topBar,
                const Divider(height: 1),
                tableArea,
              ],
            ),
          ),
        );

        if (!allowHorizontalScroll) {
          // ✅ 가로 스크롤 허용하지 않고 유동적으로 채우기
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              topBar,
              const Divider(height: 1),
              Expanded(
                child: SizedBox(
                  height: tableAreaH,
                  child: Scrollbar(
                    thumbVisibility: true,
                    notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: childTable,
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return ScrollConfiguration(
          behavior: const _NoGlowBehavior(),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: content,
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

// ✅ 수정25차: 오버스크롤 글로우 제거
class _NoGlowBehavior extends ScrollBehavior {
  const _NoGlowBehavior();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}
