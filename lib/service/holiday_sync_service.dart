// lib/service/holiday_sync_service.dart
// ============================================================
// HolidaySyncService (Supabase 버전)
// ============================================================

import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

class HolidaySyncService {
  static const String _countryCode = 'KR';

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

    int count = 0;

    for (final row in decoded) {
      if (row is! Map) continue;

      final map = Map<String, dynamic>.from(row as Map);

      final dateStr = (map['date'] ?? '').toString().trim();
      if (dateStr.isEmpty) continue;

      DateTime? dt;
      try {
        dt = DateTime.parse(dateStr);
      } catch (_) {
        continue;
      }

      final localName = (map['localName'] ?? '').toString().trim();
      final name = localName.isNotEmpty ? localName : (map['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;

      final docId = _docId(dt);

      await Supabase.instance.client.from('holidays').upsert({
        'id': docId,
        'date': DateTime(dt.year, dt.month, dt.day).toIso8601String(),
        'name': name,
        'source': 'nager',
        'year': year,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      count++;
    }

    return count;
  }

  static String _docId(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }
}
