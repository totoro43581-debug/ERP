# HOHO ERP 화면 수정 위치

> 개발 규칙: [AGENTS.md](../AGENTS.md), [개발 및 성능 최적화 표준](ERP_DEVELOPMENT_GUIDELINES.md). 이 문서는 수정 위치 안내용이며, 실제 작업 전 현재 브랜치의 파일과 호출 관계를 확인합니다. 구조 변경 시 해당 항목을 갱신합니다. 기존 분할 기록은 보존합니다.

분할 기준은 `ERP/main`의 `a33998c`입니다. 기존 화면 파일에서 `part` 선언을 따라가면 해당 기능의 구현이 열립니다. 각 경로는 `lib/screen/` 기준입니다.

## 접수 등록과 수정

진입점은 `reception/reception_register_screen_web.dart`입니다. 상태와 컨트롤러는 이 파일에 두고 아래 구현은 `reception/widget/register/`에 모았습니다.

|수정할 기능|파일|
|---|---|
|입력 순서, 진행상태, 접수유형|form_sections.dart|
|상담 차수와 예약|consultation_rounds.dart|
|상담·계약 담당자, 현장 담당자, 디자이너 선택|staff_fields.dart|
|고객 정보, 지점, 주소 입력란|customer_address.dart|
|전화번호 처리, 주소 검색 창|input_events.dart|
|주소 수신, 입력 리스너 등록과 해제|bind_inputs.dart, release_inputs.dart|
|면적, 시공·입주 일정, 메모, 하단 버튼|dates_and_actions.dart|
|공통 입력란, 드롭다운|form_controls.dart|
|날짜 선택 창과 달력|date_pickers.dart, month_grid.dart, weekday_label.dart|
|필수값 판정, 누락 안내, 저장|validation_and_save.dart|
|기존 접수 불러오기와 모델|load_reception.dart, reception_models.dart|
|견적 연결, 계약 상세, 납부액|estimate_selection.dart, contract_details.dart, payment_fields.dart|
|시공·완료 상태별 표시|construction_status.dart|

등록 버튼이 활성화되지 않을 때는 `dates_and_actions.dart`의 버튼 조건, `validation_and_save.dart`의 `_valid`와 `_submit`, `staff_fields.dart`의 노출 조건을 함께 확인합니다. 이번 분할에서는 이 조건을 유지했습니다.

## 나머지 화면

|화면|폴더와 주요 파일|
|---|---|
|메인|home/widget/ 안의 sidebar.dart, top_bar.dart, navigation.dart, content_router.dart, reception_routes.dart, estimate_routes.dart|
|통합일정|schedule/widget/calendar/ 안의 month_view.dart, week_view.dart, day_and_list_views.dart, event_popup.dart, event_mapping.dart|
|프로젝트 상담|project/widget/consultation_tab/ 안의 consultation_input.dart, consultation_history.dart, record_actions.dart, record_dialogs.dart|
|프로젝트 일정|project/widget/schedule_tab/ 안의 schedule_storage.dart, assignment_dialogs.dart, calendar_layout.dart, week_row.dart, calendar_export.dart|
|프로젝트 계약|project/widget/contract/ 안의 contract_actions.dart, payment_row.dart. 금액 초기값은 상위 contract_info_dialog.dart에 있습니다.|
|견적 등록|estimate/widget/register/ 안의 registration_fields.dart, registration_actions.dart, phone_formatter.dart|
|견적 목록|estimate/widget/list/ 안의 list_filters.dart, estimate_table.dart, date_button.dart|
|업체 등록|setting/widget/vendor/ 안의 vendor_fields.dart, vendor_actions.dart, vendor_formatters.dart|
|직원 수정|setting/widget/user/ 안의 user_fields.dart, user_actions.dart|

프로젝트 상세가 실제로 사용하는 상담 진입점은 `project/widget/project_consultation_tab.dart`입니다. 기존 `project/widget/consultation/` 폴더는 그대로 보존했습니다.

## 연결 방식과 검증

