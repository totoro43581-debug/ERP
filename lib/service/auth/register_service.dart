// lib/service/auth/register_service.dart
// ===================================================================
// RegisterService (Supabase 버전)
// ===================================================================

import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterService {
  final SupabaseClient _client;

  RegisterService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  bool isValidEmail(String email) {
    final e = email.trim();
    final reg = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return reg.hasMatch(e);
  }

  String normalizeEmail(String email) => email.trim().toLowerCase();

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    String role = 'staff',
    bool isActive = true,
    String? branch,
    String? color,
  }) async {
    final n = name.trim();
    final e = normalizeEmail(email);

    if (n.isEmpty) throw ArgumentError('name is empty');
    if (e.isEmpty) throw ArgumentError('email is empty');
    if (!isValidEmail(e)) throw ArgumentError('email is invalid');
    if (password.trim().isEmpty) throw ArgumentError('password is empty');

    // 1) Supabase Auth signUp
    final res = await _client.auth.signUp(
      email: e,
      password: password,
      data: {'name': n},
    );

    final user = res.user;
    if (user == null) {
      throw Exception('회원 생성에 실패했습니다.(user==null)');
    }

    // 2) Supabase users table upsert
    final uid = user.id;
    final now = DateTime.now().toIso8601String();

    await _client.from('users').upsert({
      'uid': uid,
      'name': n,
      'email': e,
      'role': role,
      'isActive': isActive,
      if (branch != null) 'branch': branch,
      if (color != null) 'color': color,
      'createdAt': now,
      'updatedAt': now,
    });

    return res;
  }
}
