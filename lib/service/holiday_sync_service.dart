// lib/service/holiday_sync_service.dart
// ============================================================
// HolidaySyncService
//
// ✅ 수정1차 (무료 A안)
// - 공휴일 API 401(인증 실패) 해결
// - "키 필요 없는" Nager.Date API 사용 (KR 공휴일)
//   https://date.nager.at/api/v3/PublicHolidays/{year}/KR
// - Firestore holidays 컬렉션에 upsert 저장
//   docId: yyyy-MM-dd
//   fields: { date: Timestamp, name: String, source: 'nager' }
//
// 반환값: 저장(업서트) 시도한 건수
// ============================================================

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class HolidaySyncService {
  static const String _countryCode = 'KR';

  /// ✅ 올해/내년 등 연도 Note:
  /// - docId를 yyyy-MM-dd로 고정하여 중복 저장 방지(업서트)
  /// - set(merge:true)로 기존값이 있어도 업데이트 가능
  static Future<int> syncYear(int year) async {
    final uri = Uri.parse('https://date.nager.at/api/v3/PublicHolidays/$year/$_countryCode');

    final res = await http.get(uri, headers: {
      'Accept': 'application/json',
    });

    if (res.statusCode != 200) {
      throw Exception('공휴일 API 실패: HTTP ${res.statusCode} / ${res.body}');
    }

    final decoded = json.decode(res.body);
    if (decoded is! List) {
      throw Exception('공휴일 API 응답 형식이 올바르지 않습니다.');
    }

    final batch = FirebaseFirestore.instance.batch();
    int count = 0;

    for (final row in decoded) {
      if (row is! Map) continue;

      final map = Map<String, dynamic>.from(row as Map);

      // date: "2025-01-01" 형태
      final dateStr = (map['date'] ?? '').toString().trim();
      if (dateStr.isEmpty) continue;

      DateTime? dt;
      try {
        dt = DateTime.parse(dateStr); // yyyy-MM-dd
      } catch (_) {
        continue;
      }

      // name: localName(한국어) 우선, 없으면 name(영문)
      final localName = (map['localName'] ?? '').toString().trim();
      final name = localName.isNotEmpty ? localName : (map['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;

      final docId = _docId(dt);
      final ref = FirebaseFirestore.instance.collection('holidays').doc(docId);

      batch.set(ref, {
        'date': Timestamp.fromDate(DateTime(dt.year, dt.month, dt.day)),
        'name': name,
        'source': 'nager',
        'year': year,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      count++;
    }

    await batch.commit();
    return count;
  }

  static String _docId(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }
}
