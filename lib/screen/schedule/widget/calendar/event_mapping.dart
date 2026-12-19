part of '../../schedule_screen_web.dart';

extension _EventMapping on _ScheduleScreenWebState {
  Color _parseHex(String? hex) {
    if (hex == null) return _ScheduleScreenWebState._muted.withOpacity(0.6);
    final h = hex.trim();
    if (h.isEmpty) return _ScheduleScreenWebState._muted.withOpacity(0.6);
    try {
      final v = h.startsWith('#') ? h.replaceFirst('#', '0xff') : '0xff$h';
      return Color(int.parse(v));
    } catch (_) {
      return _ScheduleScreenWebState._muted.withOpacity(0.6);
    }
  }

  DateTime? _parseAnyDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;

    if (v is String) {
      final t = v.trim();
      if (t.isEmpty) return null;

      try {
        return DateTime.parse(t);
      } catch (_) {}

      try {
        return DateFormat('yyyy-MM-dd HH:mm').parseStrict(t);
      } catch (_) {}

      try {
        return DateFormat('yyyy.MM.dd HH:mm').parseStrict(t);
      } catch (_) {}

      try {
        return DateFormat('yy-MM-dd HH:mm').parseStrict(t);
      } catch (_) {}
    }

    return null;
  }

  List<_ScheduleItem> _extractEventsFromDoc(String docId, Map<String, dynamic> d) {
    final items = <_ScheduleItem>[];

    final singleKeys = <String>[
      'reservationDateTime',
      'consultReservedAt',
      'reservedAt',
      'scheduleAt',
      'consultationAt',
      'reservationDate',
    ];

    final multiKeys = <String>[
      'reservationDateTime1',
      'reservationDateTime2',
      'reservationDateTime3',
      'reservationDateTime4',
      'consultReservedAt1',
      'consultReservedAt2',
      'consultReservedAt3',
      'consultReservedAt4',
    ];

    final listKeys = <String>[
      'consultRounds',
      'rounds',
      'consultSteps',
      'steps',
      'consultations',
    ];

    final dot = _eventDotColor(d);

    for (final k in singleKeys) {
      final dt = _parseAnyDate(d[k]);
      if (dt == null) continue;
      items.add(_ScheduleItem(
        when: dt,
        title: _eventTitle(d, dt, roundLabel: null),
        dot: dot,
        sourceDocId: docId,
      ));
    }

    for (final k in multiKeys) {
      final dt = _parseAnyDate(d[k]);
      if (dt == null) continue;

      final m = RegExp(r'(\d+)$').firstMatch(k);
      final round = m?.group(1);
      final label = round != null ? '$round차' : null;

      items.add(_ScheduleItem(
        when: dt,
        title: _eventTitle(d, dt, roundLabel: label),
        dot: dot,
        sourceDocId: docId,
      ));
    }

    for (final lk in listKeys) {
      final v = d[lk];
      if (v is! List) continue;

      for (final e in v) {
        if (e is! Map) continue;
        final em = Map<String, dynamic>.from(e);

        final dt = _parseAnyDate(
          em['dateTime'] ??
              em['datetime'] ??
              em['at'] ??
              em['when'] ??
              em['reservationDateTime'] ??
              em['reservedAt'] ??
              em['consultReservedAt'],
        );
        if (dt == null) continue;

        final roundVal = em['round'] ?? em['step'] ?? em['order'];
        final label = (roundVal != null && roundVal.toString().trim().isNotEmpty)
            ? '${roundVal.toString().trim()}차'
            : null;

        items.add(_ScheduleItem(
          when: dt,
          title: _eventTitle(d, dt, roundLabel: label),
          dot: dot,
          sourceDocId: docId,
        ));
      }
    }

    final seen = <String>{};
    final unique = <_ScheduleItem>[];
    for (final it in items) {
      final key = '${it.sourceDocId}|${it.when.toIso8601String()}|${it.title}';
      if (seen.add(key)) unique.add(it);
    }

    unique.sort((a, b) => a.when.compareTo(b.when));
    return unique;
  }

  String _formatTime(DateTime dt) {
    final a = dt.hour < 12 ? '오전' : '오후';
    int h = dt.hour % 12;
    if (h == 0) h = 12;
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$a $h:$mm';
  }

  // ✅ 수정13차: 미팅방법(상담방법) 우선 표기 + 1줄 타이틀에 맞는 구성
  String _eventTitle(Map<String, dynamic> d, DateTime dt, {String? roundLabel}) {
    // 1) 미팅방법(상담방법) 우선
    String method = s(
      d['consultMethod'] ??
          d['consultationMethod'] ??
          d['meetingMethod'] ??
          d['method'] ??
          d['counselMethod'] ??
          d['reservationMethod'] ??
          d['상담방법'],
    ).trim();

    // 2) 미팅방법이 비어있으면 기존 분류값으로 fallback
    if (method.isEmpty) {
      method = s(d['consultType'] ?? d['type'] ?? d['receptionType']).trim();
    }

    // 3) 본문(프로젝트/주소/고객명) - 기존과 동일 우선순위
    final proj = s(d['projectName'] ?? d['project'] ?? d['title']).trim();
    final addr = s(d['address'] ?? d['address1'] ?? d['addr1']).trim();
    final name = s(d['customerName'] ?? d['name']).trim();

    final body = proj.isNotEmpty ? proj : (addr.isNotEmpty ? addr : name);

    // 4) 출력: "오후 1:00 [전화상담] [2차] 프로젝트명"
    final time = _formatTime(dt);
    final methodPrefix = method.isNotEmpty ? '[$method] ' : '';
    final roundPrefix = (roundLabel != null && roundLabel.trim().isNotEmpty)
        ? '[$roundLabel] '
        : '';

    final title =
    (methodPrefix + roundPrefix + (body.isNotEmpty ? body : '(제목 없음)')).trim();
    return '$time $title';
  }

  // ✅ 수정14차: 도트 색상 = "상담담당자" 색상만
  Color _eventDotColor(Map<String, dynamic> d) {
    final key = s(
      d['consultContractManager'] ??
          d['consultManager'] ??
          d['managerName'] ??
          d['assignedManagerName'],
    ).trim();

    final mapped = _consultColorMap[key];
    if (mapped != null) return mapped;

    final hex = (d['managerColor'] ?? d['color'] ?? d['assignedManagerColor'])?.toString();
    return _parseHex(hex);
  }

  DateTime get _monthStart => DateTime(_month.year, _month.month, 1);
  DateTime get _monthEnd => DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);
}
