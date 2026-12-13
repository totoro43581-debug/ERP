/// =====================================================================
/// CalendarUtils
/// - 월 이동, 2자리 포맷 등 날짜 관련 공통 유틸
/// =====================================================================
class CalendarUtils {
  static DateTime addMonths(DateTime base, int add) {
    final y = base.year + ((base.month - 1 + add) ~/ 12);
    final m = ((base.month - 1 + add) % 12) + 1;
    return DateTime(y, m, 1);
  }

  static DateTime d(DateTime v) => DateTime(v.year, v.month, v.day);

  static String two(int n) => n.toString().padLeft(2, '0');
}
