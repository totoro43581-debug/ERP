// lib/screen/consultation/consultation_detail_pane_web.dart
// ===================================================================
// 상담 상세 (Web) - 공통 Pane (접수리스트/상담리스트 동일 사용)
// - 수정1차: 상담상세 UI를 단일화(중복 구현 제거 목적)
// - Scaffold/AppBar 없음 (HomeScreenWeb 메인컨텐츠 내부 렌더링 전용)
// - 데이터 소스: receptions/{docId} (배정건만 상담으로 취급)
//
// ✅ 수정2차(이번):
// 1) 공통 상세 UI 위젯 분리(WebDetailCard/TitleRow/InfoRow/Chip)
// 2) String ifEmpty 확장 공통화(service/string_ext.dart)
// ===================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/widget/detail/web_detail_widgets.dart';
import 'package:hoho/service/string_ext.dart';

class ConsultationDetailPaneWeb extends StatefulWidget {
  final String receptionDocId;
  final VoidCallback onBack; // 리스트로 돌아가기
  final VoidCallback? onEdit; // 수정 화면으로 이동(선택)

  const ConsultationDetailPaneWeb({
    super.key,
    required this.receptionDocId,
    required this.onBack,
    this.onEdit,
  });

  @override
  State<ConsultationDetailPaneWeb> createState() => _ConsultationDetailPaneWebState();
}

class _ConsultationDetailPaneWebState extends State<ConsultationDetailPaneWeb> {
  final DateFormat _dtf = DateFormat('yyyy-MM-dd (E) HH:mm', 'ko_KR');

  SupabaseClient get _client => Supabase.instance.client;

  String _s(dynamic v) => (v ?? '').toString().trim();

  DateTime? _toDate(dynamic v) {
    try {
      if (v == null) return null;
      if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
      if (v is String) return DateTime.tryParse(v);
      return null;
    } catch (_) {
      return null;
    }
  }

  DateTime? _readConsultReservationDate(Map<String, dynamic> data) {
    final dt = _toDate(data['reservationDateTime']) ??
        _toDate(data['reservationAt']) ??
        _toDate(data['consultReservationAt']);
    if (dt != null) return dt;

    final text = _s(data['reservation'])
        .ifEmpty(_s(data['reservationText']))
        .ifEmpty(_s(data['reservationDateTimeText']));
    if (text.isEmpty) return null;

    return null;
  }

  String _readConsultReservationText(Map<String, dynamic> data) {
    final dt = _readConsultReservationDate(data);
    if (dt != null) return _dtf.format(dt);

    final text = _s(data['reservation'])
        .ifEmpty(_s(data['reservationText']))
        .ifEmpty(_s(data['reservationDateTimeText']));
    return text;
  }

  String _readAssignedName(Map<String, dynamic> data) {
    final name = _s(data['assignedUserName'])
        .ifEmpty(_s(data['assignedManagerName']))
        .ifEmpty(_s(data['consultantName']))
        .ifEmpty(_s(data['assignedToName']));
    if (name.isNotEmpty) return name;

    final id = _s(data['assignedUserId'])
        .ifEmpty(_s(data['assignedManagerId']))
        .ifEmpty(_s(data['assignedTo']));
    return id.isNotEmpty ? '담당자ID: $id' : '';
  }

  String _readStatus(Map<String, dynamic> data) {
    return _s(data['consultStatus']).ifEmpty(_s(data['status'])).ifEmpty('대기');
  }

  String _readMethod(Map<String, dynamic> data) {
    return _s(data['consultMethod']).ifEmpty(_s(data['consultType'])).ifEmpty(_s(data['method']));
  }

  Stream<List<Map<String, dynamic>>> _logStream() {
    return _client
        .from('consultation_logs')
        .stream(primaryKey: ['id'])
        .eq('receptionId', widget.receptionDocId);
  }

