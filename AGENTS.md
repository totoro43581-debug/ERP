# HOHO ERP
- 신규 Flutter/Dart 앱은 lib/main_supabase.dart로 실행합니다. 기존 lib/main.dart와 Firebase 화면은 참고용으로 보존하고 새 기능은 Supabase를 사용합니다.
- lib/layout/main_layout.dart의 공통 헤더와 메뉴를 유지하고 선택한 기능 위젯만 구성합니다. 입력 상태는 메뉴 전환 시 보존하고 로그아웃 시 초기화합니다.
- 기능별 lib/features 하위에 화면과 저장소를 분리합니다. 공통 위젯은 재사용하고 변경 영역만 다시 그립니다.
- 목록은 필요한 열만 페이지 단위로 요청하고 보이는 행부터 생성합니다. build에서 DB를 호출하지 않습니다.
- 권한은 RLS로 검증합니다. 비밀 키를 앱이나 Git에 넣지 않습니다.
- docs/SUPABASE.md의 실행 방법을 참고합니다. 변경 후 flutter analyze와 관련 테스트를 실행하고 Chrome에서 확인합니다. 성능 비교에는 동일 데이터와 release 빌드를 사용합니다.
