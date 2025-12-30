// lib/screen/schedule/schedule_screen_web.dart
// ===================================================================
// 통합일정 (Web)
//
// ✅ 수정1차: UI 1차 구현(좌측 필터 + 월 캘린더 보드형 그리드)
// ✅ 수정2차: 화이트 UI, 셀 오버플로우 제거, n차 일정 추출, orderBy 제거(B안)
// ✅ 수정3차: 6주 Row 높이 강제 제거 → Row Expanded 6등분
// ✅ 수정4차: BOTTOM OVERFLOWED 2px 해결(요일헤더 36 정합)
// ✅ 수정5차: 좌측 세그(역할/공간/지점) “무조건 한 줄” + 균등폭 + _foldHeader 복구
// ✅ 수정6차: 일정목록(월 범위) 구현 + 월/일정목록 토글 동작
//
// ✅ 수정7차 (이번 단계)
// - 주/일 토글 실제 동작
// - 기준일(_focusDay) 도입: 주/일 화면 기준
// - 월 캘린더 날짜 클릭 시 기준일 변경
// - 주별: 7일 보드(일~토) + 각 칸 내부 스크롤
// - 일별: 하루 일정 리스트(시간순)
//
// ✅ 수정8차
// - '일' 버튼 클릭 시 기준일(_focusDay)을 무조건 "오늘"로 세팅
// - (추가) '주' 버튼도 동일하게 오늘 기준으로 시작 (원치 않으면 주는 제거 가능)
//
// ✅ 수정9차
// - 일정(프로젝트/텍스트 라인) 클릭 시 해당 receptions 문서 상세페이지 오픈
//   A안: ScheduleScreenWeb 내부에서 Navigator.push로 상세 오픈(즉시 동작)
//   B안(권장): onOpenDetail 콜백이 주어지면 HomeScreenWeb 메인 영역에서 상세 렌더링하도록 위임
//
// ✅ 수정10차 (이번 응답)
// - ✅ 주석(수정1차~수정9차) 원문 100% 유지 (삭제/변경/요약 금지)
// - 수정9차 기능을 “빌드 에러 없이” 동작하도록 정리
//   1) B안: onOpenDetail 콜백이 있으면 receptionId만 넘김
//   2) A안: 콜백이 없으면 Navigator.push로 상세 오픈(내부에서 receptions 문서 1건 로드 후 ReceptionDetailScreenWeb에 data/onBack 전달)
// - 월/주/일/일정목록 모든 라인 클릭 → 동일하게 상세 오픈
//
// ✅ 수정11차 (이번 수정)
// - "전체화면 상세"를 금지하고, 일정 클릭 시 "중앙 팝업(showDialog)"로 상세 표시
// - 휴일 표시 추가
//   1) 주말(일/토) 색 표시
//   2) Firestore holidays 컬렉션(date Timestamp, name String) 있으면 휴일 칩 표시
//
// ✅ 수정12차 (경량화1차)
// - receptions StreamBuilder: includeMetadataChanges 제거(불필요 리빌드 감소)
// - viewMode별 limit 조정(월/목록 500, 주 200, 일 150) → 문서량/연산 감소
// - holidays StreamBuilder를 build 상단 1회로 통합(월/주/일/목록 공용) → 리스너/리빌드 감소
// ===================================================================
//
// ✅ 수정13차 (이번 수정)
// - 팝업 "수정" 버튼을 HomeScreenWeb 메인영역 상담수정 화면으로 연결하기 위한 콜백 추가
//   1) ScheduleScreenWeb.onOpenEdit(receptionId)
//   2) 팝업에서 수정 클릭 시: onOpenEdit 있으면 호출 + 팝업 닫기
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ✅ 수정9차: 상세 화면 import (프로젝트 경로에 맞게 유지/수정)
import 'package:hoho/screen/reception/reception_detail_screen_web.dart';

class ScheduleScreenWeb extends StatefulWidget {
  // ✅ 수정9차(B안): 메인 컨텐츠 내부 교체를 위한 콜백(선택)
  final void Function(String receptionId)? onOpenDetail;

  // ✅ 수정13차: "수정" 버튼을 메인영역 상담수정 화면으로 연결하는 콜백(선택)
  final void Function(String receptionId)? onOpenEdit;

  const ScheduleScreenWeb({
    super.key,
    this.onOpenDetail, // ✅ 수정9차
    this.onOpenEdit, // ✅ 수정13차
  });

  @override
  State<ScheduleScreenWeb> createState() => _ScheduleScreenWebState();
}

class _ScheduleScreenWebState extends State<ScheduleScreenWeb> {
  String _roleTab = '전체';
  String _spaceTab = '전체';
  String _branchTab = '전체';

  bool _foldProject = false;
  bool _foldManager = false;
  bool _foldCommon = false;

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  // 보기 모드
  String _viewMode = '월'; // '월' | '주' | '일' | '일정목록'

