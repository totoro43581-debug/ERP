part of '../../schedule_screen_web.dart';

extension _EventGroups on _ScheduleScreenWebState {
  // ===========================
  // 공통: 스냅샷 → 이벤트 리스트(범위)
  // ===========================
  List<_ScheduleItem> _buildItemsFromSnapshotRange(
      AsyncSnapshot<QuerySnapshot> snap, {
        required DateTime start,
        required DateTime end,
      }) {
    if (!snap.hasData) return const [];
    final docs = snap.data!.docs;

    final items = <_ScheduleItem>[];
    for (final doc in docs) {
      final d = (doc.data() as Map<String, dynamic>);
      if (d['isDeleted'] == true) continue;

      // ✅ 수정15차: 역할탭(전체/미팅/시공/디자이너/지원) 필터 고정
      if (_roleTab != '전체') {
        final roleGuess = s(d['scheduleType'] ?? d['roleType'] ?? d['category']).trim();

        bool isMeeting = false;
        if (_parseAnyDate(d['reservationDateTime']) != null) isMeeting = true;
        if (_parseAnyDate(d['consultReservedAt']) != null) isMeeting = true;
        if (_parseAnyDate(d['reservedAt']) != null) isMeeting = true;
        if (_parseAnyDate(d['consultationAt']) != null) isMeeting = true;

        for (final k in const [
          'reservationDateTime1','reservationDateTime2','reservationDateTime3','reservationDateTime4',
          'consultReservedAt1','consultReservedAt2','consultReservedAt3','consultReservedAt4',
        ]) {
          if (_parseAnyDate(d[k]) != null) { isMeeting = true; break; }
        }
        final vList = d['consultRounds'] ?? d['rounds'] ?? d['consultSteps'] ?? d['steps'] ?? d['consultations'];
        if (vList is List && vList.isNotEmpty) isMeeting = true;

        if (_roleTab == '미팅') {
          if (roleGuess.isNotEmpty) {
            if (!roleGuess.contains('미팅') && !roleGuess.contains('상담')) continue;
          } else {
            if (!isMeeting) continue;
          }
        } else if (_roleTab == '시공') {
          if (roleGuess.isNotEmpty) {
            if (!roleGuess.contains('시공') && !roleGuess.contains('공정')) continue;
          } else {
            if (isMeeting) continue;
          }
        } else {
          if (roleGuess.isNotEmpty && !roleGuess.contains(_roleTab)) continue;
        }
      }

      if (_spaceTab != '전체') {
        final space = s(d['spaceType'] ?? d['space'] ?? d['spaceAuth']);
        if (space.isNotEmpty && !space.contains(_spaceTab)) continue;
      }
      if (_branchTab != '전체') {
        final branch = s(d['branch'] ?? d['branchAuth'] ?? d['simpleRegion']);
        if (branch.isNotEmpty && !branch.contains(_branchTab)) continue;
      }

      final extracted = _extractEventsFromDoc(doc.id, d);
      for (final it in extracted) {
        if (it.when.isBefore(start) || it.when.isAfter(end)) continue;
        items.add(it);
      }
    }

    items.sort((a, b) => a.when.compareTo(b.when));
    return items;
  }

  Map<String, List<_ScheduleItem>> _groupByDay(List<_ScheduleItem> items) {
    final map = <String, List<_ScheduleItem>>{};
    for (final it in items) {
      final key = DateFormat('yyyy-MM-dd').format(DateTime(it.when.year, it.when.month, it.when.day));
      map.putIfAbsent(key, () => []);
      map[key]!.add(it);
    }
    for (final k in map.keys) {
      map[k]!.sort((a, b) => a.when.compareTo(b.when));
    }
    return map;
  }
}
