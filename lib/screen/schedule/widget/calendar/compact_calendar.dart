part of '../../schedule_screen_web.dart';

extension _CompactCalendar on _ScheduleScreenWebState {
  Widget _compactCalendar(List<DateTime> days, Map<String, List<_ScheduleItem>> byDay) {
    return ListView(primary: false, children: [
      _weekdayHeaderMonth(),
      for (int i = 0; i < days.length; i += 7)
        Row(children: [
          for (final day in days.skip(i).take(7))
            Expanded(child: _compactDay(day, byDay[DateFormat('yyyy-MM-dd').format(day)]?.length ?? 0))
        ]),
    ]);
  }

  Widget _compactDay(DateTime day, int count) {
    final selected = _isSameDay(day, _focusDay);
    final holiday = _holidayName(day) ?? '';
    return Tooltip(
        message: '${day.month}월 ${day.day}일 $holiday · 일정 $count건',
        child: InkWell(
            onTap: () => _updateView(() {
                  _focusDay = day;
                  _month = DateTime(day.year, day.month);
                  _viewMode = '일';
                }),
            child: Container(
                height: 54,
                decoration: BoxDecoration(
                    color: selected ? const Color(0xffdceeff) : Colors.white,
                    border: Border.all(width: .5, color: const Color(0xffdceeff))),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${day.day}',
                      style: TextStyle(
                          fontSize: 13,
                          color: _inMonth(day) ? Colors.black : Colors.black38,
                          fontWeight: holiday.isEmpty ? FontWeight.w500 : FontWeight.bold)),
                  if (count > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('$count건',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))
                ]))));
  }
}
