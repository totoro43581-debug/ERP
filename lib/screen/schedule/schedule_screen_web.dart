// lib/screen/schedule/schedule_screen_web.dart
// ===================================================================
// 통합일정 (Web)
// - 수정1차: UI 1차 구현(좌측 필터 + 월 캘린더 보드형 그리드)
// - 데이터A: Firestore 기존 컬렉션 기반(1차는 receptions에서 "표시" 위주)
// - 목표A: 스크린샷과 같은 다크톤 보드 캘린더 레이아웃 재현
// ===================================================================

import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ScheduleScreenWeb extends StatefulWidget {
  const ScheduleScreenWeb({super.key});

  @override
  State<ScheduleScreenWeb> createState() => _ScheduleScreenWebState();
}

class _ScheduleScreenWebState extends State<ScheduleScreenWeb> {
  // ===========================
  // 수정1차: 좌측 필터 상태
  // ===========================
  String _roleTab = '전체';   // 전체/미팅/시공/디자이너/지원
  String _spaceTab = '전체';  // 전체/주거/상업
  String _branchTab = '전체'; // 전체/수성/월성

  bool _foldProject = false;
  bool _foldManager = false;
  bool _foldCommon = false;

  // ===========================
  // 수정1차: 월 상태
  // ===========================
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  // ===========================
  // 수정1차: 다크 테마 컬러
  // ===========================
  static const Color _bg = Color(0xFF1E1F21);
  static const Color _panel = Color(0xFF242628);
  static const Color _line = Color(0xFF34373A);
  static const Color _text = Color(0xFFEDEDED);
  static const Color _muted = Color(0xFFB9B9B9);
  static const Color _accent = Color(0xFF2DD4BF);
  static const Color _chip = Color(0xFF2A2C2F);
  static const Color _cellBg = Color(0xFF1C1D1F);

  // ===========================
  // 데이터 유틸
  // ===========================
  String s(dynamic v) => (v ?? '').toString();

  Color _parseHex(String? hex) {
    if (hex == null) return Colors.white30;
    final h = hex.trim();
    if (h.isEmpty) return Colors.white30;
    try {
      final v = h.startsWith('#') ? h.replaceFirst('#', '0xff') : '0xff$h';
      return Color(int.parse(v));
    } catch (_) {
      return Colors.white30;
    }
  }

