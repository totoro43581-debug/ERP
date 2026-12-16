import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();
  static final instance = AuthService._();
  SupabaseClient get db => Supabase.instance.client;

  Future<User?> restore() async {
    final user = db.auth.currentUser;
    if (user == null) return null;
    if (await db.rpc('hoho_access') == true) return user;
    await db.auth.signOut(scope: SignOutScope.local);
    return null;
  }

  Future<void> signInWithEmail(
      {required String email,
      required String password,
      bool useLocalPersistence = true}) async {
    await db.auth.signInWithPassword(email: email, password: password);
    if (await restore() == null) {
      throw const AuthException('활성 직원만 로그인할 수 있습니다. 직원 승인을 확인해 주세요.');
    }
  }

  String mapLoginError(AuthException e) => switch (e.code) {
        'invalid_credentials' => '이메일 또는 비밀번호를 확인해 주세요.',
        'email_not_confirmed' => '이메일 인증을 완료해 주세요.',
        _ => e.message,
      };
}