- 화면 밖에서는 기존 진입점만 import합니다. part 파일은 같은 라이브러리 안에서 기존 State의 멤버와 컨트롤러를 공유합니다.
- 위젯 생성 메서드에서 상태 변경이 필요하면 해당 State의 `_updateView`가 기존 `setState`로 전달합니다. 목록 섹션은 기존 children 순서대로 펼칩니다.
- 기준 커밋에서는 Chrome 테스트 12개 중 6개가 실패했습니다. 배정, 상담에서 견적 생성, 목록 스크롤, 견적 편집, 화면 전환, 행 펼침 테스트를 개별 비교합니다.

```sh
flutter pub get
dart analyze lib
flutter test --platform chrome
flutter build web --no-wasm-dry-run --base-href /ERP/
```

### 접수 기능별 수정 위치

`lib/screen/reception/widget/register/` 아래에서 해당 기능을 수정합니다.

| 파일 | 기능 |
| --- | --- |
| contact_fields.dart | 연락처, 상담요청, 고객명, 수정용 연락 상태 및 재연락 일시 |
| customer_lookup.dart | 전화번호 중복 조회 및 확인 |
| draft.dart | 신규 접수 임시저장 및 복구. 사용자별 현재 브라우저 탭에서 저장되며 등록·취소 시 삭제 |
| validation_and_save.dart | 필수 항목 및 저장 |
| change_log.dart | 접수 수정과 함께 기록하는 변경 이력 |
| estimate_selection.dart | 수정 화면 견적 선택 |

목록 필터와 집계 버튼은 `widget/reception_paging.dart`, 조회는 `lib/service/reception_queries.dart`에서 관리합니다.
ERP용 Supabase에 기존 마이그레이션 이후 `supabase/migrations/202612190001_reception_query.sql`을 적용하면 서버에서 필터와 정렬 후 페이지 단위로 반환합니다. 함수가 없는 기존 환경에서는 전체 조회 후 브라우저에서 처리하므로 네트워크 사용량이 더 큽니다.

### 반응형 화면 수정 위치
- 메뉴와 본문 여백은 `lib/screen/home/home_screen_web.dart`, 상단과 메뉴 항목은 같은 폴더의 `widget/top_bar.dart`, `widget/sidebar.dart`에 있습니다. 창 너비가 1140 미만이면 메뉴 버튼으로 엽니다.
- 네 업무 목록의 검색과 필터는 `lib/widget/list/list_toolbar.dart`에서 조절합니다. 본문 폭 720 미만에서 필터를 접고 1160 이상이면 검색 옆에 배치합니다.
- 열 우선순위와 행 펼침은 `lib/widget/list/responsive_grid.dart`, 세로 스크롤은 `lib/widget/web_list_scaffold.dart`에서 관리합니다.
- 견적 등록의 두 칸 배치는 `estimate/widget/register/registration_fields.dart`, 품목 편집은 `estimate/estimate_line_editor.dart`, 작은 달력은 `schedule/widget/calendar/compact_calendar.dart`에서 관리합니다.

### 신규 접수 데이터
공통 글꼴은 `lib/core/erp_typography.dart`에서 관리합니다. 접수 입력과 저장은 `lib/screen/reception/widget/register/`에 분리했습니다. 입력 순서는 `form_sections.dart`, `customer_address.dart`, `dates_and_actions.dart`에서 구성하고 저장은 `validation_and_save.dart`에서 처리합니다.

| 항목 | receptions 필드 |
|---|---|
| 접수유형 · 유형 | receptionSource · type |
| 고객연락처 · 부연락처 | phone1 · phone2 |
| 프로젝트명 | project |
| 주소 · 상세주소 | address1 · address2 |
| 평수 · 공실여부 | area · emptyStatus |
| 시공 시작 · 종료 | constructStart · constructEnd |
| 입주예정일 | moveInDate |
| 상담요청 | memo |
| 상담방법 · 상담예약일 | consultMethod · reservationDateTime |
| 고객명 | customerName |

신규 접수 시 contactState는 신규접수로 초기화합니다. 최초상담자는 firstCounselor에 자동 기록합니다. 기존 region, branch, budgetWon, workScope, expansion은 수정 요청에서 제외합니다.


