part of '../../schedule_screen_web.dart';

extension _MonthView on _ScheduleScreenWebState {
  // ===========================
  // 월 그리드(필요 최소만)
  // ===========================
  Widget _weekdayHeaderMonth() {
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
                  border: Border(right: BorderSide(color: i == 6 ? Colors.transparent : _ScheduleScreenWebState._line)),
                ),
                child: Text(days[i], style: TextStyle(color: color, fontWeight: FontWeight.w900)),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ✅ 수정11차: 일정 라인 클릭 → 중앙 팝업
  // ✅ 수정13차: 일정 라인 1줄 고정(두줄 정렬 금지)
  Widget _scheduleLine(_ScheduleItem it) {
    return InkWell(
      onTap: () => _openCenterPopup(it.sourceDocId),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                it.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _ScheduleScreenWebState._text, fontSize: 11.8, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendarGrid(AsyncSnapshot<QuerySnapshot> snap) {
    final cells = _buildMonthCells(_month);

    final start = DateTime(cells.first.year, cells.first.month, cells.first.day);
    final end = DateTime(cells.last.year, cells.last.month, cells.last.day, 23, 59, 59);

    final items = _buildItemsFromSnapshotRange(snap, start: start, end: end);
    final byDay = _groupByDay(items);

    return LayoutBuilder(
      builder: (context, constraints) {
        if(constraints.maxWidth<700 || constraints.maxHeight<410){
          return _compactCalendar(cells,byDay);
        }
        const headerH = 36.0;
        final gridH = (constraints.maxHeight - headerH).clamp(0.0, double.infinity);

        return Column(
          children: [
            _weekdayHeaderMonth(),
            SizedBox(
              height: gridH,
              child: Column(
                children: List.generate(6, (week) {
                  final rowDays = cells.sublist(week * 7, week * 7 + 7);

                  return Expanded(
                    child: Row(
                      children: rowDays.map((day) {
                        final key = DateFormat('yyyy-MM-dd').format(day);
                        final list = byDay[key] ?? const <_ScheduleItem>[];
                        final inMonth = _inMonth(day);
                        final isFocus = _isSameDay(day, _focusDay);

                        final isSun = day.weekday == DateTime.sunday;
                        final isSat = day.weekday == DateTime.saturday;
                        final isHol = _isHoliday(day);
                        final holName = _holidayName(day);

                        Color dayColor = inMonth ? _ScheduleScreenWebState._text : _ScheduleScreenWebState._muted;
                        if (isSun || isHol) dayColor = const Color(0xFF000000);
                        if (isSat) dayColor = const Color(0xFF000000);

                        return Expanded(
                          child: InkWell(
                            onTap: () => _updateView(() => _focusDay = DateTime(day.year, day.month, day.day)),
                            child: Container(
                              decoration: BoxDecoration(
                                color: inMonth ? _ScheduleScreenWebState._cellBg : _ScheduleScreenWebState._cellOtherMonthBg,
                                border: const Border(
                                  right: BorderSide(color: _ScheduleScreenWebState._line),
                                  bottom: BorderSide(color: _ScheduleScreenWebState._line),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Text(
                                                '${day.day}',
                                                style: TextStyle(
                                                  color: dayColor,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              if (isFocus)
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: const BoxDecoration(
                                                    color: _ScheduleScreenWebState._accent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (isHol)
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(maxWidth: 46),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCEEFF),
                                                borderRadius: BorderRadius.circular(999),
                                                border: Border.all(color: const Color(0xFFDCEEFF)),
                                              ),
                                              child: Text(
                                                holName ?? '휴일',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                softWrap: false,
                                                style: const TextStyle(
                                                  color: Color(0xFF000000),
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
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
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}
