# HOHO ERP 개발 및 아키텍처 규칙 (Engineering & Architectural Standards)

본 문서는 HOHO ERP 프로젝트의 유지보수성, 확장성 및 코드 가독성을 극대화하기 위한 핵심 개발 규칙을 정의합니다.

## 1. 코드 파일 세분화 원칙 (Modular File Separation)
- **단일 책임 원칙(SRP)**에 따라 하나의 위젯이나 화면 파일이 너무 비대해지지 않도록(`300~400라인` 초과 지양) 적극적으로 파일을 분리합니다.
- 화면 내 서브 컴포넌트(카드, 탭, 다이얼로그 등)는 별도의 위젯 파일로 추출합니다.

## 2. 섹션별 폴더 구조화 원칙 (Section-Based Folder Organization)
- 화면 및 기능별로 관련된 파일들은 평면적인 구조 대신 **도메인 및 섹션별 폴더**로 체계적으로 그룹화합니다.
- 예시 구조:
  ```text
  lib/screen/project/
    ├── project_detail_screen_web.dart
    ├── project_list_screen_web.dart
    └── tabs/
        ├── project_schedule_tab.dart
        └── project_consultation_tab.dart
    └── widgets/
        ├── project_header_card.dart
        ├── project_amount_card.dart
        └── project_info_card.dart
  ```

## 3. 데이터 영속성 및 상태 관리 규칙 (Persistence & State Management)
- 로컬 메모리 상태와 백엔드(Supabase/ErpStore) 간의 동기화 및 3중 캐싱 전략을 유지하여 데이터 유실을 원천 차단합니다.
- JSON 직렬화/역직렬화 시 `_sanitizeForJson` 등을 통해 타입 안전성을 보장합니다.

## 4. 사용자 제공 캡처 이미지 날짜별 아카이빙 (Screenshot Archiving by Date)
- 사용자가 피드백이나 요구사항을 위해 제공한 모든 캡처 이미지 및 시각 자료는 누락 없이 `docs/screenshots/YYYY-MM-DD/` 폴더에 날짜별로 체계적으로 저장하여 프로젝트 기록으로 보관합니다.
