# HOHO ERP
기존 HOHO 로그인, 메뉴, 업무 화면의 배치와 기능을 유지하세요. 수플렉스는 사용자가 지정한 기능만 참고합니다.
UI는 화이트, 블랙, 연블루를 사용하고 아이보리와 누런 바탕은 사용하지 않습니다.
Flutter Web의 시작점은 lib/main.dart입니다. 인증은 Supabase Auth, 업무 데이터는 lib/service/erp_store.dart와 supabase/migrations의 SQL 함수로 관리합니다. 비밀 키와 기기별 SDK 경로를 저장소에 기록하지 마세요.
집 PC와 노트북을 병행하므로 작업 전 git status -sb와 원격 브랜치를 확인하고 로컬 변경을 보존합니다.
검증은 flutter pub get, dart analyze lib, flutter test --platform chrome, flutter build web --no-wasm-dry-run으로 진행합니다.
