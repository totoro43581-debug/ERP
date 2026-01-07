// lib/widget/list/web_list_utils.dart
// ===================================================================
// WebListUtils
// ✅ 수정1차: 리스트 화면 공통 유틸(날짜/정렬/검색)
// - Screen 파일에서 유틸 제거 → 코드 가독성/재사용성 향상
//
// ✅ 수정2차(경량화):
// - 상담/접수 공통 배정 판정 로직 통합
// - 담당자 표기 로직 통합
// - createdAt 포맷 출력까지 utils로 흡수(DateFormat 중복 제거)
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class WebListUtils {
  static final DateFormat _df = DateFormat('yy-MM-dd HH:mm');

  // -------------------------------------------------------------------
  // 날짜 포맷 (Timestamp / String 혼합 대응)
  // -------------------------------------------------------------------
  static String formatTimestamp(dynamic value) {
    if (value == null) return '-';
    try {
      if (value is Timestamp) {
        return _df.format(value.toDate());
      }
      if (value is String && value.trim().isNotEmpty) {
        final dt = DateTime.tryParse(value);
        if (dt != null) return _df.format(dt);
      }
    } catch (_) {}
    return '-';
  }

  // -------------------------------------------------------------------
  // createdAt 후보키 여러 개에서 안전하게 DateTime 추출
  // -------------------------------------------------------------------
  static DateTime pickCreatedAt(Map<String, dynamic> data) {
    final tsCandidates = [
      data['createdAtTs'],
      data['createdAt'],
      data['reservationDate'],
      data['updatedAt'],
    ];

    for (final v in tsCandidates) {
      if (v is Timestamp) return v.toDate();
    }

    final strCandidates = [
      data['createdAtIso'],
      data['createdAt'],
      data['reservationDateTime'],
    ];

    for (final v in strCandidates) {
      if (v is String && v.trim().isNotEmpty) {
        final dt = DateTime.tryParse(v);
        if (dt != null) return dt;
      }
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  // createdAt → 화면 표시용 포맷
  static String formatCreatedAt(Map<String, dynamic> data) {
    return _df.format(pickCreatedAt(data));
  }

  // -------------------------------------------------------------------
  // 검색 공통 처리
  // -------------------------------------------------------------------
  static bool matchQuery({
    required String query,
    required Iterable<String> candidates,
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;

    return candidates.any((v) => v.toLowerCase().contains(q));
  }

  // -------------------------------------------------------------------
  // 상담/접수 공통: 배정 여부 판정
  // -------------------------------------------------------------------
  static bool isAssigned(Map<String, dynamic> data) {
    final candidates = [
      data['managerName'],
      data['manager'],
      data['assigneeManagerName'],
      data['assigneeName'],
      data['assignedManagerName'],
      data['managerId'],
      data['assigneeId'],
      data['assignedManagerId'],
    ];

    for (final v in candidates) {
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty && s != '-' && s != '—') return true;
    }
    return false;
  }

  // -------------------------------------------------------------------
  // 상담/접수 공통: 담당자 표기
  // -------------------------------------------------------------------
  static String assignedText(Map<String, dynamic> data) {
    return (data['managerName'] ??
        data['manager'] ??
        data['assigneeManagerName'] ??
        data['assigneeName'] ??
        data['assignedManagerName'] ??
        data['managerId'] ??
        data['assigneeId'] ??
        '—')
        .toString();
  }
}
