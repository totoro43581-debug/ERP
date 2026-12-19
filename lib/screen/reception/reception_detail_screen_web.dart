import 'package:flutter/material.dart';

// ✅ 수정1차: 타임라인/날짜 공통 위젯으로 이동
import 'package:hoho/widget/timeline/timeline_dialog.dart';
import 'package:hoho/widget/timeline/timeline_utils.dart';

/// =====================================================================
/// 상담 상세 페이지 (웹)
///  - 메인 컨텐츠 카드 안에서만 렌더링 (내부 카드 없음 - 수정1차)
///  - 타임라인은 공통 Dialog에서만 표시 (수정2차/수정1차 누적)
///  - 섹션 순서: 기본정보 → 주소정보 → 상담정보 → 시공및일정 → 상담메모 → 담당자정보 (수정3차)
/// =====================================================================
class ReceptionDetailScreenWeb extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onBack;
  final VoidCallback? onCreateEstimate;
  final void Function(String id)? onEdit;
  final void Function(Map<String, dynamic> data)? onTimeline; // 현재는 호출 안 함(유지)

  const ReceptionDetailScreenWeb({
    super.key,
    required this.data,
    required this.onBack,
    this.onEdit,
    this.onCreateEstimate,
    this.onTimeline,
  });

  String _s(dynamic v) => (v ?? '').toString();

  // ---------------- UI 공통 위젯 ----------------
  Widget _sectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF000000),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {int maxLines = 4}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDCEEFF))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              softWrap: true,
              maxLines: maxLines,
              style: const TextStyle(fontSize: 13, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendar(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDCEEFF))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          const Icon(Icons.calendar_month, size: 18, color: Colors.black),
          const SizedBox(width: 6),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  // ---------------- 레이아웃(상세 내용) ----------------
  @override
  Widget build(BuildContext context) {
    final id = _s(data['id']);

    return LayoutBuilder(
      builder: (context, cons) {
        final wide = cons.maxWidth > 950;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // 상세 내용: 내부 카드 없음
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  child: wide ? _twoColumn() : _oneColumn(),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 하단 버튼 (타임라인 / 목록 / 수정)
            SizedBox(width: double.infinity, child: Wrap(
              alignment: WrapAlignment.end, spacing: 8, runSpacing: 6,
              children: [
                if (onCreateEstimate != null)
                  FilledButton(
                    onPressed: onCreateEstimate,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDCEEFF),
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('텍스트 견적 생성'),
                  ),
                OutlinedButton(
                  // ✅ 수정1차: 공통 TimelineDialog로 이동
                  onPressed: () => TimelineDialog.showReceptionTimeline(
                    context: context,
                    data: data,
                  ),
                  child: const Text('타임라인 보기'),
                ),
                OutlinedButton(
                  onPressed: onBack,
                  child: const Text('목록으로'),
                ),
                FilledButton(
                  onPressed: onEdit != null ? () => onEdit!(id) : null,
                  child: const Text('수정하기'),
                ),
              ],
            )),
          ],
        );
      },
    );
  }

  // ------------ 컬럼 분리 ------------
  Widget _twoColumn() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _leftColumn()),
        const SizedBox(width: 60),
        Expanded(child: _rightColumn()),
      ],
    );
  }

  Widget _oneColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _leftColumn(),
        const SizedBox(height: 24),
        _rightColumn(),
      ],
    );
  }

  // LEFT 컬럼: 기본 정보 + 주소 정보 + 시공/일정
  Widget _leftColumn() {
    return Column(
      children: [
        _sectionHeader('기본 정보'),
        _row('접수유형', _s(data['receptionSource'] ?? data['receptionType'])),
        _row('유형', _s(data['type'])),
        _row('지점', _s(data['branch'])),
        _row('공실여부', _s(data['emptyStatus'])),
        _row('평수', _s(data['area'])),
        _row('고객명', _s(data['customerName'])),
        _row('연락처', _s(data['phone1'])),
        _row('부연락처', _s(data['phone2'])),

        _sectionHeader('주소 정보'),
        _row('프로젝트명', _s(data['project'])),
        _row(
          '주소',
          '${_s(data['address1'])}\n${_s(data['address2'])}',
          maxLines: 6,
        ),

        _sectionHeader('시공 및 일정'),
        _calendar(
          '시공예정일',
          '${TimelineUtils.fmt(data['constructStart'], onlyDate: true)} ~ ${TimelineUtils.fmt(data['constructEnd'], onlyDate: true)}',
        ),
        _calendar('입주예정일', TimelineUtils.fmt(data['moveInDate'], onlyDate: true)),
      ],
    );
  }

  // RIGHT 컬럼: 상담 정보 → 상담 메모 → 담당자 정보
  Widget _rightColumn() {
    return Column(
      children: [
        _sectionHeader('상담 정보'),
        _row('상담방법', _s(data['consultMethod'])),
        _calendar('상담예약일', TimelineUtils.fmt(data['reservationDateTime'])),
        _calendar('접수일자', TimelineUtils.fmt(data['createdAt'] ?? data['createdAtTs'])),

        _sectionHeader('연락 및 요청사항'),
        _row('연락 상태',_s(data['contactState'])),
        if(data['callbackAt']!=null)_calendar('재연락',TimelineUtils.fmt(data['callbackAt'])),
        if(data['budgetWon']!=null)_row('예산',"${data['budgetWon']}원"),
        _row('시공 범위',_s(data['workScope'])),
        _row('확장 여부',_s(data['expansion'])),
        _sectionHeader('상담 메모'),
        _row('메모', _s(data['memo']), maxLines: 999),

        _sectionHeader('담당자 정보'),
        _row('상담/계약담당자', _s(data['managerName'])),
        _row('현장정담당자', _s(data['siteMainName'])),
        _row('현장부담당자', _s(data['siteSubName'])),
        _row('디자이너', _s(data['designerName'])),
      ],
    );
  }
}
