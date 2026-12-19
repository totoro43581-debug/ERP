part of '../../schedule_screen_web.dart';

extension _DayAndListViews on _ScheduleScreenWebState {
  String _formatDayHeader(DateTime d) {
    final dow = ['일', '월', '화', '수', '목', '금', '토'][d.weekday % 7];
    return '${DateFormat('yyyy.MM.dd').format(d)} ($dow)';
  }

  Widget _dayList(AsyncSnapshot<QuerySnapshot> snap) {
    final ds = _dayStart(_focusDay);
    final de = _dayEnd(_focusDay);

    final items = _buildItemsFromSnapshotRange(snap, start: ds, end: de);

    final isHol = _isHoliday(_focusDay);
    final holName = _holidayName(_focusDay);

    if (items.isEmpty) {
      return Center(
        child: Text(
          '${_formatDayHeader(_focusDay)}${isHol ? ' · ${holName ?? '휴일'}' : ''} 일정이 없습니다.',
          style: const TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800),
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _ScheduleScreenWebState._line))),
          child: Row(
            children: [
              Text(
                '${_formatDayHeader(_focusDay)}${isHol ? ' · ${holName ?? '휴일'}' : ''}',
                style: const TextStyle(color: _ScheduleScreenWebState._text, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: _ScheduleScreenWebState._line),
            itemBuilder: (context, i) {
              final it = items[i];
              return InkWell(
                onTap: () => _openCenterPopup(it.sourceDocId),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          it.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _ScheduleScreenWebState._text, fontSize: 13.2, height: 1.25),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _listHeader(DateTime day) {
    final isHol = _isHoliday(day);
    final holName = _holidayName(day);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _ScheduleScreenWebState._line))),
      child: Row(
        children: [
          Text(
            '${_formatDayHeader(day)}${isHol ? ' · ${holName ?? '휴일'}' : ''}',
            style: const TextStyle(color: _ScheduleScreenWebState._text, fontWeight: FontWeight.w900),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _listItemTile(_ScheduleItem it) {
    return InkWell(
      onTap: () => _openCenterPopup(it.sourceDocId),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                it.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _ScheduleScreenWebState._text, fontSize: 13.2, height: 1.25),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scheduleListView(AsyncSnapshot<QuerySnapshot> snap) {
    final items = _buildItemsFromSnapshotRange(snap, start: _monthStart, end: _monthEnd);
    if (items.isEmpty) {
      return const Center(
        child: Text('표시할 일정이 없습니다.', style: TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800)),
      );
    }

    final byDay = _groupByDay(items);
    final keys = byDay.keys.toList()..sort();

    final sections = <_ListSection>[];
    for (final k in keys) {
      final day = DateFormat('yyyy-MM-dd').parseStrict(k);
      sections.add(_ListSection.header(day));
      for (final it in byDay[k]!) {
        sections.add(_ListSection.item(it));
      }
    }

    return ListView.builder(
      itemCount: sections.length,
      itemBuilder: (context, index) {
        final sec = sections[index];
        if (sec.isHeader) return _listHeader(sec.day!);
        return Column(
          children: [
            _listItemTile(sec.item!),
            const Divider(height: 1, color: _ScheduleScreenWebState._line),
          ],
        );
      },
    );
  }
}
