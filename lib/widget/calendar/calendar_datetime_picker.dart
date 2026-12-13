import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../common/menu_field.dart';
import '../overlay/anchored_popover.dart';
import 'calendar_utils.dart';

/// =====================================================================
/// CalendarDateTimePickerPopover
/// - 상담예약일시(날짜 + 시/분) 팝오버 공통 위젯
/// =====================================================================
class CalendarDateTimePickerPopover {
  final AnchoredPopoverController _popover = AnchoredPopoverController();

  void close() => _popover.close();

  void show({
    required BuildContext context,
    required GlobalKey anchorKey,
    required DateTime? initialDate,
    required int initialHour,
    required int initialMinute,
    required void Function(DateTime date, int hour, int minute) onPicked,
    String title = '일시 선택',
    double width = 640,
    double height = 520,
  }) {
    final now = DateTime.now();

    DateTime tempDate = initialDate ?? DateTime(now.year, now.month, now.day);
    int tempHour = initialHour;
    int tempMinute = initialMinute;

    final hours = List<int>.generate(24, (i) => i);
    final minutes = List<int>.generate(12, (i) => i * 5);

    _popover.show(
      context: context,
      anchorKey: anchorKey,
      width: width,
      height: height,
      child: StatefulBuilder(
        builder: (context, setSB) {
          return SizedBox(
            width: width,
            child: Column(
              children: [
                _header('$title (${DateFormat('yyyy-MM-dd').format(tempDate)})'),
                CalendarDatePicker(
                  initialDate: tempDate,
                  firstDate: DateTime(now.year - 2),
                  lastDate: DateTime(now.year + 3),
                  onDateChanged: (d) => setSB(() {
                    tempDate = DateTime(d.year, d.month, d.day);
                  }),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: MenuField<int>(
                          label: '시',
                          value: tempHour,
                          items: hours,
                          toText: (v) => CalendarUtils.two(v),
                          onSelected: (v) => setSB(() => tempHour = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MenuField<int>(
                          label: '분',
                          value: tempMinute,
                          items: minutes,
                          toText: (v) => CalendarUtils.two(v),
                          onSelected: (v) => setSB(() => tempMinute = v),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _actions(
                  onCancel: _popover.close,
                  onOk: () {
                    onPicked(tempDate, tempHour, tempMinute);
                    _popover.close();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(String title) {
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

  Widget _actions({
    required VoidCallback onCancel,
    required VoidCallback onOk,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: onCancel, child: const Text('닫기')),
          const SizedBox(width: 8),
          FilledButton(onPressed: onOk, child: const Text('확인')),
        ],
      ),
    );
  }
}
