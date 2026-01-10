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
//
// ✅ 수정10차(누적): OVERFLOW 경고 완화(고정폭 대신 최소폭 보장)
// ✅ 수정11차(누적): "중앙정렬" 해소(CrossAxisAlignment.stretch + Align topLeft)
// ===================================================================
//
// ✅ 수정12차(이번, 흰화면 재발 방지 - Infinity 제약 방어):
// - LayoutBuilder constraints.maxWidth / maxHeight 가 ∞ 로 들어오는 환경(부모가 ScrollView/Unbounded)
//   에서 minWidth: ∞ 같은 잘못된 BoxConstraints가 생성되며 레이아웃 예외 → 본문 흰화면
// - 해결: maxWidth/maxHeight가 finite가 아닐 때는 minWidth/minHeight를 안전값으로 대체
// ===================================================================
//
// ✅ 수정13차(이번, "상단만 보이고 본문이 비는" 증상 해결):
// - WebListScaffold가 MediaQuery 높이를 강제로 박아버리면(자식이 풀화면 높이),
//   HomeScreenWeb 메인 컨텐츠 영역(부모 제약)과 충돌하여 테이블 영역이 클리핑/눌림될 수 있음
// - 해결: SizedBox(height: safeH) 강제 제거
// - 대신 "부모가 준 높이(유한/무한)에 따라" 본문 영역을 조건부로 구성:
//   1) 높이가 유한(bounded)하면: Expanded로 정확히 채움
//   2) 높이가 무한(unbounded)하면: 안전 높이(SizedBox)로만 제한하여 스크롤 가능하게 유지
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
        // ✅ 수정12차: Infinity 방어(가로/세로 제약이 무한대면 안전값으로 치환)
        final double rawW = constraints.maxWidth;
        final double safeW = (rawW.isFinite && rawW > 0) ? rawW : minWidth;

        // 화면 폭과 최소 폭 중 큰 값 사용
        final double targetWidth = math.max(safeW, minWidth);

        // ✅ 수정13차: 높이 강제 제거 + bounded/unbounded 분기
        final bool hasBoundedHeight =
            constraints.hasBoundedHeight && constraints.maxHeight.isFinite && constraints.maxHeight > 0;

        // unbounded일 때만 안전 높이를 사용(너무 작지 않게)
        final double fallbackHeight = math.max(MediaQuery.of(context).size.height - 180, 520);

        Widget body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, // ✅ 수정11차: stretch로 “중앙정렬” 제거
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
            if (hasBoundedHeight)
            // ✅ 수정13차: 부모 높이가 유한이면 Expanded로 “정확히” 채움
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: childTable,
                  ),
                ),
              )
            else
            // ✅ 수정13차: 부모 높이가 무한이면 안전 높이만 부여(Expanded 금지)
              SizedBox(
                height: fallbackHeight,
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: childTable,
                  ),
                ),
              ),
          ],
        );

        // ✅ 수정8차/11차/12차: TopBar+Table 동일 가로 스크롤 덩어리 유지
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: targetWidth),
            child: body,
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