  Future<void> _updateStatus(String nextStatus) async {
    final nowIso = DateTime.now().toIso8601String();
    await _client.from('receptions').update({
      'consultStatus': nextStatus,
      'updatedAt': nowIso,
    }).eq('id', widget.receptionDocId);

    await _client.from('consultation_logs').insert({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'receptionId': widget.receptionDocId,
      'type': 'STATUS',
      'message': '상태 변경: $nextStatus',
      'createdAt': nowIso,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(WebDetailStyle.pagePadding),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _client
            .from('receptions')
            .stream(primaryKey: ['id'])
            .eq('id', widget.receptionDocId),
        builder: (context, snap) {
          if (snap.hasError) {
            return WebDetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebDetailTitleRow(title: '상담 상세', right: _topButtons()),
                  const SizedBox(height: 12),
                  Text('불러오기 오류: ${snap.error}'),
                ],
              ),
            );
          }
          if (!snap.hasData) {
            return WebDetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebDetailTitleRow(title: '상담 상세', right: _topButtons()),
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
              ),
            );
          }

          final list = snap.data!;
          if (list.isEmpty) {
            return WebDetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WebDetailTitleRow(title: '상담 상세', right: _topButtons()),
                  const SizedBox(height: 12),
                  const Text('해당 문서를 찾을 수 없습니다.'),
                ],
              ),
            );
          }

          final data = list.first;

          final customerName = _s(data['customerName']);
          final phone = _s(data['phone1']).ifEmpty(_s(data['customerPhone']));
          final simpleArea = _s(data['simpleArea']).ifEmpty(_s(data['regionSimple']));
          final addr1 = _s(data['address1']).ifEmpty(_s(data['address']));
          final addr2 = _s(data['address2']).ifEmpty(_s(data['addressDetail']));
          final projectName = _s(data['projectName']);
          final pyeong = _s(data['pyeong']).ifEmpty(_s(data['areaPyeong']));
          final vacant = _s(data['vacant']).ifEmpty(_s(data['isVacant']));
          final receptionType = _s(data['receptionType']);
          final type = _s(data['type']);

          final consultStatus = _readStatus(data);
          final consultMethod = _readMethod(data);
          final consultReservation = _readConsultReservationText(data);
          final assignedName = _readAssignedName(data);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WebDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebDetailTitleRow(title: '상담 상세', right: _topButtons()),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        WebDetailChip(label: '상태', value: consultStatus),
                        WebDetailChip(label: '방법', value: consultMethod),
                        WebDetailChip(label: '담당', value: assignedName),
                        WebDetailChip(label: '예약', value: consultReservation),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              WebDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    WebDetailTitleRow(title: '기본 정보'),
                    SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 0),
              WebDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebDetailInfoRow(label: '고객명', value: customerName),
                    WebDetailInfoRow(label: '연락처', value: phone),
                    WebDetailInfoRow(label: '간편지역', value: simpleArea),
                    WebDetailInfoRow(label: '주소', value: addr1),
                    WebDetailInfoRow(label: '상세주소', value: addr2),
                    WebDetailInfoRow(label: '프로젝트명', value: projectName),
                    WebDetailInfoRow(label: '평수', value: pyeong),
                    WebDetailInfoRow(label: '공실여부', value: vacant),
                    WebDetailInfoRow(label: '접수유형', value: receptionType),
                    WebDetailInfoRow(label: '유형', value: type),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              WebDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WebDetailTitleRow(title: '상담 정보'),
                    const SizedBox(height: 8),
                    WebDetailInfoRow(label: '상담상태', value: consultStatus),
                    WebDetailInfoRow(label: '상담방법', value: consultMethod),
                    WebDetailInfoRow(label: '상담예약일시', value: consultReservation),
                    WebDetailInfoRow(label: '상담담당자', value: assignedName),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton(onPressed: () => _updateStatus('상담완료'), child: const Text('상담완료')),
                        const SizedBox(width: 8),
                        OutlinedButton(onPressed: () => _updateStatus('보류'), child: const Text('보류')),
                        const SizedBox(width: 8),
                        OutlinedButton(onPressed: () => _updateStatus('대기'), child: const Text('대기')),
                        const Spacer(),
                        if (widget.onEdit != null)
                          ElevatedButton(onPressed: widget.onEdit, child: const Text('수정')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              WebDetailCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WebDetailTitleRow(title: '상담 히스토리'),
                    const SizedBox(height: 12),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _logStream(),
                      builder: (context, logSnap) {
                        if (logSnap.hasError) return Text('로그 오류: ${logSnap.error}');
                        if (!logSnap.hasData) return const LinearProgressIndicator();

                        final logs = logSnap.data!;
                        logs.sort((a, b) {
                          final A = _toDate(a['createdAt']) ?? DateTime(0);
                          final B = _toDate(b['createdAt']) ?? DateTime(0);
                          return B.compareTo(A);
                        });

                        if (logs.isEmpty) return const Text('기록이 없습니다.');

                        return Column(
                          children: logs.map((m) {
                            final msg = _s(m['message']);
                            final createdAt = _toDate(m['createdAt']);
                            final timeText = createdAt == null ? '-' : _dtf.format(createdAt);

                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: WebDetailStyle.borderColor),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    timeText,
                                    style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    msg.trim().isEmpty ? '-' : msg,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(onPressed: widget.onBack, child: const Text('목록으로')),
        if (widget.onEdit != null) ...[
          const SizedBox(width: 8),
          ElevatedButton(onPressed: widget.onEdit, child: const Text('수정')),
        ],
      ],
    );
  }
}