## 프로젝트 업무 기반
- `lib/screen/home/widget/project_menu.dart`: 프로젝트 하위 메뉴 및 이동.
- `lib/screen/project/project_overview_screen.dart`: 계약 현황 및 입금 계획 읽기 전용 목록.
- `lib/service/project_overview_repository.dart`: 기존 receptions 조회 및 결제 항목 매핑.
- 결제내역은 관리자 메뉴 자리만 연결. 지출 저장, 서버 권한, 지급 처리 미구현. 실제 컴파일 및 회귀 테스트 미실행.

### 대시보드 및 계약 현황
- `lib/screen/common/workspace_card.dart`: 공통 대시보드 카드.
- `lib/screen/project/project_dashboard.dart`: 프로젝트 대시보드.
- `lib/screen/project/widget/project_overview_table.dart`: 계약별 결제 차수 그룹 테이블. 기존 결제 계획 및 확인 상태 읽기 전용. 가로 스크롤은 계약 종합표에 한해 허용. 고정 열/헤더, 실제 입금 원장, 세금계산서 및 최종 계약금액 검증은 후속 작업. 컴파일 및 화면 테스트 미실행.

- `lib/screen/project/widget/project_overview_editor.dart`: 계약번호·계약일·결제 예정일·차수별 메모 편집 팝업. 저장 실패 시 입력 유지. Repository에서 기존 계약 필드 부분 갱신 및 계약번호 사전 중복 검사. 서버 고유 제약 및 동시 수정, 상세 화면 캐시 갱신, 컴파일 검증은 미완료.

- `lib/screen/project/widget/project_expense_tab.dart`: 프로젝트 지출 탭 기본 목록 및 합계 UI. 등록 버튼 비활성, 데이터 연결 전 합계 미표시. 저장 및 통합 결제내역 연결 예정. 좁은 화면은 지출표 가로 스크롤 사용.

- 지출 탭 변경: `expense_input_row.dart` 입력행 및 +/- 제어, `project_expense_tab.dart` 임시 행 상태 및 공급가 합계. DB 저장, 업체/공정 선택, VAT 자동계산 및 견적 연동 미구현. 프로젝트 상세 내부 탭 전환 시 MaterialDraft 유지, 상세 종료 시 임시 입력 소멸. 컴파일 미검증.

- 지출 저장: `lib/service/project_expense_repository.dart`, `supabase/migrations/202612240001_project_expenses.sql` (운영 DB 적용 필요). 통합 결제내역: `lib/screen/project/project_expense_list_screen.dart`, 관리자 조회 RPC. 기존 지출 입력행은 공통 달력 사용. 저장된 행은 읽기 전용이며 수정/삭제는 미구현. 컴파일 및 실제 DB 검증 미실행.

- `lib/screen/project/widget/project_expense_reference.dart`: 계약 공급가액 및 연결 견적 품목 조회, 저장 지출 기준 잠정 마진 계산. 견적 원본 변경 금지 보장은 별도 검증 필요. 컴파일 미검증.

- `lib/service/project_margin.dart`: 공정별 VAT 별도 고객가/실행가/마진율 공통 계산. 동일 분류명 기준, 계약가 차이 별도 표시. 지출 우측 참조 화면에서 사용하며 정산에서 재사용 예정. 컴파일 미검증.

- `lib/service/trade_catalog.dart`: 24개 통합공종 고유코드 및 기존 분류명 매핑. 업체등록 선택 목록과 지출 마진 계산에서 공유. DB 공종 마스터 및 복수 공종 지정은 후속 작업. 욕실 복합 견적의 품목별 원가 배분은 미확정.

- `lib/screen/setting/trade_management_screen.dart`: 관리자 항목관리, 공종 추가/이름/연결 분류/사용 중지, revision 충돌 방지. `trade_catalog.dart` Supabase 조회, 업체등록 및 지출 참조 연동. 복수 공종, 확정 정산 스냅샷, 삭제 및 순서 변경은 미구현.

- 결제내역 및 프로젝트 지출의 공통 지급상태 색상: `project/widget/expense_accounting_style.dart`. 누락은 실제 막대금 수령일 연동 전까지 비활성화.

