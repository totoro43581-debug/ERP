# Firebase에서 Supabase로 전면 마이그레이션 계획

프로젝트 내의 모든 Firebase 의존성(`firebase_core`, `firebase_auth`, `cloud_firestore` 등)을 완전히 제거하고, **Supabase**(`supabase_flutter`)로 완전히 전환합니다.

## 개요
- **목표**: Firebase 전면 제거 및 Supabase(PostgreSQL 기반)로 전환
- **이점**: 관계형 데이터베이스(PostgreSQL) 구조를 활용하여 접수, 견적, 상담, 일정 간의 관계 관리 및 쿼리 안정성 확보

## 작업 단계
1. `pubspec.yaml`에서 Firebase 패키지 제거 및 `supabase_flutter` 추가
2. `firebase_options.dart` 삭제 및 `main.dart`에 Supabase 초기화 코드 적용
3. `AuthService`, `RegisterService`를 Supabase Auth 및 `users` 테이블 연동으로 재구축
4. 접수 목록, 견적 등록 등 주요 화면의 Firestore 쿼리를 Supabase 클라이언트 쿼리로 전환
5. 빌드 및 연동 검증
