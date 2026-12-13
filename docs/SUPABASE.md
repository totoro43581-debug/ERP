# 공유 개발 DB

ERP 조직의 lwijgjpusgifmxnbmzqf 프로젝트를 두 PC에서 공유합니다. 공개 클라이언트 키는 앱 기본값이며 접근 제어는 DB의 RLS에서 수행합니다. 관리자 키를 앱에 넣지 마세요. 테스트 데이터만 사용하세요.

기존 프로젝트에서 202612130001_hoho.sql은 이미 실행했습니다. 다른 PC에서 반복 실행하지 마세요. 이후 변경은 순서대로 한 번만 적용하고 적용 기록을 남기세요. SQL Editor로 수동 적용한 이력이 있으므로 CLI db push 전에 이력을 대조하세요.

로그인 후 직원 승인 메시지가 나오면 Authentication → Users에서 본인의 UID를 확인하고 SQL Editor에서 아래 UID와 이름을 교체합니다.

~~~sql
insert into public.hoho_staff (id, display_name)
values ('본인의-UID', '직원명')
on conflict (id) do nothing;
~~~

활성 직원은 전체 테스트 접수를 공유합니다. 비활성 계정의 재승인은 별도 검토합니다. PC에서 가상 고객을 등록하고 노트북에서 같은 직원으로 로그인해 새로고침한 뒤 최근 접수에 나타나는지 확인하세요. 로그아웃 후 로그인 화면으로 돌아오는지도 확인합니다. 현재 접수 등록·조회만 구현되어 있으며 다른 메뉴는 준비 중입니다.
