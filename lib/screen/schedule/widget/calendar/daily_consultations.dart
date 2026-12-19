part of '../../schedule_screen_web.dart';

extension _DailyConsultations on _ScheduleScreenWebState {
  // ===========================
  // ✅ 수정9차: 상세 오픈
  // ===========================
  void _openDetail(String receptionId) {
    // ✅ 수정11차(핵심): 전체화면 상세 금지 → 무조건 중앙 팝업만
    _openCenterPopup(receptionId);
  }

  // ===========================
  // ✅ 수정12차(경량화1차): viewMode별 receptions limit
  // ===========================
  int _receptionsLimitForView() {
    if (_viewMode == '일') return 150;
    if (_viewMode == '주') return 200;
    return 500;
  }

  // ===========================
  // ✅ 수정12차(경량화1차): viewMode별 holidays range(상단 1회 구독)
  // ===========================
  ({DateTime start, DateTime end}) _holidayRangeForView() {
    if (_viewMode == '주') {
      final ws = _weekStart(_focusDay);
      final we = _weekEnd(_focusDay);
      return (start: ws, end: we);
    }
    if (_viewMode == '일') {
      final ds = _dayStart(_focusDay);
      final de = _dayEnd(_focusDay);
      return (start: ds, end: de);
    }
    if (_viewMode == '일정목록') {
      return (start: _monthStart, end: _monthEnd);
    }
    final cells = _buildMonthCells(_month);
    final s0 = DateTime(cells.first.year, cells.first.month, cells.first.day);
    final e0 = DateTime(cells.last.year, cells.last.month, cells.last.day, 23, 59, 59);
    return (start: s0, end: e0);
  }

  // ===========================
  // ✅ 수정13-1차: 좌측 "오늘상담" = _focusDay 기준 상담(미팅) 목록
  // ===========================
  List<_ScheduleItem> _todayConsultItems(AsyncSnapshot<QuerySnapshot> snap) {
    final ds = _dayStart(_focusDay);
    final de = _dayEnd(_focusDay);

    final items = _buildItemsFromSnapshotRange(snap, start: ds, end: de);

    // 상담(미팅)만: 타이틀에 [상담방법]이 붙는 구조를 활용
    final onlyMeeting = items.where((it) => it.title.contains('[')).toList()
      ..sort((a, b) => a.when.compareTo(b.when));

    return onlyMeeting;
  }

  Widget _todayConsultListBox(AsyncSnapshot<QuerySnapshot> snap) {
    final list = _todayConsultItems(snap);

    final header = DateFormat('M/d').format(_focusDay);
    final dow = ['일', '월', '화', '수', '목', '금', '토'][_focusDay.weekday % 7];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _ScheduleScreenWebState._line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('오늘상담 ($header $dow)',
              style: const TextStyle(color: _ScheduleScreenWebState._text, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const Text('• 해당 날짜 상담 일정이 없습니다.',
                style: TextStyle(color: _ScheduleScreenWebState._muted))
          else
            ...list.take(8).map((it) => InkWell(
              onTap: () => _openCenterPopup(it.sourceDocId),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        it.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ScheduleScreenWebState._text,
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )),
          if (list.length > 8)
            Text('• 외 ${list.length - 8}건',
                style: const TextStyle(color: _ScheduleScreenWebState._muted, fontSize: 12)),
        ],
      ),
    );
  }
}