- `lib/screen/project/widget/project_material_tab.dart`: 마감재 분류 및 임시 자재 입력·수정·제외 화면. 서버 저장, 이미지, 권한, 출력 미구현. 탭 이탈 시 임시 입력 소멸. 컴파일 미검증.

- `lib/screen/setting/material_management_screen.dart`: 관리자 자재관리 샘플 조회 화면. 기존 material_product_picker.dart 샘플 재사용, 분류/검색. home sidebar/content_router 연결. 실제 등록·수정·Storage·DB 권한 미구현, 컴파일 미검증.

- 자재관리: `material_management_screen.dart` 등록/수정, `material_editor.dart` 입력폼, `lib/service/material_repository.dart` 공통 DB 접근, `material_product_picker.dart` 등록 제품 조회. `hoho_material_products` RLS 적용. 이미지 업로드, 서버 페이지네이션, 동시 수정 검증 및 Flutter 실행 검증 미완료.

- 자재관리 상세 팝업: 수정·사용 중지·재활성화·논리 삭제, 샘플 등록. material_editor.dart 이미지 선택 및 업로드, material_repository.dart 비공개 material-images 버킷 및 서명 URL, material_product_picker.dart 이미지 표시. 자동 썸네일, 페이지네이션, 미참조 이미지 정리 및 실제 Flutter 검증 미완료.

- 자재 이미지 경량화: material_repository.dart 신규 업로드 JPEG 최대 1600px 및 320px 썸네일 별도 저장, material_product_picker.dart 목록 썸네일 조회. 기존 경로 유지. 브라우저 실행 및 Storage 권한 검증 미완료.

- 2026-12-29 마감재 영속성: `project_material_tab.dart`의 MaterialDraft(선정 제품, 공간, 분석 적용 항목, 제외 슬롯, revision)와 `lib/service/project_material_repository.dart`의 저장/조회 RPC 연동. `test/project_material_persistence_test.dart`에서 신규 draft 재진입과 저장 실패 후 재시도 검증. DB 왕복/롤백 테스트 통과, Flutter 실행 결과는 CI 확인 필요.

- 마감재 제안서: `material_proposal_dialog.dart` 기존 미리보기 팝업 분리, 프로젝트명/저장 revision/미저장 표시, 공간별 선정·미선정 및 구성 외 항목, 제품 이미지·규격·작업 메모. 기존 마감재 선정 스냅샷을 읽기 전용으로 사용. 저장본에 한해 독립 Chrome 인쇄 창(A4, 공간별 제품/메모/미선정, 비공개 이미지 서명 URL)으로 PDF 저장 가능. 브라우저 실제 인쇄와 이미지 로딩 검증은 별도 필요.

- 발주 1단계: `project_order_tab.dart`를 프로젝트 상세 기존 발주 탭에 연결. 저장된 마감재 RPC를 읽기 전용 재사용하여 분류별 후보 및 테스트·제외·공간 미확정 제품 확인. 거래처·실수량·금액·발주 저장/전송은 미구현. 관련 테스트는 기존 마감재 연동 테스트에 추가.

- 발주 간소화: 기존 발주 탭에서 등록 거래처, 수량, 단위, 메모를 입력하여 `hoho_project_orders`에 등록. 서버가 저장된 마감재 revision 및 원본 선택 검증, 동일 제품·공간·부위 중복 등록 방지. 기존 프로젝트 접근 함수 사용. 발주 자동 전송, 비용 반영, 수정/취소, 추가 발주는 미구현.

- 현장 공정/메모: `project_site_tab.dart` 기존 사진 기능 보존, 연결 계약 견적(확정 스냅샷 우선, 없으면 정확히 연결된 원본 견적)에서 제외 품목을 빼고 공정별 항목 수 표시. `site_photo_repository.dart` 공정 조회 및 추가형 메모 저장·조회, 기존 프로젝트 접근 함수 기반 RLS. 기존 사진 공종은 접이식 목록 유지. 메모 수정/삭제 미구현.

- 현장 UI 컴팩트화: 기존 `project_site_tab.dart`에서 공정 칩/도구 버튼을 축소, 넓은 화면 메모·사진 좌우 병렬(가용폭 680px 이상), 좁은 화면 세로 전환, 메모 220px 내부 스크롤 및 전문 팝업, 사진 232px 내부 그리드 및 원본 확대 유지. 기존 ExpansionTile 배경 assertion 제거. DB 및 다른 기능 변경 없음.

