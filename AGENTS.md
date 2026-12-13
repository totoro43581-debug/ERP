# HOHO ERP
- Flutter 3.50.3 / Dart / Supabase. lib/main.dart를 Chrome으로 실행합니다. main은 구버전 보관용이며 codex/hoho-supabase에서 개발합니다.
- 먼저 git status -sb와 원격 브랜치를 확인하세요. 다른 기기의 변경을 덮어쓰지 않습니다.
- 공통 MainLayout 안에서 선택한 기능만 구성합니다. 폼 상태는 메뉴 전환 시 보존하고 로그아웃 시 초기화합니다.
- lib/features 아래 기능별 위젯과 저장소를 분리합니다. build에서 DB를 호출하지 않습니다. 목록은 필요한 열과 행만 조회합니다.
- DB 변경은 supabase/migrations에 새 파일로 기록하고 RLS를 검증합니다. 비밀 키와 기기별 경로를 커밋하지 않습니다.
- flutter pub get --enforce-lockfile, flutter analyze, flutter test, flutter build web을 확인하고 미검증 항목을 보고합니다.
