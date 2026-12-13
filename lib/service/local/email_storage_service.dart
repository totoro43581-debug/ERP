// lib/service/local/email_storage_service.dart
// ============================================================
// EmailStorageService (Web/App 공통)
// ✅ 수정1차: 이메일 저장 로직을 Screen에서 분리
// ============================================================

import 'package:shared_preferences/shared_preferences.dart';

class EmailStorageService {
  EmailStorageService._();
  static final EmailStorageService instance = EmailStorageService._();

  static const String _kSavedEmail = 'saved_email';

  Future<String?> getSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSavedEmail);
  }

  Future<void> setRememberedEmail({
    required bool remember,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (remember) {
      await prefs.setString(_kSavedEmail, email);
    } else {
      await prefs.remove(_kSavedEmail);
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSavedEmail);
  }
}
