// lib/widget/timeline/timeline_item.dart
// ============================================================
// TimelineItem
// - 타임라인 공통 모델
// ============================================================

class TimelineItem {
  final DateTime date;
  final String title;
  final String? description;

  TimelineItem({
    required this.date,
    required this.title,
    this.description,
  });
}
