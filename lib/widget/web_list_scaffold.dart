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
// ✅ 수정19차(이번, 흰 화면/본문 미노출 해결 - 안정형):
// - Flutter Web에서 horizontal ScrollView + Column + Flexible/Expanded + height 강제가 섞이면
//   부모 제약과 충돌하며 레이아웃 예외/클리핑으로 본문이 통째로 비는 문제가 발생할 수 있음
// - 해결: 가로 스크롤은 1개(TopBar+Table 통합)
//        세로 스크롤은 Table 영역에서만 처리(고정 높이 = 뷰포트 기반)
//        class_in_class 방지를 위해 위젯/클래스는 파일 최상위에만 선언
//
// ✅ 수정20차(이번, 최종 안정형 고정):
// - "TopBar+Table 가로 스크롤 통합"을 포기하고(불안정),
//   TopBar는 고정 / 가로 스크롤은 Table에서만 처리하도록 구조를 고정
// - Web에서 흰 화면/본문 미노출 재발 방지(가장 안정적인 레이아웃)
// ===================================================================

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
        // ============================================================
        // TopBar: 삭제 / limit / filters / 검색 / 등록  (한 줄, 고정)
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
              _LimitDropdown(
                value: limit,
                onChanged: onLimitChanged,
              ),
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
        // Table 영역 (세로 스크롤은 여기서만 / 가로 스크롤도 여기서만)
        // ============================================================
        Expanded(
          child: Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: Align(
                alignment: Alignment.topLeft,
                // childTable 내부에서 가로 스크롤(DataTable)을 처리하도록 유지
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
