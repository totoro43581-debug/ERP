// lib/widget/common/date_parse_utils.dart
import 'package:intl/intl.dart';

class DateParseUtils {
  DateParseUtils._();

  static DateTime? asDate(dynamic v) {
    if (v == null) return null;
    try {
      if (v is DateTime) return v;

      if (v is String) {
        // ISO8601 문자열
        return DateTime.tryParse(v);
      }

      // Timestamp( seconds=..., nanoseconds=... ) 문자열 형태로 들어오는 케이스 방어
      final s = v.toString();
      if (s.contains('Timestamp(') && s.contains('seconds=')) {
        final sec = int.tryParse(s.split('seconds=')[1].split(',').first.trim());
        if (sec != null) {
          return DateTime.fromMillisecondsSinceEpoch(sec * 1000);
        }
      }

      // Firestore Timestamp가 map으로 serialize 된 케이스(_seconds)
      if (v is Map && v.containsKey('_seconds')) {
        final sec = v['_seconds'];
        if (sec is int) return DateTime.fromMillisecondsSinceEpoch(sec * 1000);
        if (sec is num) return DateTime.fromMillisecondsSinceEpoch(sec.toInt() * 1000);
      }
    } catch (_) {}
    return null;
  }

  static String fmt(dynamic v, {bool onlyDate = false}) {
    final dt = asDate(v);
    if (dt == null) return '-';
    return onlyDate
        ? DateFormat('yyyy-MM-dd').format(dt)
        : DateFormat('yyyy-MM-dd HH:mm').format(dt);
  }
}
