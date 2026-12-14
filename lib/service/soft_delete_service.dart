// lib/service/soft_delete_service.dart
// ===================================================================
// SoftDeleteService (Supabase 버전)
// ===================================================================

import 'package:supabase_flutter/supabase_flutter.dart';

class SoftDeleteService {
  static SupabaseClient get _client => Supabase.instance.client;

  // ✅ 소프트 삭제
  static Future<void> softDelete({
    required String collection, // Supabase table name
    required String docId,
  }) async {
    await _client.from(collection).update({
      'isDeleted': true,
      'deletedAt': DateTime.now().toIso8601String(),
    }).eq('id', docId);
  }

  // ✅ 복원
  static Future<void> restore({
    required String collection,
    required String docId,
  }) async {
    await _client.from(collection).update({
      'isDeleted': false,
      'deletedAt': null,
    }).eq('id', docId);
  }

  // ✅ 완전 삭제
  static Future<void> hardDelete({
    required String collection,
    required String docId,
  }) async {
    await _client.from(collection).delete().eq('id', docId);
  }

  // ✅ isDeleted가 null인 항목 false로 채우기
  static Future<void> migrateFillIsDeletedFalse({
    required String collection,
    int batchSize = 300,
  }) async {
    await _client.from(collection).update({'isDeleted': false}).filter('isDeleted', 'is', 'null');
  }
}
