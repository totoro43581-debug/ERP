part of '../../schedule_screen_web.dart';

extension _CalendarDates on _ScheduleScreenWebState {
  DateTime _dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _dayEnd(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

  DateTime _weekStart(DateTime d) {
    final w = d.weekday % 7; // Sun=0
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: w));
  }

  DateTime _weekEnd(DateTime d) {
    final ws = _weekStart(d);
    return DateTime(ws.year, ws.month, ws.day + 6, 23, 59, 59);
  }

  List<DateTime> _buildMonthCells(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final weekday = first.weekday % 7; // Sun=0
    final start = first.subtract(Duration(days: weekday));
    return List.generate(42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  bool _inMonth(DateTime d) => d.month == _month.month && d.year == _month.year;

  void _prevMonth() => _updateView(() => _month = DateTime(_month.year, _month.month - 1, 1));
  void _nextMonth() => _updateView(() => _month = DateTime(_month.year, _month.month + 1, 1));

  void _today() {
    final now = DateTime.now();
    _updateView(() {
      _month = DateTime(now.year, now.month, 1);
      _focusDay = DateTime(now.year, now.month, now.day);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ===========================
  // ✅ 수정11차: 휴일 스트림/적용
  // ===========================
  Stream<QuerySnapshot> _holidayStreamForRange(DateTime start, DateTime end) {
    return ErpStore.instance
        .collection('holidays')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots();
  }

  void _applyHolidaySnapshot(AsyncSnapshot<QuerySnapshot> snap) {
    _holidayMap.clear();
    if (!snap.hasData) return;

    for (final doc in snap.data!.docs) {
      final d = (doc.data() as Map<String, dynamic>);
      final dt = _parseAnyDate(d['date']);
      if (dt == null) continue;
      final key = DateFormat('yyyy-MM-dd').format(DateTime(dt.year, dt.month, dt.day));
      final name = s(d['name']).trim();
      if (name.isNotEmpty) _holidayMap[key] = name;
    }
  }

  bool _isHoliday(DateTime day) {
    final key = DateFormat('yyyy-MM-dd').format(DateTime(day.year, day.month, day.day));
    return _holidayMap.containsKey(key);
  }

  String? _holidayName(DateTime day) {
    final key = DateFormat('yyyy-MM-dd').format(DateTime(day.year, day.month, day.day));
    return _holidayMap[key];
  }
}
