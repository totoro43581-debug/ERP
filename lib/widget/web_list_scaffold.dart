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
//
// ✅ 수정9차(이번, 회사PC 흰화면/크래시 방지):
// - Expanded가 유효 높이 없이 동작하면(부모 제약 꼬임) 레이아웃 예외로 본문이 흰 화면이 될 수 있음
// - Expanded → Flexible(fit: FlexFit.tight)로 변경하여 unbounded height 상황에서도 안정화
// - 높이는 constraints 기반이 아니라 MediaQuery 기반 safeHeight로 강제(SizedBox height)
// - 가로 스크롤은 1번만 유지(TopBar+Table 동일 덩어리)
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

        // ✅ 수정8차 의도: 화면 폭에 맞춰 TopBar+Table 한 덩어리로 움직이도록
        // - width는 화면폭을 최소로 보장하고, 더 넓으면 자연스럽게 가로 스크롤
        final double targetWidth = math.max(availableWidth, minWidth);

        // ✅ 수정9차(이번): 회사PC에서 constraints.maxHeight가 0/무한으로 들어올 때를 대비
        // - MediaQuery 기반으로 "항상 유효한 높이"를 확보하여 레이아웃 크래시 방지
        final double safeHeight = MediaQuery.of(context).size.height;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: targetWidth,
            height: safeHeight,
            child: Column(
              children: [
                // ============================================================
                // TopBar: 삭제 / limit / filters / 검색 / 등록  (한 줄)
                // ============================================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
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
                // Table 영역
                // ============================================================
                // ✅ 수정9차(이번):
                // - Expanded 대신 Flexible(tight)로 변경하여 "유효 높이 없는 상황" 크래시 방지
                // - 세로 스크롤은 테이블 영역에서만 발생
                Flexible(
                  fit: FlexFit.tight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: childTable,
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
