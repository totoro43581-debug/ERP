part of '../../schedule_screen_web.dart';

class _ScheduleItem {
  final DateTime when;
  final String title;
  final Color dot;
  final String sourceDocId;

  const _ScheduleItem({
    required this.when,
    required this.title,
    required this.dot,
    required this.sourceDocId,
  });
}

class _ListSection {
  final bool isHeader;
  final DateTime? day;
  final _ScheduleItem? item;

  const _ListSection._({required this.isHeader, this.day, this.item});

  factory _ListSection.header(DateTime day) => _ListSection._(isHeader: true, day: day);
  factory _ListSection.item(_ScheduleItem item) => _ListSection._(isHeader: false, item: item);
}
