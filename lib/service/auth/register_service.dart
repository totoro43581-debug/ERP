import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterService {
  Future<void> register(
      {required String name,
      required String email,
      required String password}) async {
    final auth = Supabase.instance.client.auth;
    final result = await auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'name': name.trim()});
    if (result.session != null) await auth.signOut(scope: SignOutScope.local);
  }
}