- 현장 공정 목록형: 공정 선택 칩 제거, 견적 공정과 기존 메모/사진 공정을 자동 표시. 각 행에 최신 메모와 사진 미리보기 및 직접 등록, 상세에서 기존 메모/사진 조회 유지. 미등록 추가 공정은 메뉴로 행 추가. 프로젝트별 메타데이터 페이지 조회 후 공정당 미리보기 제한. 기존 DB/권한 변경 없음.

- 현장 카드형 UI: `project_site_tab.dart` 공정별 독립 카드(가용폭에 따라 3/2/1열), 사진 64px 미리보기 및 등록 버튼, 최신 메모와 인라인 입력·저장, 기록 보기. 공정 표시 순서만 일반 시공 순으로 정렬하며 원본 공정명/DB/권한 유지. 카드별 입력 상태와 저장 실패 복구 유지. 사진 확대 팝업 유지.

- 마감재 견적 기반 공간 구성: `estimate_material_analyzer.dart` 명시 공간 추출 및 가구 분류 통합, `estimate_material_analysis_dialog.dart` 확정 스냅샷 우선/정확한 연결 견적 및 공간 확인·추가, `project_material_tab.dart` 신규 공간 자동 초안·기존 저장 보존·명시적 적용/저장, 미선정 공간명 변경. 기존 주방 제품은 가구 선택기에 포함하며 기존 선정·발주 키를 보존한다. 기존 DB 구조 사용.

- 항목관리 공간·마감재 규칙: `trade_management_screen.dart` 기존 공종·업체·견적분류 유지, `widget/trade_item_rules_panel.dart` 품목명별 자동 기본값/검색/직접 설정/초기화, `trade_catalog.dart` 동일 revision으로 품목코드별 규칙 저장, `estimate_material_analyzer.dart` 저장 규칙 우선 적용. `20261230063854_trade_item_space_material_rules.sql` 기존 공종 JSON 보존 및 관리자 RPC 확장. 기존 프로젝트의 저장 구성은 자동 변경하지 않음.

- 항목관리: 공간·마감재 설정을 우측 기본 화면으로 표시, 업체/견적 분류 연결은 공종 연결 관리에서 유지. 검색 결과 선택 테스트는 안정적인 품목코드 위젯 키를 사용.

- 항목관리 3탭 승인 반영: 왼쪽 공종 유지, 우측 고정 탭 견적 품목(기존 분류 연결 및 `TradeEstimateItemsPanel` 읽기 전용 품목코드·규격·기본 단가 검색), 업체 분류(기존 연결/추가), 공간·마감재(품목별 규칙). 탭/공종 이동 중 상위 편집 상태 유지, 상단 저장으로 기존 RPC 재사용. 동일 이름의 업체/견적 분류는 기존 aliases 연결 공유. 견적 원본 단가 수정 및 후속 기능 연동은 범위 외.

- 항목관리 3단 카드: 기존 3탭 대신 우측 한 카드에서 견적 품목 / 업체 분류 / 공간·마감재 동시 표시. 가용폭 700px 이상은 35:25:40 독립 스크롤, 미만은 세로 순차 배치. 견적 품목은 이름별 묶음 검색 및 규격·단가 상세 팝업(읽기 전용), 공간·마감재는 컴팩트 행과 기존 설정 팝업. 공종 및 저장 API 변경 없음.

- 항목관리 간소화: 왼쪽 공종/전체/미분류 필터, 오른쪽 단일 품목 목록(공종·공간·마감재), 품목 클릭 단일 팝업에서 코드별 내부 공종과 공간 규칙 수정 및 규격·단가 조회. 업체 분류는 선택 공종의 팝업, 기존 대분류 연결은 공종 메뉴에 보존. 동일 이름도 기존 설정이 다르면 별도 표시. 명시적 품목 공종 우선, 기존 대분류 fallback, `auto` 모드로 공간 자동분류 보존. 잠정 마진 계산은 새 매핑 사용, 계약/금액 원본 미변경.

