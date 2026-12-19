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
//   2) Supabase holidays 컬렉션(date Timestamp, name String) 있으면 휴일 칩 표시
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

import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ✅ 수정9차: 상세 화면 import (프로젝트 경로에 맞게 유지/수정)
import 'package:hoho/screen/reception/reception_detail_screen_web.dart';

part 'widget/calendar/event_mapping.dart';
part 'widget/calendar/calendar_dates.dart';
part 'widget/calendar/event_popup.dart';
part 'widget/calendar/daily_consultations.dart';
part 'widget/calendar/side_panel.dart';
part 'widget/calendar/calendar_toolbar.dart';
part 'widget/calendar/event_groups.dart';
part 'widget/calendar/month_view.dart';
part 'widget/calendar/week_view.dart';
part 'widget/calendar/compact_calendar.dart';
part 'widget/calendar/day_and_list_views.dart';
part 'widget/calendar/schedule_models.dart';
part 'widget/calendar/reception_loader.dart';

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
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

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

  static const Color _bg = Color(0xFFFFFFFF);
  static const Color _panel = Colors.white;
  static const Color _line = Color(0xFFDCEEFF);
  static const Color _text = Color(0xFF000000);
  static const Color _muted = Color(0xFF000000);
  static const Color _accent = Color(0xFF000000);
  static const Color _chip = Color(0xFFDCEEFF);
  static const Color _cellBg = Colors.white;
  static const Color _cellOtherMonthBg = Color(0xFFFFFFFF);

  String s(dynamic v) => (v ?? '').toString();

  // ✅ 수정11차: 휴일 맵 (yyyy-MM-dd -> name)
  final Map<String, String> _holidayMap = {};

  // ✅ 수정14차: 상담담당자 색상맵(users 기반)
  final Map<String, Color> _consultColorMap = {};

  @override
  Widget build(BuildContext context) {
    // ✅ 수정12차(경량화1차): holidays range를 viewMode별로 계산
    final hr = _holidayRangeForView();
    final limit = _receptionsLimitForView();

    // ✅ 핵심 수정(에러 방지): receptions StreamBuilder를 Row 전체로 올려서
    // 좌측 패널도 동일 snap으로 "오늘상담"을 렌더링 가능하게 함
    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance.collection('receptions').limit(limit).snapshots(),
      builder: (context, receptionsSnap) {
        if (receptionsSnap.hasError) {
          return Center(
            child: Text('오류 발생: ${receptionsSnap.error}', style: const TextStyle(color: _muted)),
          );
        }
        if (!receptionsSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return Container(
          color: _bg,
          child: LayoutBuilder(builder:(_,box){
            final compact=box.maxWidth<960;
            return Row(children:[
              if(!compact)_leftPanelWithSnap(receptionsSnap),
              Expanded(
                child: Column(
                  children: [
                    ConstrainedBox(constraints:BoxConstraints(maxHeight:box.maxHeight*.42),
                      child:SingleChildScrollView(primary:false,child:Column(children:[
                        if(compact) ExpansionTile(title:const Text('일정 필터 · 범례'),dense:true,children:[
                          SizedBox(height:box.maxHeight*.26,child:_leftPanelWithSnap(receptionsSnap)),_legendRow()]),
                        _topHeader(),if(!compact)_legendRow(),
                      ]))),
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
                            stream: _holidayStreamForRange(hr.start, hr.end),
                            builder: (context, holidaySnap) {
                              _applyHolidaySnapshot(holidaySnap);

                              return StreamBuilder<QuerySnapshot>(
                                stream: ErpStore.instance.collection('users').snapshots(),
                                builder: (context, userSnap) {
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

                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: () {
                                      if (_viewMode == '월') {
                                        return Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _calendarGrid(receptionsSnap),
                                        );
                                      }
                                      if (_viewMode == '주') {
                                        return Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: _weekBoard(receptionsSnap),
                                        );
                                      }
                                      if (_viewMode == '일') {
                                        return _dayList(receptionsSnap);
                                      }
                                      return _scheduleListView(receptionsSnap);
                                    }(),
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
            ]);}),
        );
      },
    );
  }
}
