part of '../../schedule_screen_web.dart';

extension _EventPopup on _ScheduleScreenWebState {
  // ===========================
  // ✅ 수정11차: 중앙 팝업(모달) 오픈
  // ===========================
  Future<void> _openCenterPopup(String receptionId) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: SizedBox(
            width: 560,
            child: FutureBuilder<DocumentSnapshot>(
              future: ErpStore.instance.collection('receptions').doc(receptionId).get(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return _popupFrame(
                    title: '오류',
                    body: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('오류 발생: ${snap.error}',
                          style: const TextStyle(color: _ScheduleScreenWebState._muted)),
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
                          style: TextStyle(color: _ScheduleScreenWebState._muted)),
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
                final branch = s(data['branch'] ?? data['simpleRegion'] ?? '').trim();

                final customer = s(data['customerName'] ?? data['name'] ?? '').trim();
                final phone = s(data['phone1'] ?? data['phone'] ?? '').trim();

                DateTime? mainDt = _parseAnyDate(
                  data['reservationDateTime'] ??
                      data['consultReservedAt'] ??
                      data['reservedAt'] ??
                      data['scheduleAt'] ??
                      data['consultationAt'] ??
                      data['reservationDate'],
                );

                final prettyDt = (mainDt == null) ? '-' : DateFormat('yyyy-MM-dd HH:mm').format(mainDt);

                final consultContract = s(data['consultContractManager'] ??
                    data['consultManager'] ??
                    data['managerName'] ??
                    '')
                    .trim();
                final siteMain = s(data['siteManagerMain'] ?? data['siteMain'] ?? '').trim();
                final siteSub = s(data['siteManagerSub'] ?? data['siteSub'] ?? '').trim();

                Future<void> doDelete() async {
                  await ErpStore.instance.collection('receptions').doc(receptionId).update({
                    'isDeleted': true,
                    'deletedAt': ErpStore.serverTime,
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
                        _kvRow('상담/계약', consultContract.isEmpty ? '-' : consultContract),
                        _kvRow('현장 정/부',
                            '${siteMain.isEmpty ? '미지정' : siteMain} / ${siteSub.isEmpty ? '미지정' : siteSub}'),
                        const SizedBox(height: 10),
                        const Divider(height: 1, color: _ScheduleScreenWebState._line),
                        const SizedBox(height: 10),
                        const Text(
                          '※ 수정/삭제는 팝업에서 처리됩니다. (메인영역 수정 연결은 다음 단계)',
                          style: TextStyle(color: _ScheduleScreenWebState._muted, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  onClose: () => Navigator.of(ctx).pop(),

                  // ✅ 수정13차(핵심): "수정" 버튼 → HomeScreenWeb 메인영역 위임
                  onEdit: () {
                    Navigator.of(ctx).pop();
                    if (widget.onOpenEdit != null) {
                      widget.onOpenEdit!(receptionId);
                      return;
                    }
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('HomeScreenWeb에서 onOpenEdit 콜백 연결이 필요합니다.')),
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
                  style: const TextStyle(color: _ScheduleScreenWebState._text, fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
              InkWell(
                onTap: onClose,
                child: const SizedBox(
                  width: 34,
                  height: 34,
                  child: Icon(Icons.close, color: _ScheduleScreenWebState._muted),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: _ScheduleScreenWebState._line),
        Flexible(child: SingleChildScrollView(child: body)),
        const Divider(height: 1, color: _ScheduleScreenWebState._line),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          child: Row(
            children: [
              TextButton(
                onPressed: onClose,
                style: TextButton.styleFrom(
                  foregroundColor: _ScheduleScreenWebState._muted,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                child: const Text('닫기', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: onEdit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF000000),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('수정',
                    style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: (onDelete == null) ? null : () async => await onDelete(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF000000),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('삭제',
                    style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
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
            child: Text(k, style: const TextStyle(color: _ScheduleScreenWebState._text, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
