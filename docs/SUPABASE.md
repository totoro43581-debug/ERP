# HOHO ERP 1단계 · 접수 연결 테스트

기존 lib/main.dart는 Firebase 실행용입니다. 새 lib/main_supabase.dart는 직원 로그인과 접수 등록·조회만 검증합니다. 두 앱의 데이터는 공유되지 않습니다. 개발용 ERP 프로젝트에서만 진행하고 실제 개인정보는 입력하지 마세요.

## 대시보드에서 한 번만 준비

1. ERP 조직의 프로젝트에서 Table Editor를 확인합니다. hoho_staff 또는 hoho_receptions가 이미 있으면 기존 구조를 확인한 뒤 진행하세요. stock-game은 사용하지 않습니다.
2. SQL Editor에서 새 쿼리를 열어 supabase/migrations/202612130001_hoho.sql 전체를 실행합니다. 성공하면 같은 SQL을 반복 실행하지 않습니다.
3. Authentication → Users → Add user → Create new user에서 직접 관리하는 테스트 이메일과 고유 비밀번호로 사용자를 만들고 이메일을 확인 처리합니다. 해당 사용자의 UID를 복사합니다. 공개 회원가입은 사용하지 않으므로 비활성화를 권장합니다.
4. SQL Editor의 새 쿼리에서 아래 UID 자리를 복사한 값으로 교체하고 실행합니다.

~~~sql
insert into public.hoho_staff (id, display_name)
values ('여기에-UID-입력', '테스트 직원');
~~~

5. Settings → API Keys에서 sb_publishable_ 로 시작하는 공개 키를 복사합니다. secret, service_role, DB 비밀번호는 앱에 넣지 마세요.

## PC Codex에서 실행

기존 ZIP 폴더를 덮어쓰지 않습니다. 아래 clone 명령은 새 폴더를 만들 때만 사용합니다. 이미 해당 브랜치가 열려 있다면 flutter pub get부터 시작하세요.

~~~powershell
git clone --branch codex/hoho-supabase https://github.com/totoro43581-debug/hoho_flutter.git E:\androidstudio\hoho_supabase
cd E:\androidstudio\hoho_supabase
flutter pub get
flutter analyze lib/main_supabase.dart
flutter run -d chrome -t lib/main_supabase.dart --dart-define=SUPABASE_URL=https://lwijgjpusgifmxnbmzqf.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=공개키로교체
~~~

flutter 명령이 없으면 위 명령의 flutter 자리에 E:\flutter_windows_3.50.3-stable\flutter\bin\flutter.bat 를 사용하세요. Android Studio와 PC Codex에서 모두 새 폴더를 여세요.

## 검증과 후속 작업

- 로그인 후 가상 고객과 프로젝트를 한 건 등록합니다. 새로고침과 재로그인 후 같은 건이 보이는지 확인합니다.
- 직원 등록이 없는 계정은 접수 접근이 거절되어야 합니다. active를 false로 바꾸면 이후 DB 조회·등록이 막힙니다. 기존에 표시된 정보는 새로고침하세요.
- 현재 승인된 직원끼리는 전체 접수를 공유합니다. 지점별 권한은 실제 운영 전 결정해야 합니다. 앱에서는 수정과 삭제를 허용하지 않습니다.
- 다음 단계에서 기존 접수 목록과 폼에 저장소 인터페이스를 연결하고 고객·담당자·상담 이력·공사 일정·납부 내역을 분리합니다. 상담, 견적, 통합일정, 휴지통, 직원 관리와 functions 의존성을 검증한 뒤 Firebase를 제거합니다.
- 원래 화면으로 돌아가려면 기존 폴더에서 lib/main.dart를 실행하세요.
