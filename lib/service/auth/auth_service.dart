// lib/service/auth/auth_service.dart
// ============================================================
// AuthService (Supabase 버전)
// ============================================================

import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final GoTrueClient _auth = Supabase.instance.client.auth;

  // ------------------------------------------------------------
  // 로그인
  // ------------------------------------------------------------
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
    bool useLocalPersistence = true,
  }) async {
    return await _auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // ------------------------------------------------------------
  // 회원가입
  // ------------------------------------------------------------
  Future<AuthResponse> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    return await _auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );
  }

  // ------------------------------------------------------------
  // 에러 메시지 매핑
  // ------------------------------------------------------------
  String mapLoginError(AuthException e) {
    if (e.message.contains('Invalid login credentials') || e.statusCode == '400') {
      return '이메일 또는 비밀번호가 올바르지 않습니다.';
    }
    if (e.message.contains('Email not confirmed')) {
      return '이메일 인증이 완료되지 않았습니다.';
    }
    return '로그인 실패: ${e.message}';
  }

  String mapRegisterError(AuthException e) {
    if (e.message.contains('already registered') || e.message.contains('already exists')) {
      return '이미 사용 중인 이메일입니다.';
    }
    return '회원가입 실패: ${e.message}';
  }
}