  // ✅ 기준일(주/일)
  DateTime _focusDay =
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  static const Color _bg = Color(0xFFF5F7FA);
  static const Color _panel = Colors.white;
  static const Color _line = Color(0xFFE5E7EB);
  static const Color _text = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _accent = Color(0xFF7C4DFF);
  static const Color _chip = Color(0xFFF3F4F6);
  static const Color _cellBg = Colors.white;
  static const Color _cellOtherMonthBg = Color(0xFFF9FAFB);

  String s(dynamic v) => (v ?? '').toString();

  // ✅ 수정11차: 휴일 맵 (yyyy-MM-dd -> name)
  final Map<String, String> _holidayMap = {};

  // ✅ 수정14차: 상담담당자 색상맵(users 기반)
  final Map<String, Color> _consultColorMap = {};


  Color _parseHex(String? hex) {
    if (hex == null) return _muted.withOpacity(0.6);
    final h = hex.trim();
    if (h.isEmpty) return _muted.withOpacity(0.6);
    try {
      final v = h.startsWith('#') ? h.replaceFirst('#', '0xff') : '0xff$h';
      return Color(int.parse(v));
    } catch (_) {
      return _muted.withOpacity(0.6);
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

  List<_ScheduleItem> _extractEventsFromDoc(
      String docId, Map<String, dynamic> d) {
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
      final round = m != null ? m.group(1) : null;
      final label = round != null ? '${round}차' : null;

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
        final em = Map<String, dynamic>.from(e as Map);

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
        final label =
            (roundVal != null && roundVal.toString().trim().isNotEmpty)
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
  String _eventTitle(Map<String, dynamic> d, DateTime dt,
      {String? roundLabel}) {
    // 1) 미팅방법(상담방법) 우선
    String method = s(
      d['consultMethod'] ??
          d['consultationMethod'] ??
          d['meetingMethod'] ??
          d['method'] ??
          d['counselMethod'] ??
          d['reservationMethod'] ??
          d['상담방법'], // 혹시 한글키 저장된 경우 대비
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

    // 4) 출력: "오후 1:00 [전화] [2차] 프로젝트명"
    final time = _formatTime(dt);
    final methodPrefix = method.isNotEmpty ? '[$method] ' : '';
    final roundPrefix = (roundLabel != null && roundLabel.trim().isNotEmpty)
        ? '[$roundLabel] '
        : '';

    final title =
        (methodPrefix + roundPrefix + (body.isNotEmpty ? body : '(제목 없음)'))
            .trim();
    return '$time $title';
  }

  // ✅ 수정14차: 도트 색상 = "상담담당자" 색상만
  Color _eventDotColor(Map<String, dynamic> d) {
    // ✅ 수정14차: receptions 문서에서 상담담당자 이름 추출
    final key = s(
      d['consultContractManager'] ??
          d['consultManager'] ??
          d['managerName'] ??
          d['assignedManagerName'],
    ).trim();

    // ✅ users에서 로드한 색상 맵 우선 적용(상담담당자만)
    final mapped = _consultColorMap[key];
    if (mapped != null) return mapped;

    // fallback(기존 로직 유지)
    final hex = (d['managerColor'] ?? d['color'] ?? d['assignedManagerColor'])?.toString();
    return _parseHex(hex);
  }



  DateTime get _monthStart => DateTime(_month.year, _month.month, 1);
  DateTime get _monthEnd =>
      DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);

  DateTime _dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _dayEnd(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

  DateTime _weekStart(DateTime d) {
    final w = d.weekday % 7; // Sun=0
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: w));
  }

  DateTime _weekEnd(DateTime d) {
    final ws = _weekStart(d);
    return DateTime(ws.year, ws.month, ws.day + 6, 23, 59, 59);
  }

  List<DateTime> _buildMonthCells(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final weekday = first.weekday % 7; // Sun=0
    final start = first.subtract(Duration(days: weekday));
    return List.generate(
        42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  bool _inMonth(DateTime d) => d.month == _month.month && d.year == _month.year;

  void _prevMonth() =>
      setState(() => _month = DateTime(_month.year, _month.month - 1, 1));
  void _nextMonth() =>
      setState(() => _month = DateTime(_month.year, _month.month + 1, 1));

  void _today() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month, 1);
      _focusDay = DateTime(now.year, now.month, now.day);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ===========================
  // ✅ 수정11차: 휴일 스트림/적용
  // - holidays 컬렉션: { date: Timestamp, name: String }
  // - 없으면(컬렉션 자체가 없거나 권한 없으면) "주말 색"만 적용
  // ===========================
  Stream<QuerySnapshot> _holidayStreamForRange(DateTime start, DateTime end) {
    return FirebaseFirestore.instance
        .collection('holidays')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .snapshots();
  }

  void _applyHolidaySnapshot(AsyncSnapshot<QuerySnapshot> snap) {
    _holidayMap.clear();
    if (!snap.hasData) return;

    for (final doc in snap.data!.docs) {
      final d = (doc.data() as Map<String, dynamic>);
      final dt = _parseAnyDate(d['date']);
      if (dt == null) continue;
      final key =
          DateFormat('yyyy-MM-dd').format(DateTime(dt.year, dt.month, dt.day));
      final name = s(d['name']).trim();
      if (name.isNotEmpty) _holidayMap[key] = name;
    }
  }

  bool _isHoliday(DateTime day) {
    final key =
        DateFormat('yyyy-MM-dd').format(DateTime(day.year, day.month, day.day));
    return _holidayMap.containsKey(key);
  }

  String? _holidayName(DateTime day) {
    final key =
        DateFormat('yyyy-MM-dd').format(DateTime(day.year, day.month, day.day));
    return _holidayMap[key];
  }

  // ===========================
  // ✅ 수정11차: 중앙 팝업(모달) 오픈
  // - 전체화면 이동 금지
  // - receptions 문서 1건 로드해서 팝업에 표시
  // ===========================
  Future<void> _openCenterPopup(String receptionId) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: SizedBox(
            width: 560,
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('receptions')
                  .doc(receptionId)
                  .get(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return _popupFrame(
                    title: '오류',
                    body: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('오류 발생: ${snap.error}',
                          style: const TextStyle(color: _muted)),
                    ),
                    onClose: () => Navigator.of(ctx).pop(),
                    onEdit: null,
                    onDelete: null,
                  );
                }

                if (!snap.hasData) {
                  return _popupFrame(
                    title: '불러오는 중...',
                    body: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    onClose: () => Navigator.of(ctx).pop(),
                    onEdit: null,
                    onDelete: null,
                  );
                }

                final doc = snap.data!;
                if (!doc.exists) {
                  return _popupFrame(
                    title: '데이터 없음',
                    body: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('해당 문서를 찾을 수 없습니다.',
                          style: TextStyle(color: _muted)),
                    ),
                    onClose: () => Navigator.of(ctx).pop(),
                    onEdit: null,
                    onDelete: null,
                  );
                }

                final data = (doc.data() as Map<String, dynamic>);

                final title = s(data['projectName'] ??
                        data['project'] ??
                        data['title'] ??
                        data['address'] ??
                        '')
                    .trim();
                final branch =
                    s(data['branch'] ?? data['simpleRegion'] ?? '').trim();

                final customer =
                    s(data['customerName'] ?? data['name'] ?? '').trim();
                final phone = s(data['phone1'] ?? data['phone'] ?? '').trim();

                DateTime? mainDt = _parseAnyDate(
                  data['reservationDateTime'] ??
                      data['consultReservedAt'] ??
                      data['reservedAt'] ??
                      data['scheduleAt'] ??
                      data['consultationAt'] ??
                      data['reservationDate'],
                );

                final prettyDt = (mainDt == null)
                    ? '-'
                    : DateFormat('yyyy-MM-dd HH:mm').format(mainDt);

                // (표시용) 담당자들
                final consultContract = s(data['consultContractManager'] ??
                        data['consultManager'] ??
                        data['managerName'] ??
                        '')
                    .trim();
                final siteMain =
                    s(data['siteManagerMain'] ?? data['siteMain'] ?? '').trim();
                final siteSub =
                    s(data['siteManagerSub'] ?? data['siteSub'] ?? '').trim();

                Future<void> doDelete() async {
                  await FirebaseFirestore.instance
                      .collection('receptions')
                      .doc(receptionId)
                      .update({
                    'isDeleted': true,
                    'deletedAt': FieldValue.serverTimestamp(),
                  });
                }

                return _popupFrame(
                  title: title.isNotEmpty ? title : '(제목 없음)',
                  body: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _kvRow('분류', branch.isEmpty ? '-' : branch),
                        _kvRow('일정', prettyDt),
                        _kvRow('프로젝트', title.isEmpty ? '-' : title),
                        _kvRow('고객정보',
                            '${customer.isEmpty ? '-' : customer}${phone.isEmpty ? '' : ' / $phone'}'),
                        _kvRow('상담/계약',
                            consultContract.isEmpty ? '-' : consultContract),
                        _kvRow('현장 정/부',
                            '${siteMain.isEmpty ? '미지정' : siteMain} / ${siteSub.isEmpty ? '미지정' : siteSub}'),
                        const SizedBox(height: 10),
                        const Divider(height: 1, color: _line),
                        const SizedBox(height: 10),
                        const Text(
                          '※ 수정/삭제는 팝업에서 처리됩니다. (메인영역 수정 연결은 다음 단계)',
                          style: TextStyle(
                              color: _muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  onClose: () => Navigator.of(ctx).pop(),

                  // ✅ 수정13차(핵심): "수정" 버튼 → HomeScreenWeb 메인영역 위임
                  onEdit: () {
                    Navigator.of(ctx).pop(); // 팝업 먼저 닫기
                    if (widget.onOpenEdit != null) {
                      widget.onOpenEdit!(receptionId);
                      return;
                    }

                    // 콜백이 없으면 안내
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'HomeScreenWeb에서 onOpenEdit 콜백 연결이 필요합니다.')),
                      );
                    }
                  },

                  onDelete: () async {
                    try {
                      await doDelete();
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('삭제 완료(휴지통으로 이동)')),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('삭제 실패: $e')),
                        );
                      }
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _popupFrame({
    required String title,
    required Widget body,
    required VoidCallback onClose,
    required VoidCallback? onEdit,
    required Future<void> Function()? onDelete,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _text, fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
              InkWell(
                onTap: onClose,
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(Icons.close, color: _muted),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: _line),
        Flexible(child: SingleChildScrollView(child: body)),
        const Divider(height: 1, color: _line),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: Row(
            children: [
              TextButton(
                onPressed: onClose,
                style: TextButton.styleFrom(
                  foregroundColor: _muted,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                child: const Text('닫기',
                    style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: onEdit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('수정',
                    style: TextStyle(
                        fontWeight: FontWeight.w900, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: (onDelete == null)
                    ? null
                    : () async {
                        await onDelete!(); // ✅ 수정11차(빌드 안정화): nullable 함수 호출 명확화
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('삭제',
                    style: TextStyle(
                        fontWeight: FontWeight.w900, color: Colors.white)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kvRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(k,
                style:
                    const TextStyle(color: _text, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: Text(v,
                style: const TextStyle(
                    color: _muted, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // ===========================
  // ✅ 수정9차: 상세 오픈
  // - ✅ 수정11차에서는 "라인 클릭"은 중앙 팝업으로 처리하므로
  //   이 함수는 '혹시 나중에 메인영역 상세' 같은 확장용으로만 유지합니다.
  // ===========================
  void _openDetail(String receptionId) {
    // ✅ 수정11차(핵심): 전체화면 상세 금지 → 무조건 중앙 팝업만
    _openCenterPopup(receptionId);
  }

  // ===========================
  // ✅ 수정12차(경량화1차): viewMode별 receptions limit
  // ===========================
  int _receptionsLimitForView() {
    if (_viewMode == '일') return 150;
    if (_viewMode == '주') return 200;
    // '월', '일정목록'
    return 500;
  }

  // ===========================
  // ✅ 수정12차(경량화1차): viewMode별 holidays range(상단 1회 구독)
  // - 월: 42셀 범위(앞/뒤 달 포함)
  // - 주: 주 범위
  // - 일: 하루 범위
  // - 일정목록: 월 범위
  // ===========================
  ({DateTime start, DateTime end}) _holidayRangeForView() {
    if (_viewMode == '주') {
      final ws = _weekStart(_focusDay);
      final we = _weekEnd(_focusDay);
      return (start: ws, end: we);
    }
    if (_viewMode == '일') {
      final ds = _dayStart(_focusDay);
      final de = _dayEnd(_focusDay);
      return (start: ds, end: de);
    }
    if (_viewMode == '일정목록') {
      return (start: _monthStart, end: _monthEnd);
    }
    // 월: 42셀 전체 범위
    final cells = _buildMonthCells(_month);
    final s0 = DateTime(cells.first.year, cells.first.month, cells.first.day);
    final e0 =
        DateTime(cells.last.year, cells.last.month, cells.last.day, 23, 59, 59);
    return (start: s0, end: e0);
  }

  // ===========================
  // 좌측 필터 UI
  // ===========================
  Widget _segButton(String text, String selected, ValueChanged<String> onTap) {
    final active = text == selected;
    return InkWell(
      onTap: () => setState(() => onTap(text)),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? _chip : Colors.white,
          border: Border.all(color: active ? _accent : _line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? _accent : _muted,
            fontWeight: FontWeight.w900,
            fontSize: 12.2,
          ),
        ),
      ),
    );
  }

  Widget _segRow(
      List<String> items, String selected, ValueChanged<String> onTap,
      {double gap = 8}) {
    return LayoutBuilder(
      builder: (context, c) {
        final maxW = c.maxWidth;
        final itemW = (maxW - (gap * (items.length - 1))) / items.length;

        return Row(
          children: List.generate(items.length, (i) {
            final t = items[i];
            return Padding(
              padding: EdgeInsets.only(right: i == items.length - 1 ? 0 : gap),
              child:
                  SizedBox(width: itemW, child: _segButton(t, selected, onTap)),
            );
          }),
        );
      },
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
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Text(title,
                style:
                    const TextStyle(color: _text, fontWeight: FontWeight.w900)),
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
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(color: _muted)),
    );
  }

  Widget _leftPanel() {
    return Container(
      width: 280,
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(right: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.all(14),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('통합일정',
                style: TextStyle(
                    color: _text, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            _segRow(const ['전체', '미팅', '시공', '디자이너', '지원'], _roleTab,
                (v) => _roleTab = v),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('공간',
                      style: TextStyle(
                          color: _muted, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _segRow(const ['전체', '주거', '상업'], _spaceTab,
                      (v) => _spaceTab = v),
                  const SizedBox(height: 10),
                  const Text('지점',
                      style: TextStyle(
                          color: _muted, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _segRow(const ['전체', '수성', '월성'], _branchTab,
                      (v) => _branchTab = v),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _foldHeader('프로젝트', _foldProject,
                () => setState(() => _foldProject = !_foldProject)),
            if (!_foldProject) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('프로젝트 항목(2차)'),
            ],
            const SizedBox(height: 10),
            _foldHeader('매니저', _foldManager,
                () => setState(() => _foldManager = !_foldManager)),
            if (!_foldManager) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('매니저 항목(2차)'),
            ],
            const SizedBox(height: 10),
            _foldHeader('공용', _foldCommon,
                () => setState(() => _foldCommon = !_foldCommon)),
            if (!_foldCommon) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('공용 항목(2차)'),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('오늘상담',
                      style:
                          TextStyle(color: _text, fontWeight: FontWeight.w900)),
                  SizedBox(height: 8),
                  Text('• (수정2차) 오늘 목록은 2차에서 연결합니다.',
                      style: TextStyle(color: _muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================
  // 상단 헤더 + 토글
  // ===========================
  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(8),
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
          color: Colors.white,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(text,
              style: const TextStyle(
                  color: _muted, fontWeight: FontWeight.w800, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _modeToggle(String text) {
    final active = _viewMode == text;
    return InkWell(
      onTap: () {
        setState(() {
          _viewMode = text;

          if (text == '일') {
            final now = DateTime.now();
            _focusDay = DateTime(now.year, now.month, now.day);
          }

          if (text == '주') {
            final now = DateTime.now();
            _focusDay = DateTime(now.year, now.month, now.day);
          }
        });
      },
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        margin: const EdgeInsets.only(left: 6),
        decoration: BoxDecoration(
          color: active ? _chip : Colors.white,
          border: Border.all(color: active ? _accent : _line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: active ? _accent : _muted,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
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
          Text(title,
              style: const TextStyle(
                  color: _text, fontSize: 20, fontWeight: FontWeight.w900)),
          const Spacer(),
          Row(
            children: [
              _modeToggle('월'),
              _modeToggle('주'),
              _modeToggle('일'),
              _modeToggle('일정목록'),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================
  // 범례(생략 없이 유지)
  // ===========================
  Widget _legendDot(Color c) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black12)),
    );
  }

  Widget _legendItem(Color dot, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _legendDot(dot),
        const SizedBox(width: 6),
        Text(text,
            style: const TextStyle(
                color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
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
            const Text('※ 시공항목 체크여부 확인:',
                style: TextStyle(
                    color: _muted, fontWeight: FontWeight.w800, fontSize: 12)),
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
        // 1) 문서에 명시적 타입이 있는 경우 우선
        final roleGuess = s(d['scheduleType'] ?? d['roleType'] ?? d['category']).trim();

        // 2) 문서에 타입이 없으면 "상담/시공"을 데이터로 추정
        bool isMeeting = false;

        // 상담(미팅)으로 볼 수 있는 필드가 하나라도 있으면 true
        if (_parseAnyDate(d['reservationDateTime']) != null) isMeeting = true;
        if (_parseAnyDate(d['consultReservedAt']) != null) isMeeting = true;
        if (_parseAnyDate(d['reservedAt']) != null) isMeeting = true;
        if (_parseAnyDate(d['consultationAt']) != null) isMeeting = true;

        // n차/리스트형 상담도 포함
        for (final k in const [
          'reservationDateTime1','reservationDateTime2','reservationDateTime3','reservationDateTime4',
          'consultReservedAt1','consultReservedAt2','consultReservedAt3','consultReservedAt4',
        ]) {
          if (_parseAnyDate(d[k]) != null) { isMeeting = true; break; }
        }
        final vList = d['consultRounds'] ?? d['rounds'] ?? d['consultSteps'] ?? d['steps'] ?? d['consultations'];
        if (vList is List && vList.isNotEmpty) isMeeting = true;

        // 3) 탭별 판정
        if (_roleTab == '미팅') {
          // roleGuess가 있으면 그것으로, 없으면 isMeeting 기준
          if (roleGuess.isNotEmpty) {
            if (!roleGuess.contains('미팅') && !roleGuess.contains('상담')) continue;
          } else {
            if (!isMeeting) continue;
          }
        } else if (_roleTab == '시공') {
          // 시공 탭은 "미팅이 아닌 것" + roleGuess가 시공/공정 등으로 표기된 경우만 통과
          if (roleGuess.isNotEmpty) {
            if (!roleGuess.contains('시공') && !roleGuess.contains('공정')) continue;
          } else {
            if (isMeeting) continue;
          }
        } else {
          // 디자이너/지원 등은 roleGuess가 있어야만 필터 가능(없으면 통과)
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
      final key = DateFormat('yyyy-MM-dd')
          .format(DateTime(it.when.year, it.when.month, it.when.day));
      map.putIfAbsent(key, () => []);
      map[key]!.add(it);
    }
    for (final k in map.keys) {
      map[k]!.sort((a, b) => a.when.compareTo(b.when));
    }
    return map;
  }

  // ===========================
  // 월 그리드(필요 최소만)
  // ===========================
  Widget _weekdayHeaderMonth() {
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    return SizedBox(
      height: 36,
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white, border: Border.all(color: _line)),
        child: Row(
          children: List.generate(7, (i) {
            final isSun = i == 0;
            final isSat = i == 6;
            final color = isSun
                ? const Color(0xFFEF4444)
                : (isSat ? const Color(0xFF2563EB) : _muted);

            return Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                      right: BorderSide(
                          color: i == 6 ? Colors.transparent : _line)),
                ),
                child: Text(days[i],
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w900)),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ✅ 수정11차: 일정 라인 클릭 → 중앙 팝업
  // ✅ 수정13차: 일정 라인 1줄 고정(두줄 정렬 금지)
  Widget _scheduleLine(_ScheduleItem it) {
    return InkWell(
      onTap: () => _openCenterPopup(it.sourceDocId),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(color: it.dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                it.title,
                maxLines: 1, // ✅ 1줄 고정
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: _text, fontSize: 11.8, height: 1.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendarGrid(AsyncSnapshot<QuerySnapshot> snap) {
    final cells = _buildMonthCells(_month);

    final start =
        DateTime(cells.first.year, cells.first.month, cells.first.day);
    final end =
        DateTime(cells.last.year, cells.last.month, cells.last.day, 23, 59, 59);

    final items = _buildItemsFromSnapshotRange(snap, start: start, end: end);
    final byDay = _groupByDay(items);

    return LayoutBuilder(
      builder: (context, constraints) {
        const headerH = 36.0;
        final gridH =
            (constraints.maxHeight - headerH).clamp(0.0, double.infinity);

        return Column(
          children: [
            _weekdayHeaderMonth(),
            SizedBox(
              height: gridH,
              child: Column(
                children: List.generate(6, (week) {
                  final rowDays = cells.sublist(week * 7, week * 7 + 7);

                  return Expanded(
                    child: Row(
                      children: rowDays.map((day) {
                        final key = DateFormat('yyyy-MM-dd').format(day);
                        final list = byDay[key] ?? const <_ScheduleItem>[];
                        final inMonth = _inMonth(day);
                        final isFocus = _isSameDay(day, _focusDay);

                        final isSun = day.weekday == DateTime.sunday;
                        final isSat = day.weekday == DateTime.saturday;
                        final isHol = _isHoliday(day);
                        final holName = _holidayName(day);

                        Color dayColor = inMonth ? _text : _muted;
                        if (isSun || isHol) dayColor = const Color(0xFFEF4444);
                        if (isSat) dayColor = const Color(0xFF2563EB);

                        return Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _focusDay =
                                DateTime(day.year, day.month, day.day)),
                            child: Container(
                              decoration: BoxDecoration(
                                color: inMonth ? _cellBg : _cellOtherMonthBg,
                                border: const Border(
                                  right: BorderSide(color: _line),
                                  bottom: BorderSide(color: _line),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        // ✅ 수정13차: 왼쪽 영역을 Expanded로 묶어서 오른쪽 칩 공간을 확보
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Text(
                                                '${day.day}',
                                                style: TextStyle(
                                                    color: dayColor,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 12),
                                              ),
                                              const SizedBox(width: 6),
                                              if (isFocus)
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration:
                                                      const BoxDecoration(
                                                          color: _accent,
                                                          shape:
                                                              BoxShape.circle),
                                                ),
                                            ],
                                          ),
                                        ),

                                        // ✅ 수정13차: 휴일칩은 Flexible로 0폭 수축시키지 말고, maxWidth만 제한
                                        if (isHol)
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                                maxWidth: 86), // 필요 시 70~110 조절
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFF1F2),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                    color: const Color(
                                                        0xFFFECACA)),
                                              ),
                                              child: Text(
                                                holName ?? '휴일',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                softWrap: false,
                                                style: const TextStyle(
                                                  color: Color(0xFFEF4444),
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Expanded(
                                      child: ClipRect(
                                        child: SingleChildScrollView(
                                          child: Column(
                                              children: list
                                                  .map(_scheduleLine)
                                                  .toList()),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }

  // ===========================
  // 주 / 일 / 일정목록
  // ===========================
  Widget _weekHeaderRow() {
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    return SizedBox(
      height: 36,
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white, border: Border.all(color: _line)),
        child: Row(
          children: List.generate(7, (i) {
            final isSun = i == 0;
            final isSat = i == 6;
            final color = isSun
                ? const Color(0xFFEF4444)
                : (isSat ? const Color(0xFF2563EB) : _muted);

            return Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    border: Border(
                        right: BorderSide(
                            color: i == 6 ? Colors.transparent : _line))),
                child: Text(days[i],
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w900)),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _weekBoard(AsyncSnapshot<QuerySnapshot> snap) {
    final ws = _weekStart(_focusDay);
    final we = _weekEnd(_focusDay);

    final items = _buildItemsFromSnapshotRange(snap, start: ws, end: we);
    final byDay = _groupByDay(items);

    final days =
        List.generate(7, (i) => DateTime(ws.year, ws.month, ws.day + i));

    return LayoutBuilder(
      builder: (context, constraints) {
        const headerH = 36.0;
        final bodyH =
            (constraints.maxHeight - headerH).clamp(0.0, double.infinity);

        return Column(
          children: [
            _weekHeaderRow(),
            SizedBox(
              height: bodyH,
              child: Row(
                children: days.map((day) {
                  final key = DateFormat('yyyy-MM-dd').format(day);
                  final list = byDay[key] ?? const <_ScheduleItem>[];
                  final isToday = _isSameDay(day, DateTime.now());
                  final isFocus = _isSameDay(day, _focusDay);

                  final isHol = _isHoliday(day);
                  final holName = _holidayName(day);

                  Color headColor = isToday ? _accent : _text;
                  if (day.weekday == DateTime.sunday || isHol)
                    headColor = const Color(0xFFEF4444);
                  if (day.weekday == DateTime.saturday)
                    headColor = const Color(0xFF2563EB);

                  return Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                            right: BorderSide(color: _line),
                            bottom: BorderSide(color: _line)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${day.month}.${day.day}',
                                  style: TextStyle(
                                      color: headColor,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12),
                                ),
                                const SizedBox(width: 6),
                                if (isFocus)
                                  Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                          color: _accent,
                                          shape: BoxShape.circle)),
                                const Spacer(),
                                if (isHol)
                                  Text(
                                    holName ?? '휴일',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Color(0xFFEF4444),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900),
                                  ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => setState(() => _focusDay =
                                      DateTime(day.year, day.month, day.day)),
                                  child: const Icon(Icons.my_location,
                                      size: 16, color: _muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: ClipRect(
                                child: SingleChildScrollView(
                                  child: Column(
                                      children:
                                          list.map(_scheduleLine).toList()),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDayHeader(DateTime d) {
    final dow = ['일', '월', '화', '수', '목', '금', '토'][d.weekday % 7];
    return '${DateFormat('yyyy.MM.dd').format(d)} ($dow)';
  }

  Widget _dayList(AsyncSnapshot<QuerySnapshot> snap) {
    final ds = _dayStart(_focusDay);
    final de = _dayEnd(_focusDay);

    final items = _buildItemsFromSnapshotRange(snap, start: ds, end: de);

    final isHol = _isHoliday(_focusDay);
    final holName = _holidayName(_focusDay);

    if (items.isEmpty) {
      return Center(
        child: Text(
          '${_formatDayHeader(_focusDay)}${isHol ? ' · ${holName ?? '휴일'}' : ''} 일정이 없습니다.',
          style: const TextStyle(color: _muted, fontWeight: FontWeight.w800),
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: _line))),
          child: Row(
            children: [
              Text(
                '${_formatDayHeader(_focusDay)}${isHol ? ' · ${holName ?? '휴일'}' : ''}',
                style:
                    const TextStyle(color: _text, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: _line),
            itemBuilder: (context, i) {
              final it = items[i];
              return InkWell(
                onTap: () => _openCenterPopup(it.sourceDocId),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                              color: it.dot, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          it.title,
                          maxLines: 1, // 1줄 고정
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _text, fontSize: 13.2, height: 1.25),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _listHeader(DateTime day) {
    final isHol = _isHoliday(day);
    final holName = _holidayName(day);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: _line))),
      child: Row(
        children: [
          Text(
            '${_formatDayHeader(day)}${isHol ? ' · ${holName ?? '휴일'}' : ''}',
            style: const TextStyle(color: _text, fontWeight: FontWeight.w900),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _listItemTile(_ScheduleItem it) {
    return InkWell(
      onTap: () => _openCenterPopup(it.sourceDocId),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 4),
                decoration:
                    BoxDecoration(color: it.dot, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                it.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: _text, fontSize: 13.2, height: 1.25),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scheduleListView(AsyncSnapshot<QuerySnapshot> snap) {
    final items =
        _buildItemsFromSnapshotRange(snap, start: _monthStart, end: _monthEnd);
    if (items.isEmpty) {
      return const Center(
        child: Text('표시할 일정이 없습니다.',
            style: TextStyle(color: _muted, fontWeight: FontWeight.w800)),
      );
    }

    final byDay = _groupByDay(items);
    final keys = byDay.keys.toList()..sort();

    final sections = <_ListSection>[];
    for (final k in keys) {
      final day = DateFormat('yyyy-MM-dd').parseStrict(k);
      sections.add(_ListSection.header(day));
      for (final it in byDay[k]!) {
        sections.add(_ListSection.item(it));
      }
    }

    return ListView.builder(
      itemCount: sections.length,
      itemBuilder: (context, index) {
        final sec = sections[index];
        if (sec.isHeader) return _listHeader(sec.day!);
        return Column(
          children: [
            _listItemTile(sec.item!),
            const Divider(height: 1, color: _line),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ 수정12차(경량화1차): holidays range를 viewMode별로 계산하고, 상단 1회 StreamBuilder로 통합
    final hr = _holidayRangeForView();
    final limit = _receptionsLimitForView();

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
                        color: Colors.white,
                        border: Border.all(color: _line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: StreamBuilder<QuerySnapshot>(
                        // ✅ 수정12차: holidays 스트림 1회 구독
                        stream: _holidayStreamForRange(hr.start, hr.end),
                        builder: (context, holidaySnap) {
                          _applyHolidaySnapshot(holidaySnap);

                          // ✅ 수정14차: users 스트림 1회 구독(상담담당자 색상 맵 생성)
                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection('users').snapshots(),
                            builder: (context, userSnap) {
                              // users 스냅샷 → 색상 맵 반영
                              _consultColorMap.clear();
                              if (userSnap.hasData) {
                                for (final doc in userSnap.data!.docs) {
                                  final d = (doc.data() as Map<String, dynamic>);

                                  final name = s(d['displayName'] ?? d['name']).trim();
                                  final hex = s(d['managerColor'] ?? d['color']).trim();

                                  if (name.isEmpty || hex.isEmpty) continue;
                                  _consultColorMap[name] = _parseHex(hex);
                                }
                              }

                              // ✅ 수정12차: receptions 스트림
                              return StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('receptions')
                                    .limit(limit)
                                    .snapshots(),
                                builder: (context, snap) {
                                  if (snap.hasError) {
                                    return Center(
                                      child: Text(
                                        '오류 발생: ${snap.error}',
                                        style: const TextStyle(color: _muted),
                                      ),
                                    );
                                  }
                                  if (!snap.hasData) {
                                    return const Center(child: CircularProgressIndicator());
                                  }

                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: () {
                                      if (_viewMode == '월') {
                                        return Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _calendarGrid(snap),
                                        );
                                      }
                                      if (_viewMode == '주') {
                                        return Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _weekBoard(snap),
                                        );
                                      }
                                      if (_viewMode == '일') {
                                        return _dayList(snap);
                                      }
                                      return _scheduleListView(snap);
                                    }(),
                                  );
                                },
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

  factory _ListSection.header(DateTime day) =>
      _ListSection._(isHeader: true, day: day);
  factory _ListSection.item(_ScheduleItem item) =>
      _ListSection._(isHeader: false, item: item);
}

// ===================================================================
// ✅ 수정10차: A안(Navigator.push)용 로더
// - ReceptionDetailScreenWeb가 (data, onBack) 필수인 구조라서
//   여기서 receptions 문서 1건을 로드한 후 상세 위젯에 전달한다.
// ===================================================================
class _ReceptionDetailLoaderWeb extends StatelessWidget {
  final String receptionId;
  const _ReceptionDetailLoaderWeb({required this.receptionId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('receptions')
          .doc(receptionId)
          .get(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Center(child: Text('오류 발생: ${snap.error}')),
          );
        }
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final doc = snap.data!;
        if (!doc.exists) {
          return Scaffold(
            body: Center(child: Text('문서를 찾을 수 없습니다. id=$receptionId')),
          );
        }

        final data = (doc.data() as Map<String, dynamic>);
        data['id'] = receptionId;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          body: SafeArea(
            child: ReceptionDetailScreenWeb(
              data: data,
              onBack: () => Navigator.of(context).pop(),
              onEdit: (_) {},
              onTimeline: (_) {},
            ),
          ),
        );
      },
    );
  }
}
