part of '../../schedule_screen_web.dart';

extension _WeekView on _ScheduleScreenWebState {
  // ===========================
  // 주 / 일 / 일정목록
  // ===========================
  Widget _weekHeaderRow() {
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    return SizedBox(
      height: 36,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _ScheduleScreenWebState._line)),
        child: Row(
          children: List.generate(7, (i) {
            final isSun = i == 0;
            final isSat = i == 6;
            final color =
            isSun ? const Color(0xFF000000) : (isSat ? const Color(0xFF000000) : _ScheduleScreenWebState._muted);

            return Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: i == 6 ? Colors.transparent : _ScheduleScreenWebState._line))),
                child: Text(days[i], style: TextStyle(color: color, fontWeight: FontWeight.w900)),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _weekBoard(AsyncSnapshot<QuerySnapshot> snap) {
    final ws = _weekStart(_focusDay);
    final we = _weekEnd(_focusDay);

    final items = _buildItemsFromSnapshotRange(snap, start: ws, end: we);
    final byDay = _groupByDay(items);

    final days = List.generate(7, (i) => DateTime(ws.year, ws.month, ws.day + i));

    return LayoutBuilder(
      builder: (context, constraints) {
        if(constraints.maxWidth<1050 || constraints.maxHeight<410){
          return _compactCalendar(days,byDay);
        }
        const headerH = 36.0;
        final bodyH = (constraints.maxHeight - headerH).clamp(0.0, double.infinity);

        return Column(
          children: [
            _weekHeaderRow(),
            SizedBox(
              height: bodyH,
              child: Row(
                children: days.map((day) {
                  final key = DateFormat('yyyy-MM-dd').format(day);
                  final list = byDay[key] ?? const <_ScheduleItem>[];
                  final isToday = _isSameDay(day, DateTime.now());
                  final isFocus = _isSameDay(day, _focusDay);

                  final isHol = _isHoliday(day);
                  final holName = _holidayName(day);

                  Color headColor = isToday ? _ScheduleScreenWebState._accent : _ScheduleScreenWebState._text;
                  if (day.weekday == DateTime.sunday || isHol) headColor = const Color(0xFF000000);
                  if (day.weekday == DateTime.saturday) headColor = const Color(0xFF000000);

                  return Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(right: BorderSide(color: _ScheduleScreenWebState._line), bottom: BorderSide(color: _ScheduleScreenWebState._line)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${day.month}.${day.day}',
                                  style: TextStyle(color: headColor, fontWeight: FontWeight.w900, fontSize: 12),
                                ),
                                const SizedBox(width: 6),
                                if (isFocus)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(color: _ScheduleScreenWebState._accent, shape: BoxShape.circle),
                                  ),
                                const Spacer(),
                                if (isHol)
                                  Text(
                                    holName ?? '휴일',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Color(0xFF000000), fontSize: 10.5, fontWeight: FontWeight.w900),
                                  ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => _updateView(() => _focusDay = DateTime(day.year, day.month, day.day)),
                                  child: const Icon(Icons.my_location, size: 16, color: _ScheduleScreenWebState._muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: ClipRect(
                                child: SingleChildScrollView(
                                  child: Column(children: list.map(_scheduleLine).toList()),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}
