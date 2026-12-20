part of '../../estimate_list_screen_web.dart';

extension _ListFilters on _EstimateListScreenWebState {
  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    final init = initial ?? DateTime(now.year, now.month, now.day);
    return showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    final yy = (d.year % 100).toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yy-$mm-$dd';
  }

  Widget _filters() {
    return Wrap(
      spacing: 4,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => _updateView(() => _spaceGroupIndex = i),
        ),
        const SizedBox(height: 18, child: VerticalDivider(width: 5, thickness: 1, color: Color(0xffb9cdc6))),
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            _updateView(() {
              _datePresetIndex = i;
              if (_datePresetIndex != 5) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_datePresetIndex == 5) ...[
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (mounted && d != null) _updateView(() => _fromDate = d);
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (mounted && d != null) _updateView(() => _toDate = d);
            },
          ),
          WebCommonButton.pill(
            text: '조회',
            onPressed: () {},
            type: WebButtonType.neutral,
            minWidth: 56,
            radius: 5,
            height: 28,
          ),
        ],
      ],
    );
  }

}