- 업체 선별 기준: 품목 설정 팝업에 시공/자재 업체 소분류 및 선택적 기본 업체 추가. 승인 업체 최소 정보 RPC, 정확한 분류 및 업체 ID 매칭, 유효한 기본 업체/단일 업체 자동 선택, 다수 업체 선택, 미등록 미지정. 일정 신규 등록은 기존 분류 또는 계약 견적 품목 선택 경로 사용(확정 계약 스냅샷 우선), 기존 일정은 사용자 재선택 시만 변경. 발주·지출에 품목 식별 연결은 후속 작업.

- 품목 설정 팝업 간소화: 공종·협력업체 분류 기본 노출, 기본 업체·자재 공급업체·공간/마감재·규격/단가는 접힌 상세 영역에서만 편집. 기존 값은 펼치지 않고 적용해도 보존. 저장 RPC 및 데이터 구조 변경 없음.

- 업체 배정 정책 변경: 항목관리의 기본 업체 지정 UI와 자동 배정 로직 제거. 승인 업체 분류별 후보만 선별하고 신규 일정은 0/1/복수 후보 모두 명시적 선택 또는 업체 없이 등록을 요구한다. 취소 시 등록하지 않는다. 기존 품목 기본 업체 ID는 읽기에서 무시하고 품목 재설정 시 제거하며 기존 프로젝트 배정은 유지한다. DB/RPC 구조 변경 없음.

- 품목 팝업 최종 간소화: 견적 분류(읽기 전용), 공종 선택, 해당 공종에 연결된 등록 승인 업체 목록만 표시. 별도 업체 분류/기본 업체/자재 공급업체/기본 단가 입력 없음. 공간·마감재는 기존 표의 해당 셀에서 별도 수정 가능. 견적 기반 신규 일정은 공종에 연결된 업체 소분류 전체에서 후보를 선별하고 담당자가 직접 선택. 신규 일정의 후보 분류 목록과 선택 업체의 실제 분류를 저장하고 기존 일정은 변경하지 않음. 기존 DB/RPC 유지.

- 사용자 정정 반영: 품목 단일 팝업에 견적 분류, 공종, 협력업체, 공간, 마감재, 부위 직접 입력/선택 복원. 공간 필드는 실제 이름/프로젝트 선택/해당 없음 표시, 복수 공간 선택 팝업. 부위는 카테고리별 기존 기본 부위와 품목명 및 직접 입력. 명시적으로 연결한 업체(`vendorLinked` + 기존 서버 검증 workVendorId/category)는 신규 일정 후보를 제한하되 실제 배정은 직접 선택. 이전 자동 기본 업체 ID는 무시. 별도 자재공급업체/단가 UI 제거 유지, 기존 DB/RPC 재사용.

- 다중 선택: `TradeItemRulesPanel` 협력업체/공간/마감재/부위 체크박스 선택, `vendorIds` 배열·`materials` category/part 배열(단일 기존 필드 호환). `EstimateMaterialAnalyzer` 복수 재료 슬롯 전개, 신규 일정 후보 ID 목록 제한 및 수동 배정, 기존 일정 단일 ID 호환. `hoho_trade_save` 배열 길이/중복/승인 공종 업체/마감재 구조 검증. 자동 복합 규칙은 사용자가 수정하지 않으면 유지하며 직접 설정은 선택 공간에 각 마감재·부위를 적용한다.

- 품목 목록 협력업체 열은 `업체보기` 단일 버튼으로 표시. `showLinkedVendors` 읽기 전용 팝업에 연결 업체 목록(미지정 시 공종 후보 및 안내) 표시. 기존 선택/저장/배정 로직, DB 변경 없음. 복수 마감재 슬롯 테스트의 Map 비교는 값 기반 `equals`로 수정.

