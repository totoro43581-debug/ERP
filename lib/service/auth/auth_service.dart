// lib/service/auth/auth_service.dart
// ============================================================
// AuthService (Web/App 공통)
// ✅ 수정1차: 로그인/회원가입 Auth 로직을 Screen에서 분리
// - FirebaseAuth setPersistence 포함(웹)
// - 에러코드 → 사용자 메시지 매핑 공통화
// ============================================================

import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ------------------------------------------------------------
  // 로그인 (웹에서는 Persistence.LOCAL 유지)
  // ------------------------------------------------------------
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
    bool useLocalPersistence = true, // 웹에서 true 권장
  }) async {
    if (useLocalPersistence) {
      // ✅ 수정1차: 화면에서 setPersistence 제거 → 서비스에서 담당
      await _auth.setPersistence(Persistence.LOCAL);
    }

    return _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // ------------------------------------------------------------
  // 회원가입 + displayName 업데이트
  // ------------------------------------------------------------
  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // displayName 반영
    await cred.user?.updateDisplayName(name);
    await cred.user?.reload();

    return cred;
  }

  // ------------------------------------------------------------
  // 에러 메시지 매핑 (화면에서 중복 제거)
  // ------------------------------------------------------------
  String mapLoginError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return '등록되지 않은 이메일입니다.';
      case 'wrong-password':
        return '비밀번호가 틀렸습니다.';
      case 'invalid-email':
        return '이메일 형식이 올바르지 않습니다.';
      case 'user-disabled':
        return '비활성화된 계정입니다.';
      case 'too-many-requests':
        return '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.';
      default:
        return '로그인 실패: ${e.message ?? e.code}';
    }
  }

  String mapRegisterError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return '이미 사용 중인 이메일입니다.';
      case 'invalid-email':
        return '이메일 형식이 올바르지 않습니다.';
      case 'weak-password':
        return '비밀번호가 너무 약합니다. (6자 이상 권장)';
      case 'operation-not-allowed':
        return '이메일/비밀번호 가입이 비활성화되어 있습니다.';
      default:
        return '회원가입 실패: ${e.message ?? e.code}';
    }
  }
}
