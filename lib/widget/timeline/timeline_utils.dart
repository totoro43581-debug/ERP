// lib/widget/timeline/timeline_utils.dart
// ============================================================
// TimelineUtils
// - 수정1차: Reception/Consultation 상세에서 쓰는 날짜 파싱/포맷 공통화
// - 수정1차: receptions 문서 기반 타임라인 아이템 생성 공통화
// ============================================================

import 'package:intl/intl.dart';
import 'timeline_item.dart';

class TimelineUtils {
  // ✅ 수정1차: DateFormat 캐시(불필요 생성 방지)
  static final DateFormat _dfDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _dfDateTime = DateFormat('yyyy-MM-dd HH:mm');

  static String s(dynamic v) => (v ?? '').toString();

  // -------------------------------------------------------------------
  // 날짜 파싱(웹에서 들어오는 다양한 형태 대응)
  // - DateTime
  // - ISO String
  // - Timestamp(seconds=...) 문자열
  // - Firestore Timestamp json map {_seconds: , _nanoseconds: }
  // -------------------------------------------------------------------
  static DateTime? asDate(dynamic v) {
    if (v == null) return null;

    try {
      if (v is DateTime) return v;

      if (v is String) {
        final t = v.trim();
        if (t.isEmpty) return null;

        final parsed = DateTime.tryParse(t);
        if (parsed != null) return parsed;

        // Timestamp(seconds=...) 문자열 대응
        if (t.contains('seconds=')) {
          final secStr = t.split('seconds=')[1].split(',').first.trim();
          final sec = int.tryParse(secStr);
          if (sec != null) return DateTime.fromMillisecondsSinceEpoch(sec * 1000);
        }
      }

      // Firestore Timestamp json map {_seconds: , _nanoseconds: }
      if (v is Map && v['_seconds'] is int) {
        return DateTime.fromMillisecondsSinceEpoch((v['_seconds'] as int) * 1000);
      }
    } catch (_) {}

    return null;
  }

  static String fmt(dynamic v, {bool onlyDate = false}) {
    final dt = asDate(v);
    if (dt == null) return '-';
    return onlyDate ? _dfDate.format(dt) : _dfDateTime.format(dt);
  }

  static String fmtDateTime(DateTime dt) => _dfDateTime.format(dt);

  // -------------------------------------------------------------------
  // receptions 문서 기준 타임라인 구성
  // -------------------------------------------------------------------
  static List<TimelineItem> buildReceptionTimelineItems(Map<String, dynamic> data) {
    final List<TimelineItem> items = [];

    // 1) 시공 예정
    final start = asDate(data['constructStart']);
    final end = asDate(data['constructEnd']);
    if (start != null || end != null) {
      items.add(
        TimelineItem(
          date: start ?? end!,
          title: '시공 예정',
          description: '${fmt(start, onlyDate: true)} ~ ${fmt(end, onlyDate: true)}',
        ),
      );
    }

    // 2) 접수 등록
    final createdAt = asDate(data['createdAt'] ?? data['createdAtTs']);
    if (createdAt != null) {
      items.add(
        TimelineItem(
          date: createdAt,
          title: '접수 등록',
          description: '접수 정보가 시스템에 등록되었습니다.',
        ),
      );
    }

    // 3) 상담 예약
    final resDate = asDate(data['reservationDateTime']);
    if (resDate != null) {
      final method = s(data['consultMethod']).trim();
      items.add(
        TimelineItem(
          date: resDate,
          title: '상담 예약',
          description: '상담방법: ${method.isEmpty ? '미지정' : method}',
        ),
      );
    }

    // 4) 입주 예정
    final moveIn = asDate(data['moveInDate']);
    if (moveIn != null) {
      items.add(
        TimelineItem(
          date: moveIn,
          title: '입주 예정',
          description: fmt(moveIn, onlyDate: true),
        ),
      );
    }

    // 5) 마지막 수정
    final updatedAt = asDate(data['updatedAt']);
    if (updatedAt != null) {
      items.add(
        TimelineItem(
          date: updatedAt,
          title: '마지막 수정',
          description: '상담/시공 정보가 수정되었습니다.',
        ),
      );
    }

    // 6) 상담 차수(consultRounds)
    final rounds = data['consultRounds'];
    if (rounds is List) {
      for (int i = 0; i < rounds.length; i++) {
        final r = rounds[i];
        if (r is Map) {
          final dt = asDate(r['dateTime']);
          final method = s(r['method']).trim();
          if (dt != null) {
            items.add(
              TimelineItem(
                date: dt,
                title: '${i + 1}차 상담',
                description: method.isEmpty ? null : '상담방법: $method',
              ),
            );
          }
        }
      }
    }

    items.sort((a, b) => a.date.compareTo(b.date));
    return items;
  }
}
