// lib/screen/reception/reception_timeline_screen_web.dart
// ============================================================================
// ReceptionTimelineScreenWeb
// - 접수/상담 흐름 타임라인 표시
//
// ✅ 수정1차(공통 분리):
// - 날짜 파싱/포맷: DateParseUtils로 분리
// - 타임라인 UI: TimelineListView로 분리
//
// ✅ 수정2차(레이아웃 안정화):
// - Expanded가 터질 수 있는 구조 방지: SizedBox(height: constraints.maxHeight)로 고정
// - 부모가 높이 못주는 상황에서도 안전하게 동작하도록 처리
// ============================================================================

import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';

import 'package:hoho/widget/common/date_parse_utils.dart';
import 'package:hoho/widget/timeline/timeline_list_view.dart';

class ReceptionTimelineScreenWeb extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onBack;
  final VoidCallback? onDetail;

  const ReceptionTimelineScreenWeb({
    super.key,
    required this.data,
    required this.onBack,
    this.onDetail,
  });

  String _s(dynamic v) => (v ?? '').toString();

  List<TimelineItem> _buildTimeline() {
    final List<TimelineItem> items = [];

    final createdAt = DateParseUtils.asDate(data['createdAt']);
    if (createdAt != null) {
      items.add(
        TimelineItem(
          date: createdAt,
          title: '접수 등록',
          description: '최초상담자 · ${data['firstCounselor']??'-'}',
        ),
      );
    }

    final resDate = DateParseUtils.asDate(data['reservationDateTime']);
    if (resDate != null) {
      final method = _s(data['consultMethod']).trim();
      items.add(
        TimelineItem(
          date: resDate,
          title: '상담 예약',
          description: '상담방법: ${method.isEmpty ? '미지정' : method}',
        ),
      );
    }

    final start = DateParseUtils.asDate(data['constructStart']);
    final end = DateParseUtils.asDate(data['constructEnd']);
    if (start != null || end != null) {
      items.add(
        TimelineItem(
          date: start ?? end!,
          title: '시공 예정',
          description:
          '${DateParseUtils.fmt(start, onlyDate: true)} ~ ${DateParseUtils.fmt(end, onlyDate: true)}',
        ),
      );
    }

    final moveIn = DateParseUtils.asDate(data['moveInDate']);
    if (moveIn != null) {
      items.add(
        TimelineItem(
          date: moveIn,
          title: '입주 예정',
          description: DateParseUtils.fmt(moveIn, onlyDate: true),
        ),
      );
    }

    final updatedAt = DateParseUtils.asDate(data['updatedAt']);
    if (updatedAt != null) {
      items.add(
        TimelineItem(
          date: updatedAt,
          title: '마지막 수정',
          description: '상담/시공 정보가 수정되었습니다.',
        ),
      );
    }

    final rounds = data['consultRounds'];
    if (rounds is List) {
      for (int i = 0; i < rounds.length; i++) {
        final r = rounds[i];
        if (r is Map) {
          final dt = DateParseUtils.asDate(r['dateTime']);
          final method = _s(r['method']).trim();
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

  @override
  Widget build(BuildContext context) {
    final project = _s(data['project']).trim();
    final title = project.isEmpty ? '상담 타임라인' : '상담 타임라인 - $project';

    final items = _buildTimeline();

    return LayoutBuilder(
      builder: (context, constraints) {
        // ✅ 수정2차: 부모가 높이를 주지 않아도 안전하게 동작하도록 처리
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 700.0;

        return SizedBox(
          height: h,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),

              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDCEEFF)),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 10,
                        color: Color(0x16000000),
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: FutureBuilder(future: ErpStore.instance.collection('receptions').doc(_s(data['id'])).collection('consultationLogs').get(),builder:(context,snap){
 final list=[...items];
 for(final doc in snap.data?.docs??<RecordSnapshot<ErpData>>[]){
 final d=doc.data();final date=DateParseUtils.asDate(d['createdAt']);
 if(date!=null&&d['event']=='receptionChange')list.add(TimelineItem(date:date,title:'접수 수정 · ${d['actor']}',description:_s(d['changes'])));
 }
 list.sort((a,b)=>b.date.compareTo(a.date));
 return Column(children:[if(snap.hasError)const Text('수정 이력을 불러오지 못했습니다.'),TimelineListView(items:list)]);
 }),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: onBack,
                    child: const Text('목록으로'),
                  ),
                  const SizedBox(width: 8),
                  if (onDetail != null)
                    FilledButton(
                      onPressed: onDetail,
                      child: const Text('상세보기'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
