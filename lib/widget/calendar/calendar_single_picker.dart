import 'package:flutter/material.dart';
import '../overlay/anchored_popover.dart';

/// =====================================================================
/// CalendarSinglePickerPopover
/// - 단일 날짜 선택(입주예정일) 팝오버 공통 위젯
/// =====================================================================
class CalendarSinglePickerPopover {
  final AnchoredPopoverController _popover = AnchoredPopoverController();

  void close() => _popover.close();

  void show({
    required BuildContext context,
    required GlobalKey anchorKey,
    required DateTime? initial,
    required ValueChanged<DateTime> onPicked,
    String title = '날짜 선택',
    double width = 420,
    double height = 480,
  }) {
    DateTime temp = initial ?? DateTime.now();

    _popover.show(
      context: context,
      anchorKey: anchorKey,
      width: width,
      height: height,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            _header(title),
            CalendarDatePicker(
              initialDate: temp,
              firstDate: DateTime(DateTime.now().year - 2),
              lastDate: DateTime(DateTime.now().year + 3),
              onDateChanged: (d) => temp = DateTime(d.year, d.month, d.day),
            ),
            _actions(
              onCancel: _popover.close,
              onOk: () {
                onPicked(temp);
                _popover.close();
              },
            ),
          ],
        ),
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
