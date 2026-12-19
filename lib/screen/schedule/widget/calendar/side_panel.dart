part of '../../schedule_screen_web.dart';

extension _SidePanel on _ScheduleScreenWebState {
  // ===========================
  // 좌측 필터 UI
  // ===========================
  Widget _segButton(String text, String selected, ValueChanged<String> onTap) {
    final active = text == selected;
    return InkWell(
      onTap: () => _updateView(() => onTap(text)),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? _ScheduleScreenWebState._chip : Colors.white,
          border: Border.all(color: active ? _ScheduleScreenWebState._accent : _ScheduleScreenWebState._line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? _ScheduleScreenWebState._accent : _ScheduleScreenWebState._muted,
            fontWeight: FontWeight.w900,
            fontSize: 12.2,
          ),
        ),
      ),
    );
  }

  Widget _segRow(List<String> items, String selected, ValueChanged<String> onTap, {double gap = 8}) {
    return LayoutBuilder(
      builder: (context, c) {
        final maxW = c.maxWidth;
        final itemW = (maxW - (gap * (items.length - 1))) / items.length;

        return Row(
          children: List.generate(items.length, (i) {
            final t = items[i];
            return Padding(
              padding: EdgeInsets.only(right: i == items.length - 1 ? 0 : gap),
              child: SizedBox(width: itemW, child: _segButton(t, selected, onTap)),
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
          color: _ScheduleScreenWebState._panel,
          border: Border.all(color: _ScheduleScreenWebState._line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Text(title, style: const TextStyle(color: _ScheduleScreenWebState._text, fontWeight: FontWeight.w900)),
            const Spacer(),
            Icon(folded ? Icons.add : Icons.remove, color: _ScheduleScreenWebState._muted, size: 18),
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
        border: Border.all(color: _ScheduleScreenWebState._line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(color: _ScheduleScreenWebState._muted)),
    );
  }

  // ✅ 수정13-1차: 좌측 패널은 receptions snap을 받아야 "오늘상담"이 동작합니다.
  Widget _leftPanelWithSnap(AsyncSnapshot<QuerySnapshot> receptionsSnap) {
    return Container(
      width: 280,
      decoration: const BoxDecoration(
        color: _ScheduleScreenWebState._panel,
        border: Border(right: BorderSide(color: _ScheduleScreenWebState._line)),
      ),
      padding: const EdgeInsets.all(14),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('통합일정',
                style: TextStyle(color: _ScheduleScreenWebState._text, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            _segRow(const ['전체', '미팅', '시공', '디자이너', '지원'], _roleTab, (v) => _roleTab = v),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _ScheduleScreenWebState._line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('공간', style: TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _segRow(const ['전체', '주거', '상업'], _spaceTab, (v) => _spaceTab = v),
                  const SizedBox(height: 10),
                  const Text('지점', style: TextStyle(color: _ScheduleScreenWebState._muted, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  _segRow(const ['전체', '수성', '월성'], _branchTab, (v) => _branchTab = v),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _foldHeader('프로젝트', _foldProject, () => _updateView(() => _foldProject = !_foldProject)),
            if (!_foldProject) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('프로젝트 항목(2차)'),
            ],
            const SizedBox(height: 10),
            _foldHeader('매니저', _foldManager, () => _updateView(() => _foldManager = !_foldManager)),
            if (!_foldManager) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('매니저 항목(2차)'),
            ],
            const SizedBox(height: 10),
            _foldHeader('공용', _foldCommon, () => _updateView(() => _foldCommon = !_foldCommon)),
            if (!_foldCommon) ...[
              const SizedBox(height: 8),
              _miniListPlaceholder('공용 항목(2차)'),
            ],
            const SizedBox(height: 12),

            // ✅ 수정13-1차: 오늘상담(선택 날짜 기준)
            if (receptionsSnap.hasData)
              _todayConsultListBox(receptionsSnap)
            else
              _miniListPlaceholder('오늘상담 불러오는 중...'),
          ],
        ),
      ),
    );
  }
}
