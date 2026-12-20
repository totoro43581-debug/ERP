part of '../../reception_register_screen_web.dart';

extension _DatePickers on _ReceptionRegisterScreenWebState {
  // ✅ 단일 날짜 선택(공통 위젯 사용)
  void _openSingleDatePicker({
    required GlobalKey anchorKey,
    required DateTime? initial,
    required ValueChanged<DateTime> onPicked,
  }) {
    OverlayRegistry.closeAll();
    _popover.close();

    _singlePicker.show(
      context: context,
      anchorKey: anchorKey,
      initial: initial,
      onPicked: onPicked,
      title: '입주예정일 선택',
      width: 420,
      height: 480,
    );
  }

  // ✅ 날짜+시간 선택(공통 위젯 사용)
  void _openDateTimePicker({
    required GlobalKey anchorKey,
    required DateTime? initialDate,
    required int initialHour,
    required int initialMinute,
    String title = '상담예약일시 선택',
    required void Function(DateTime date, int hour, int minute) onPicked,
  }) {
    OverlayRegistry.closeAll();
    _popover.close();

    _dateTimePicker.show(
      context: context,
      anchorKey: anchorKey,
      initialDate: initialDate,
      initialHour: initialHour,
      initialMinute: initialMinute,
      onPicked: onPicked,
      title: title,
      width: 640,
      height: 520,
    );
  }

  // ✅ 시공예정일 "기간" 2개월 패널 팝오버
  void _showRangePopoverSynced({
    required GlobalKey anchorKey,
    required DateTimeRange? initial,
    required ValueChanged<DateTimeRange> onPicked,
  }) {
    OverlayRegistry.closeAll();
    _singlePicker.close();
    _dateTimePicker.close();

    DateTime d(DateTime v) => DateTime(v.year, v.month, v.day);
    final now = DateTime.now();

    DateTimeRange temp = initial ??
        DateTimeRange(
          start: d(now),
          end: d(now.add(const Duration(days: 1))),
        );

    DateTime? startSel = d(temp.start);
    DateTime? endSel = d(temp.end);
    bool pickingStart = endSel == null;

    DateTime leftMonth = DateTime((startSel ?? now).year, (startSel ?? now).month, 1);
    DateTime rightMonth = CalendarUtils.addMonths(leftMonth, 1);

    void handlePick(StateSetter setSB, DateTime pickedRaw) {
      final picked = d(pickedRaw);
      if (pickingStart || startSel == null) {
        startSel = picked;
        endSel = null;
        pickingStart = false;
      } else {
        if (picked.isBefore(startSel!)) {
          startSel = picked;
          endSel = null;
          pickingStart = false;
        } else {
          endSel = picked;
          pickingStart = true;
        }
      }
      setSB(() {});
    }

    final content = StatefulBuilder(
      builder: (context, setSB) {
        return SizedBox(
          width: 760,
          child: Column(
            children: [
              _popoverHeader('시공예정일(기간) 선택'),
              Row(
                children: [
                  Expanded(
                    child: _buildMonthPanel(
                      month: leftMonth,
                      start: startSel,
                      end: endSel,
                      onPrev: () => setSB(() {
                        leftMonth = CalendarUtils.addMonths(leftMonth, -1);
                        rightMonth = CalendarUtils.addMonths(leftMonth, 1);
                      }),
                      onNext: () => setSB(() {
                        leftMonth = CalendarUtils.addMonths(leftMonth, 1);
                        rightMonth = CalendarUtils.addMonths(leftMonth, 1);
                      }),
                      onPick: (d) => handlePick(setSB, d),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: _buildMonthPanel(
                      month: rightMonth,
                      start: startSel,
                      end: endSel,
                      onPrev: () => setSB(() {
                        rightMonth = CalendarUtils.addMonths(rightMonth, -1);
                        leftMonth = CalendarUtils.addMonths(rightMonth, -1);
                      }),
                      onNext: () => setSB(() {
                        rightMonth = CalendarUtils.addMonths(rightMonth, 1);
                        leftMonth = CalendarUtils.addMonths(rightMonth, -1);
                      }),
                      onPick: (d) => handlePick(setSB, d),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 24,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      (startSel == null)
                          ? ''
                          : (endSel == null)
                          ? '시작: ${DateFormat('yyyy-MM-dd').format(startSel!)}'
                          : '선택: ${DateFormat('yyyy-MM-dd').format(startSel!)} ~ ${DateFormat('yyyy-MM-dd').format(endSel!)}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ),
              ),
              _popoverActions(
                onOk: () {
                  if (startSel == null) {
                    _popover.close();
                    return;
                  }
                  final start = startSel!;
                  final end = endSel ?? startSel!;
                  onPicked(DateTimeRange(start: start, end: end));
                  _popover.close();
                },
                onClose: _popover.close,
              ),
            ],
          ),
        );
      },
    );

    _popover.show(
      context: context,
      anchorKey: anchorKey,
      width: 760,
      height: 500,
      child: content,
    );
  }
}