- `ProjectOrderTab` 발주 거래처 필터: `hoho_order_read`가 승인 업체(분류 포함), 계약 견적 최소 항목 및 현재 공종/품목 규칙 스냅샷을 함께 반환. `orderVendorMatches` 공간·마감재·부위 일치/검토를 구분하고 복수 후보는 품목 직접 선택. 매칭된 품목에 지정한 복수 업체만 후보, 미지정은 해당 공종 후보. 연결 없는 선정은 승인 거래처 직접 선택. `hoho_order_register` 승인 업체 검증 강화, 기존 저장 구조·발주 내역 유지. 서버의 품목별 후보 강제 및 원본 품목 코드 영구 연결은 미구현.

- 업체 등록 `VendorScopeDraft` / `VendorScopeFields` (`widget/vendor/vendor_fields.dart`): 검색형 다중 선택, 공종→세부 분류·품목 필터, 마감재별 부위, 기존 대표 category 보존. 업체 목록 검색은 복수 분류 지원. 승인 업체 RPC는 최소 업무 분류 정보 배열 제공, `hoho_trade_save` 복수 분류 및 품목코드 검증. 항목관리·일정·발주 후보 선별 재사용. 기존 업체 payload 일괄 변경 없음.

- 격리 QA: `test/erp_synthetic_scenarios_test.dart` 6개 현장 유형 × 8개 업체 조건 = 48건, 공종별 240개 가상 업체. 계약 품목→공간/마감재 슬롯→발주 후보→잠정 공종 마진을 실제 업무 로직으로 검증. Supabase 초기화/운영 DB 쓰기 없음. 기존 위젯 회귀 테스트와 함께 Chrome CI에서 실행.

- 사이드바 관리자 항목관리·자재관리 메뉴 `HomeAdminMenuTile`은 자체 투명 Material 위에 ListTile을 렌더링하여 색상이 있는 상위 DecoratedBox로 인해 발생하는 Flutter assertion을 방지한다. 기존 메뉴 배치·선택 상태·권한 유지. 회귀 테스트 `test/home_admin_menu_test.dart`. Chrome GPU 셰이더 오류는 별도 실행 환경 진단 대상.

- 전역 UI 디자인 개선: `lib/widget/ui/erp_theme.dart`에서 Material 3 기반 공통 버튼, 입력창, 카드, 팝업, 칩, 표, 툴팁 테마 정의. `main.dart`는 테마만 연결. 기존 UiTokens와 Pretendard 유지, 홈 배경/상단/사이드바, 공통 목록 및 버튼/다이얼로그 보완. 메뉴 계층·저장·권한·DB 변경 없음. 기존 화면의 명시적 스타일은 유지되며 개별 그래프·마감재 이미지는 후속 개선 대상. `test/erp_theme_test.dart` 및 웹 전체 빌드 CI 추가.

- 관리 사이드바 `HomeItemManagementMenu`: 항목관리 하위에 업체관리·자재관리 배치. 관리자 상위 클릭은 공종/품목 설정, 일반 사용자는 폴더 펼침/접기만 가능하며 기존 업체 접근 유지. 기존 라우트 및 DB 변경 없음.

- 발주 원본 연결: `hoho_order_register_linked` 신규 RPC 및 발주 레코드에 견적 ID/품목코드·분류·명칭, 공종코드·명칭, 업체분류, 항목관리 revision 저장. 서버는 원본 품목 존재/활성 공종/승인 업체/품목 및 업체 ID 제한/마감재 capability/명시적 공간·부위 규칙 검증. 자동 공간 분석은 기존 Dart 로직 유지. 미연결 수동 발주는 공종/품목 null로 저장하고 표시. 기존 RPC 호환 및 과거 발주 변경 없음. 지출·정산 연결은 다음 단계.

- 프로젝트 현장 통합 공종: `hoho_site_trade_plan`이 확정 계약 스냅샷 우선/정확한 연결 견적에서 양수·미제외 품목의 항목관리 tradeCode 우선, 기존 그룹 fallback으로 공종 구성. `ProjectSiteTab`은 `trade:<code>`를 신규 사진·메모의 안정적 키로 사용하고 계약 품목 팝업 표시. 추가 공정은 활성 공종 마스터 사용. 기존 원문 trade 기록은 자동 이동·재분류 없이 별도 카드로 유지. 이름 변경 후 코드 기록 유지. 기존 RLS/Storage/구 RPC 유지. 진행 상태·지출 연동은 후속 작업.

