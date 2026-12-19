part of '../reception_list_screen_web.dart';

extension _ReceptionPaging on _ReceptionListScreenWebState {
  ErpData _options() {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    DateTime? from, to;
    if (_datePresetIndex >= 1 && _datePresetIndex <= 3) {
      from = day.subtract(Duration(days: [0, 0, 6, 29][_datePresetIndex]));
      to = day;
    } else if (_datePresetIndex == 4) {
      from = DateTime(day.year, day.month);
      to = DateTime(day.year, day.month + 1, 0);
    } else if (_isDirectInput) {
      from = _fromDate;
      to = _toDate;
    }
    return {
      'mode': 'page',
      'q': _query.trim().toLowerCase(),
      'space': ['', '주거', '상업'][_spaceGroupIndex],
      'branch': ['', '시지경산', '월성', '수성못', '침산'][_areaGroupIndex],
      'from': from == null ? '0000-01-01' : ymd(from),
      'to': to == null ? '9999-12-31' : ymd(to),
      'queue': _queue,
      'today': ymd(day),
      'sort': receptionKeys[_sort],
      'asc': _ascending,
      'offset': _page * _limit,
      'limit': _limit
    };
  }

  Widget _summary(List<int> counts) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(spacing: 6, runSpacing: 4, children: [
        for (int i = 0; i < queues.length; i++)
          OutlinedButton(
              style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: i == _queue ? const Color(0xffdceeff) : Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Color(0xffbcdcff))),
              onPressed: () => _change(() => _queue = i),
              child: Text('${queues[i]} ${counts[i]}건'))
      ]));
}
