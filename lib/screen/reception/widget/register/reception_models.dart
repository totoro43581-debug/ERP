part of '../../reception_register_screen_web.dart';

// ----------------------------------------------------------------------------
// (A) 가벼운 사용자 뷰모델: 드롭다운은 문자열 id만 value로 사용
// ----------------------------------------------------------------------------
class _UserLite {
  final String id;
  final String name;
  final String? email;
  const _UserLite({required this.id, required this.name, this.email});
}

// ----------------------------------------------------------------------------
// (B) 상담 차수(수정폼 전용) 모델
// consultRounds: [{ "dateTime": ISO8601, "method": "전화상담" }, ...]
// ----------------------------------------------------------------------------
class _ConsultRound {
  DateTime date;
  String method;

  _ConsultRound({required this.date, required this.method});

  Map<String, dynamic> toMap() => {
    'dateTime': date.toIso8601String(),
    'method': method,
  };

  static _ConsultRound? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    try {
      final ds = (raw['dateTime'] ?? '').toString();
      final ms = (raw['method'] ?? '').toString();
      if (ds.isEmpty || ms.isEmpty) return null;
      return _ConsultRound(date: DateTime.parse(ds), method: ms);
    } catch (_) {
      return null;
    }
  }
}
