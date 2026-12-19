part of '../../schedule_screen_web.dart';

extension _CalendarToolbar on _ScheduleScreenWebState {
  // ===========================
  // 상단 헤더 + 토글
  // ===========================
  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _ScheduleScreenWebState._line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: _ScheduleScreenWebState._muted, size: 18),
      ),
    );
  }

  Widget _pillBtn(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _ScheduleScreenWebState._line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(text,
              style: const TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _modeToggle(String text) {
    final active = _viewMode == text;
    return InkWell(
      onTap: () {
        _updateView(() {
          _viewMode = text;

          if (text == '일') {
            final now = DateTime.now();
            _focusDay = DateTime(now.year, now.month, now.day);
          }

          if (text == '주') {
            final now = DateTime.now();
            _focusDay = DateTime(now.year, now.month, now.day);
          }
        });
      },
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        margin: const EdgeInsets.only(left: 6),
        decoration: BoxDecoration(
          color: active ? _ScheduleScreenWebState._chip : Colors.white,
          border: Border.all(color: active ? _ScheduleScreenWebState._accent : _ScheduleScreenWebState._line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: active ? _ScheduleScreenWebState._accent : _ScheduleScreenWebState._muted,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _topHeader() {
    final title = DateFormat('yyyy년 M월').format(_month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        children: [
          _iconBtn(Icons.chevron_left, _prevMonth),
          const SizedBox(width: 6),
          _iconBtn(Icons.chevron_right, _nextMonth),
          const SizedBox(width: 10),
          _pillBtn('오늘', _today),
          const Spacer(),
          Text(title, style: const TextStyle(color: _ScheduleScreenWebState._text, fontSize: 20, fontWeight: FontWeight.w900)),
          const Spacer(),
          Row(
            children: [
              _modeToggle('월'),
              _modeToggle('주'),
              _modeToggle('일'),
              _modeToggle('일정목록'),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================
  // 범례(생략 없이 유지)
  // ===========================
  Widget _legendDot(Color c) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black12)),
    );
  }

  Widget _legendItem(Color dot, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _legendDot(dot),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: _ScheduleScreenWebState._muted, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _legendRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text('※ 시공항목 체크여부 확인:',
                style: TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(width: 12),
            _legendItem(const Color(0xFF000000), '아직 체크 안함'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF000000), '시공전 체크완료'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF000000), '시공후 체크완료'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF000000), '모두 체크 완료'),
            const SizedBox(width: 14),
            _legendItem(const Color(0xFF000000), '시공전 확인요망'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF000000), '시공후 확인요망'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF000000), '시공진행 모두 확인요망'),
          ],
        ),
      ),
    );
  }
}