  DateTime? _pickEventDate(Map<String, dynamic> data) {
    // 수정1차: 표시 우선(가능한 키들을 최대한 수용)
    final v = data['reservationDateTime'] ??
        data['consultReservedAt'] ??
        data['reservedAt'] ??
        data['scheduleAt'] ??
        data['consultationAt'];

    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String && v.trim().isNotEmpty) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
      try {
        return DateFormat('yyyy-MM-dd HH:mm').parseStrict(v);
      } catch (_) {}
      try {
        return DateFormat('yyyy.MM.dd HH:mm').parseStrict(v);
      } catch (_) {}
    }
    return null;
  }

  String _formatTime(DateTime dt) {
    final a = dt.hour < 12 ? '오전' : '오후';
    int h = dt.hour % 12;
    if (h == 0) h = 12;
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$a $h:$mm';
  }

  String _eventTitle(Map<String, dynamic> d, DateTime dt) {
    final type = s(d['consultType'] ?? d['type'] ?? d['receptionType']).trim();
    final addr = s(d['address'] ?? d['address1'] ?? d['addr1']).trim();
    final proj = s(d['projectName'] ?? d['project'] ?? d['title']).trim();
    final name = s(d['customerName'] ?? d['name']).trim();
    final head = type.isEmpty ? '' : '[$type] ';
    final body = proj.isNotEmpty ? proj : (addr.isNotEmpty ? addr : name);
    final t = (head + body).trim();
    return '${_formatTime(dt)} ${t.isEmpty ? '(제목 없음)' : t}';
  }

  Color _eventDotColor(Map<String, dynamic> d) {
    final hex = (d['managerColor'] ?? d['color'] ?? d['assignedManagerColor'])?.toString();
    return _parseHex(hex);
  }

  // ===========================
  // 달력 계산 (6주 x 7일)
  // ===========================
  List<DateTime> _buildMonthCells(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final weekday = first.weekday % 7; // Sun=0
    final start = first.subtract(Duration(days: weekday));
    return List.generate(42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  bool _inMonth(DateTime d) => d.month == _month.month && d.year == _month.year;

  void _prevMonth() => setState(() => _month = DateTime(_month.year, _month.month - 1, 1));
  void _nextMonth() => setState(() => _month = DateTime(_month.year, _month.month + 1, 1));
  void _today() {
    final now = DateTime.now();
    setState(() => _month = DateTime(now.year, now.month, 1));
  }

  // ===========================
  // 좌측 필터 UI
  // ===========================
  Widget _segButton(String text, String selected, ValueChanged<String> onTap) {
    final active = text == selected;
    return InkWell(
      onTap: () => setState(() => onTap(text)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? _chip : Colors.transparent,
          border: Border.all(color: active ? _accent : _line),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: active ? _accent : _muted,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _segRow(List<String> items, String selected, ValueChanged<String> onTap) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((t) => _segButton(t, selected, onTap)).toList(),
    );
  }

  Widget _foldHeader(String title, bool folded, VoidCallback onToggle) {
    return InkWell(
      onTap: onToggle,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _panel,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(title, style: const TextStyle(color: _text, fontWeight: FontWeight.w800)),
            const Spacer(),
            Icon(folded ? Icons.add : Icons.remove, color: _muted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _miniListPlaceholder(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF202225),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(color: _muted)),
    );
  }

  Widget _leftPanel() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: _panel,
        border: Border(right: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('통합일정', style: TextStyle(color: _text, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),

          _segRow(const ['전체', '미팅', '시공', '디자이너', '지원'], _roleTab, (v) => _roleTab = v),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF202225),
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('공간', style: TextStyle(color: _muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                _segRow(const ['전체', '주거', '상업'], _spaceTab, (v) => _spaceTab = v),
                const SizedBox(height: 10),
                const Text('지점', style: TextStyle(color: _muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                _segRow(const ['전체', '수성', '월성'], _branchTab, (v) => _branchTab = v),
              ],
            ),
          ),

          const SizedBox(height: 12),

          _foldHeader('프로젝트', _foldProject, () => setState(() => _foldProject = !_foldProject)),
          if (!_foldProject) ...[
            const SizedBox(height: 8),
            _miniListPlaceholder('프로젝트 항목(2차)'),
          ],
          const SizedBox(height: 10),

          _foldHeader('매니저', _foldManager, () => setState(() => _foldManager = !_foldManager)),
          if (!_foldManager) ...[
            const SizedBox(height: 8),
            _miniListPlaceholder('매니저 항목(2차)'),
          ],
          const SizedBox(height: 10),

          _foldHeader('공용', _foldCommon, () => setState(() => _foldCommon = !_foldCommon)),
          if (!_foldCommon) ...[
            const SizedBox(height: 8),
            _miniListPlaceholder('공용 항목(2차)'),
          ],

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF202225),
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘상담', style: TextStyle(color: _text, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text('• (수정1차) 오늘 목록은 2차에서 연결합니다.', style: TextStyle(color: _muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================
  // 상단 헤더 + 범례
  // ===========================
  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFF202225),
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: _muted, size: 18),
      ),
    );
  }

  Widget _pillBtn(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF202225),
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(text, style: const TextStyle(color: _muted, fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _toggle(String text, bool active) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      margin: const EdgeInsets.only(left: 6),
      decoration: BoxDecoration(
        color: active ? _chip : const Color(0xFF202225),
        border: Border.all(color: active ? _accent : _line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: active ? _accent : _muted,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _topHeader() {
    final title = DateFormat('yyyy년 M월').format(_month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        children: [
          _iconBtn(Icons.chevron_left, _prevMonth),
          const SizedBox(width: 6),
          _iconBtn(Icons.chevron_right, _nextMonth),
          const SizedBox(width: 10),
          _pillBtn('오늘', _today),

          const Spacer(),

          Text(title, style: const TextStyle(color: _text, fontSize: 20, fontWeight: FontWeight.w900)),

          const Spacer(),

          Row(
            children: [
              _toggle('월', true),
              _toggle('주', false),
              _toggle('일', false),
              _toggle('일정목록', false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color c) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black26)),
    );
  }

  Widget _legendItem(Color dot, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _legendDot(dot),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _legendRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text('※ 시공항목 체크여부 확인:', style: TextStyle(color: _muted, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(width: 12),
            _legendItem(const Color(0xFF6B7280), '아직 체크 안함'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF22C55E), '시공전 체크완료'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF10B981), '시공후 체크완료'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFF059669), '모두 체크 완료'),
            const SizedBox(width: 14),
            _legendItem(const Color(0xFFEF4444), '시공전 확인요망'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFFDC2626), '시공후 확인요망'),
            const SizedBox(width: 10),
            _legendItem(const Color(0xFFB91C1C), '시공진행 모두 확인요망'),
          ],
        ),
      ),
    );
  }

  // ===========================
  // 메인 캘린더(보드형)
  // ===========================
  Widget _weekdayHeader() {
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF202225), border: Border.all(color: _line)),
      child: Row(
        children: List.generate(7, (i) {
          return Expanded(
            child: Container(
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border(right: BorderSide(color: i == 6 ? Colors.transparent : _line))),
              child: Text(days[i], style: const TextStyle(color: _muted, fontWeight: FontWeight.w800)),
            ),
          );
        }),
      ),
    );
  }

  List<_ScheduleItem> _dummyItemsForDay(DateTime day) {
    if (!_inMonth(day)) return const [];
    if (day.day % 11 != 0) return const [];
    return [
      _ScheduleItem(
        when: DateTime(day.year, day.month, day.day, 10, 0),
        title: '오전 10:00 [상담] 대구 수성구 샘플 일정',
        dot: const Color(0xFF7C4DFF),
      ),
      _ScheduleItem(
        when: DateTime(day.year, day.month, day.day, 13, 30),
        title: '오후 1:30 [실측] 현장 점검',
        dot: const Color(0xFF22C55E),
      ),
    ];
  }

  List<_ScheduleItem> _mapDocsToItems(List<QueryDocumentSnapshot> docs) {
    final items = <_ScheduleItem>[];

    for (final doc in docs) {
      final d = (doc.data() as Map<String, dynamic>);
      final dt = _pickEventDate(d);
      if (dt == null) continue;

      // 수정1차: 필터는 "필드가 있을 때만" 보수적으로 적용
      if (_roleTab != '전체') {
        final roleGuess = s(d['scheduleType'] ?? d['roleType'] ?? d['category']);
        if (roleGuess.isNotEmpty && !roleGuess.contains(_roleTab)) continue;
      }
      if (_spaceTab != '전체') {
        final space = s(d['spaceType'] ?? d['space'] ?? d['spaceAuth']);
        if (space.isNotEmpty && !space.contains(_spaceTab)) continue;
      }
      if (_branchTab != '전체') {
        final branch = s(d['branch'] ?? d['branchAuth'] ?? d['simpleRegion']);
        if (branch.isNotEmpty && !branch.contains(_branchTab)) continue;
      }

      items.add(_ScheduleItem(
        when: dt,
        title: _eventTitle(d, dt),
        dot: _eventDotColor(d),
      ));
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
    return map;
  }

  Widget _scheduleLine(_ScheduleItem it) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              it.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _text, fontSize: 11.8, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarGrid(AsyncSnapshot<QuerySnapshot> snap) {
    final cells = _buildMonthCells(_month);

    final firestoreItems = snap.hasData ? _mapDocsToItems(snap.data!.docs) : <_ScheduleItem>[];
    final allItems = <_ScheduleItem>[
      ...firestoreItems,
      ...cells.expand(_dummyItemsForDay),
    ];
    final byDay = _groupByDay(allItems);

    return Column(
      children: [
        _weekdayHeader(),
        Expanded(
          child: Column(
            children: List.generate(6, (week) {
              final rowDays = cells.sublist(week * 7, week * 7 + 7);
              return Row(
                children: rowDays.map((day) {
                  final key = DateFormat('yyyy-MM-dd').format(day);
                  final list = byDay[key] ?? const <_ScheduleItem>[];
                  final dim = _inMonth(day) ? 1.0 : 0.45;

                  return Expanded(
                    child: Container(
                      height: 155,
                      decoration: BoxDecoration(
                        color: _cellBg,
                        border: Border(
                          right: BorderSide(color: _line),
                          bottom: BorderSide(color: _line),
                        ),
                      ),
                      child: Opacity(
                        opacity: dim,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      color: _inMonth(day) ? _text : _muted,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Expanded(
                                child: ListView.builder(
                                  itemCount: list.length,
                                  padding: EdgeInsets.zero,
                                  itemBuilder: (context, i) => _scheduleLine(list[i]),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: Row(
        children: [
          _leftPanel(),
          Expanded(
            child: Column(
              children: [
                _topHeader(),
                _legendRow(),
                const Divider(height: 1, color: _line),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF202225),
                        border: Border.all(color: _line),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: StreamBuilder<QuerySnapshot>(
                        // 수정1차: orderBy 없이 (인덱스/타입 혼재 에러 회피)
                        stream: FirebaseFirestore.instance
                            .collection('receptions')
                            .limit(500)
                            .snapshots(),
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return Center(
                              child: Text(
                                '오류 발생: ${snap.error}',
                                style: const TextStyle(color: _muted),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          if (!snap.hasData) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          // 수정1차: 가로 폭은 화면에 맞추되, 셀이 너무 좁아지지 않게 최소폭 적용
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final minW = math.max(980.0, constraints.maxWidth);
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(
                                  width: minW,
                                  child: _calendarGrid(snap),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleItem {
  final DateTime when;
  final String title;
  final Color dot;

  const _ScheduleItem({
    required this.when,
    required this.title,
    required this.dot,
  });
}
