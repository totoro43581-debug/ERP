# HOHO ERP 화면 수정 위치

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