- 프로젝트 지출 원가 연결: `hoho_expense_context/read_linked/save_linked_batch` 승인 업체별 실제 분류 선택, 발주 연결 및 명시적 금액 입력, 신규 공종/견적 품목/발주 ID 스냅샷 저장. 기존 지출 105건 및 회계 상태/날짜 처리 유지. 동일 발주 분할 지출 가능, 중복 UUID 방지, 서버 프로젝트/업체/발주 검증. 공정별 마진은 저장 공종코드 우선 및 계약 스냅샷 우선. 미연결 과거 내역은 기존 분류 fallback, 통합 결제내역 기존 API 유지. 실제 지급/정산 확정 및 테스트 데이터 격리는 별도 작업.

- 프로젝트 정산 탭(10): `ProjectSettlementTab`, `ProjectSettlementRepository` 및 읽기 전용 `hoho_project_settlement_read` RPC. 계약 공급가/VAT/합계와 5차수 합계 일치 검증, 체크된 차수 수금, 날짜 확정 지급/미지급 및 날짜 미확정 지출 별도, 삭제 제외, 공종별 잠정 마진과 계약가 차이. 확정 견적 스냅샷 우선, 없으면 정확한 비테스트 연결 견적. 기존 분류 fallback과 불일치 안내. 기존 금액/지급 상태 변경 없음. 정산 확정·잠금·이력 및 실제 입금 원장은 후속 업무 정책 필요.

- 실제 재무 연동: `hoho_project_expenses.is_test` 명시적 TEST ID/이름/메모/프로젝트·업체 isTest 표시 기반 분리(최초 105건 중 101건), 원본 보존. `hoho_expense_read` 기반 통합 결제내역·프로젝트 지출 및 `hoho_project_settlement_read` 동일 제외. 운영 신규 지출은 실제 승인 업체·동일 현장 발주만 제공, 테스트 프로젝트 정산 차단. 구 클라이언트 삽입도 trigger로 표시. 정산 새로고침 setState Future 반환 오류 수정. 테스트용 프로젝트 재무 별도 UI는 미구현.

- 프로젝트 상세 종합현황(11, 기존 탭 순서 유지): `ProjectDashboardTab`/`ProjectDashboardRepository`와 읽기 전용 `hoho_project_dashboard_read`로 계약·지출·정산 및 저장 일정, 마감재, 발주, 현장 기록 집계. 기존 정산/현장 접근권한 재사용. 테스트 프로젝트 제외, 테스트 업체 배정 건수 별도, 테스트 발주 제외, 실제 업무 탭으로 이동. 저장 건수이지 공정 완료율 아님. 상단 `ProjectAmountCard`는 계약 공급가/VAT/합계 일치할 때만 표시하며 150만원 가상 기본값 및 무관한 견적 fallback 제거.

- 종합현황 상세보기는 탭 이동 대신 읽기 전용 `ProjectDashboardDetailDialog` 팝업. `hoho_project_dashboard_detail` 실제 저장 내역 페이지 조회(50건), 기존 정산/현장 접근 통제 재사용, 테스트 재무 제외. 정산 및 지출 참고 공종표는 견적 품목 공급가와 등록된 동일 공종 지출을 비교해 견적 기준 마진/마진율을 표시한다. 계약금액 불일치는 별도 안내하고 견적 기준 합계와 계약 기준 합계를 구분한다. 견적 또는 지출 자료가 없거나 집계가 맞지 않을 때만 계산 불가 처리. 원본 금액 수정 없음.

- 공종별 정산/지출 비교 및 종합현황 정산 팝업의 마진/마진율은 견적 공급가-실행가 기준. 양수 이익, 음수 원가 초과, 고객가 0은 마진율 —. 전체 계약 수익도 동일 부호이며 DB 값은 변경하지 않음.

- `ProjectMargin.displayMarginRate` 공통 공종별 마진율 표시 정책: 실행가 0원, 고객가 양수이면 0%; 고객가 0원 또는 자료 누락은 —; 등록 비용이 있으면 기존 공식. 정산/지출 비교, 정산 팝업 및 종합현황 상단에서 공유하며 마진 금액과 원본 데이터는 그대로 유지.
