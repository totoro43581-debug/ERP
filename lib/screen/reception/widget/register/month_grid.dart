part of '../../reception_register_screen_web.dart';

extension _MonthGrid on _ReceptionRegisterScreenWebState {
  Widget _buildMonthPanel({
    required DateTime month,
    required DateTime? start,
    required DateTime? end,
    required VoidCallback onPrev,
    required VoidCallback onNext,
    required ValueChanged<DateTime> onPick,
  }) {
    final theme = Theme.of(context);
    final ymText = '${month.year}년 ${month.month}월';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: onPrev,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ymText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: onNext,
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Expanded(child: _DowText('일')),
              Expanded(child: _DowText('월')),
              Expanded(child: _DowText('화')),
              Expanded(child: _DowText('수')),
              Expanded(child: _DowText('목')),
              Expanded(child: _DowText('금')),
              Expanded(child: _DowText('토')),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: _buildMonthGrid(
            month: month,
            start: start,
            end: end,
            onPick: onPick,
            primary: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid({
    required DateTime month,
    required DateTime? start,
    required DateTime? end,
    required ValueChanged<DateTime> onPick,
    required Color primary,
  }) {
    DateTime d(int y, int m, int day) => DateTime(y, m, day);
    final first = d(month.year, month.month, 1);
    final last = d(month.year, month.month + 1, 0);
    final firstWeekday = first.weekday % 7; // 일=0
    final days = last.day;

    final cells = <Widget>[];
    for (int i = 0; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= days; day++) {
      final date = d(month.year, month.month, day);
      final isStart = (start != null &&
          start.year == date.year &&
          start.month == date.month &&
          start.day == day);
      final isEnd =
      (end != null && end.year == date.year && end.month == date.month && end.day == day);

      bool inRange = false;
      if (start != null && end != null) {
        final a = DateTime(start.year, start.month, start.day);
        final b = DateTime(end.year, end.month, end.day);
        inRange = !isStart && !isEnd && (date.isAfter(a) && date.isBefore(b));
      }

      cells.add(
        InkWell(
          onTap: () => onPick(date),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: inRange ? primary.withOpacity(0.12) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isStart || isEnd)
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                Text(
                  '$day',
                  style: TextStyle(
                    color: (isStart || isEnd) ? Colors.white : null,
                    fontWeight: (isStart || isEnd) ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    return GridView.count(
      crossAxisCount: 7,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: cells,
    );
  }

  Widget _popoverHeader(String title) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black.withOpacity(.2))),
      ),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  // ✅ 여기가 “정상 문법” (지영환님 파일은 여기 괄호가 깨져서 전체가 터졌던 상태)
  Widget _popoverActions({
    required VoidCallback onOk,
    required VoidCallback onClose,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: onClose, child: const Text('닫기')),
          const SizedBox(width: 8),
          FilledButton(onPressed: onOk, child: const Text('확인')),
        ],
      ),
    );
  }
}
