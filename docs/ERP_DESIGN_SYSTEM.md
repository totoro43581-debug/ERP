# HOHO ERP 공통 디자인 시스템

기존 업무 화면과 메뉴 구조를 유지하는 UI 개선입니다.

- 무료 참고: Material Design 3 (https://m3.material.io/), Flutter Material Icons (https://api.flutter.dev/flutter/material/Icons-class.html). 외부 UI 키트나 이미지 파일을 복제하지 않았습니다.
- 색상: Primary #285B51, Deep #183D37, Surface #FFFFFF, Background #F5F8F7, Border #DDE5E3, Text #202826, Secondary #66736F.
- 입력/버튼 모서리 8px, 패널 12px. 기존 목록 툴바 30px 및 화면별 행 높이 유지. 그림자와 애니메이션 최소화.
- 상단은 Deep Teal, 선택 메뉴는 Soft Teal. 삭제는 기존 오류색 유지. 공통 팝업의 적용과 취소는 시각적으로 구분.
- 전역 테마보다 개별 화면 명시 스타일이 우선한다. 각 화면 전용 카드/차트/자재 이미지의 개별 리디자인 및 실제 렌더링 성능 측정은 별도 단계.
- 신규 의존성 및 DB 작업 없음. CI에서 기존 합성 QA와 공통 UI 테스트, 전체 Flutter Web 빌드를 수행한다.
