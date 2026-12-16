# HOHO ERP 전환 안내

## 1. ERP 프로젝트에 한 번만 적용

프로젝트 ID가 lwijgjpusgifmxnbmzqf인지 확인하세요. 기존 SQL을 적용한 프로젝트도 supabase/migrations/202612130002_erp.sql 파일 전체를 SQL Editor의 새 쿼리에서 실행합니다. 노트북에서는 반복할 필요가 없습니다. 테스트 접수는 hoho_records로 복사하고 기존 hoho_receptions는 보존하되 앱의 직접 접근을 중단합니다. 기존 외부 서비스의 데이터와 계정은 이전하지 않습니다.

이미 활성 상태인 직원은 기존 Supabase 계정으로 로그인합니다. 신규 계정은 이메일 확인과 직원 승인이 필요합니다. 아래 조회로 직원 상태를 확인할 수 있습니다.

~~~sql
select id, display_name, active, staff_role from public.hoho_staff;
~~~

최초 관리자 지정은 프로젝트 소유자가 Authentication → Users에서 관리자 본인의 UID를 대조한 뒤 아래 문장의 UID를 교체해 한 번만 실행합니다. 등록 순서로 자동 지정하지 않습니다.

~~~sql
update public.hoho_staff set active=true, staff_role='최고관리자'
where id='본인의-UID'::uuid returning display_name,active,staff_role;
~~~

직원 승인 시 근무중을 체크하고 승인대기 또는 미승인 외의 등급을 선택하세요. 일반 활성 직원은 모든 지점의 업무 데이터를 공유합니다. 지점별 접근 제한은 구현하지 않았습니다. 완전 삭제와 공휴일 동기화, 직원 수정은 관리자만 가능합니다. 프로필 이메일 편집은 Auth 로그인 주소를 바꾸지 않습니다.

## 2. 각 기기에서 실행

기존 프로젝트의 codex/hoho-supabase 브랜치를 사용합니다. 기존 변경 파일은 커밋 창에서 선택 후 Shelve Changes로 보관하세요. 추적되지 않는 docs 폴더는 그대로 둡니다. Git → Pull에서 origin과 codex/hoho-supabase를 확인하고 진행합니다. 보관한 이전 종속성 파일을 새 파일 위에 일괄 복원하지 마세요. pubspec.yaml에서 Pub get 후 실행 중인 앱을 중지하고 lib/main.dart를 Chrome으로 새로 실행합니다.

공개 키와 프로젝트 주소는 lib/main.dart에 기본값이 있습니다. 비밀번호와 service_role 키는 앱에 넣지 마세요. 이전 브랜치의 테스트용 시작 파일을 사용하지 않습니다.

## 3. 실제 연결 확인

가상 고객으로 접수 등록 → 수정 → 상담 상태 변경 → 상담 기록 조회 → 휴지통과 복원을 확인합니다. 노트북에서 같은 계정으로 확인합니다. 다른 기기에서 바꾼 목록은 열려 있는 동안 30초마다 갱신하며 탭을 재진입해도 새로 조회합니다. 화면의 검색과 필터를 유지하기 위해 일부 목록은 500건 단위로 나눠 전체를 조회합니다. 실데이터 도입 전 지점 권한과 페이지 단위 검색을 확인하세요.
