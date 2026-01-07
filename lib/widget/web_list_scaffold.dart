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
// ✅ 수정8차(이번): "TopBar+Table"을 하나의 가로 스크롤 덩어리로 묶되,
//                  높이 제약(SizedBox height)으로 Expanded가 정상 동작하도록 고정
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

  // ✅ 필터 슬롯(공간/지점/기간 버튼그룹)
  final Widget? filters;

  // ✅ 테이블(리스트) 본문
  final Widget childTable;

  // ✅ 테이블 최소 폭(기본 1200)
  final double minWidth;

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
    this.minWidth = 1200,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        // ✅ 수정9차(이번): 강제 minWidth 제거 → TopBar/메인컨텐츠 가로 제한 해제
        // - 이전: targetMinWidth = max(minWidth, availableWidth)
        // - 이제: 화면 폭 그대로 사용(가로 스크롤은 테이블이 넓을 때만 자연 발생)
        final targetMinWidth = availableWidth;

        // ✅ 핵심: 가로 스크롤 내부 Column에 "높이"를 강제해서
        // Expanded(childTable)가 정상적으로 동작하게 만든다.
        final double height =
            (constraints.maxHeight.isFinite && constraints.maxHeight > 0)
                ? constraints.maxHeight
                : MediaQuery.of(context).size.height;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            // ✅ 수정9차(이번): width 강제(1200+) 제거 → 화면 폭 그대로
            width: availableWidth,
            height: height,
            child: Column(
              children: [
                // ============================================================
                // TopBar: 삭제 / limit / filters / 검색 / 등록  (한 줄)
                // ============================================================
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      if (showDeleteButton) ...[
                        WebCommonButton.pill(
                          text: '삭제',
                          onPressed: onDeleteTap,
                          // null이면 비활성
                          type: WebButtonType.delete,
                          minWidth: 64,
                          height: 28,
                        ),
                        const SizedBox(width: 8),
                      ],
                      _LimitDropdown(value: limit, onChanged: onLimitChanged),
                      const SizedBox(width: 10),
                      if (filters != null) ...[
                        filters!,
                        const SizedBox(width: 10),
                      ],
                      const Spacer(),
                      SizedBox(
                        width: 200,
                        height: 30,
                        child: TextField(
                          onChanged: onSearchChanged,
                          decoration: InputDecoration(
                            hintText: searchHint,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 0),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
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

                // ============================================================
                // Table 영역 (세로는 Expanded로 채움)
                // ============================================================
                // ✅ 수정9차(이번):
                // - Table 영역 스크롤 규칙 고정
                //   1) 가로: 테이블이 넓으면 스크롤
                //   2) 세로: 테이블 영역에서만 스크롤
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: availableWidth, // ✅ 화면폭 기준, 강제 확장 없음
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: childTable,
                      ),
                    ),
                  ),
                ),

              ],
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

  const _LimitDropdown({required this.value, required this.onChanged});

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
