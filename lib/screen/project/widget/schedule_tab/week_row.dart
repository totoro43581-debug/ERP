part of '../project_schedule_tab.dart';

extension _WeekRow on _ProjectScheduleTabContentState {
  Widget _buildWeekRow(List<DateTime> week) {
    final weekStartStr = _dateStr(week.first);
    final weekEndStr = _dateStr(week.last);

    final assignmentsInWeek = _scheduleList.where((item) {
      final start = item['startDate'] ?? weekStartStr;
      final end = item['endDate'] ?? weekStartStr;
      return start.compareTo(weekEndStr) <= 0 && end.compareTo(weekStartStr) >= 0;
    }).toList();

    // Smart lane allocation so non-overlapping items share the exact same line!
    final sortedAssignments = List<Map<String, dynamic>>.from(assignmentsInWeek);
    sortedAssignments.sort((a, b) => (a['startDate'] ?? '').compareTo(b['startDate'] ?? ''));

    final List<String> laneEndDates = [];
    final Map<Map<String, dynamic>, int> itemLanes = {};

    for (final item in sortedAssignments) {
      final start = item['startDate'] ?? weekStartStr;
      final end = item['endDate'] ?? weekStartStr;

      int assignedLane = -1;
      for (int lane = 0; lane < laneEndDates.length; lane++) {
        if (laneEndDates[lane].compareTo(start) < 0) {
          assignedLane = lane;
          laneEndDates[lane] = end;
          break;
        }
      }
      if (assignedLane == -1) {
        assignedLane = laneEndDates.length;
        laneEndDates.add(end);
      }
      itemLanes[item] = assignedLane;
    }

    final maxLanes = laneEndDates.isEmpty ? 1 : laneEndDates.length;

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDDE5E3), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: week.map((day) {
              final isCurrentMonth = day.month == _currentMonth.month;
              return Expanded(
                child: InkWell(
                  onTap: _isEditingSchedule && !_scheduleBusy ? () => _showCategorySelectionDialog(day) : null,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCurrentMonth ? Colors.white : Colors.grey[50],
                      border: const Border(right: BorderSide(color: Color(0xFFDDE5E3), width: 1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCurrentMonth
                                ? (day.weekday == 7 ? Colors.red : (day.weekday == 6 ? Colors.blue : Colors.black87))
                                : Colors.black38,
                          ),
                        ),
                        if (_isEditingSchedule)
                          const Icon(Icons.add_circle_outline, size: 12, color: Color(0xFF285B51)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(
            height: assignmentsInWeek.isNotEmpty ? (30.0 * maxLanes) + 8.0 : 8.0,
            child: Stack(
              children: assignmentsInWeek.map((item) {
                final index = _scheduleList.indexOf(item);
                final startStr = item['startDate'] ?? weekStartStr;
                final endStr = item['endDate'] ?? weekStartStr;

                int c1 = 0;
                int c2 = 6;
                for (int i = 0; i < 7; i++) {
                  final dStr = _dateStr(week[i]);
                  if (dStr == startStr) c1 = i;
                  if (dStr == endStr) c2 = i;
                }
                if (startStr.compareTo(weekStartStr) < 0) c1 = 0;
                if (endStr.compareTo(weekEndStr) > 0) c2 = 6;
                if (c1 > c2) {
                  c1 = 0;
                  c2 = 6;
                }

                final barColor = _getColorForIndex(index);
                final s = DateTime.tryParse(startStr) ?? week.first;
                final e = DateTime.tryParse(endStr) ?? week.last;
                final isStartInThisWeek = startStr.compareTo(weekStartStr) >= 0 && startStr.compareTo(weekEndStr) <= 0;
                final isEndInThisWeek = endStr.compareTo(weekStartStr) >= 0 && endStr.compareTo(weekEndStr) <= 0;
                final lane = itemLanes[item] ?? 0;
                final vendorName = item['vendorName'] ?? '';
                final hasVendor = vendorName.isNotEmpty && vendorName != '(업체 미지정)' && vendorName != '(업체선택)';

                return Positioned(
                  top: (lane * 30.0) + 2.0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      children: [
                        if (c1 > 0) Expanded(flex: c1, child: const SizedBox()),
                        Expanded(
                          flex: c2 - c1 + 1,
                          child: InkWell(
                            onTap: _scheduleBusy || _isEditingSchedule ? null : () => _showVendorAssignmentDialog(item, index),
                            child: Container(
                              height: 26,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: barColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.horizontal(
                                  left: isStartInThisWeek ? const Radius.circular(6) : Radius.zero,
                                  right: isEndInThisWeek ? const Radius.circular(6) : Radius.zero,
                                ),
                                border: Border.all(color: barColor, width: 1.2),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      hasVendor ? '${item['category']} ($vendorName)' : (item['category'] ?? ''),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: barColor,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (_isEditingSchedule && isEndInThisWeek)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            if (_scheduleBusy) return;
                                            _updateView(() {
                                              if (e.isAfter(s)) {
                                                final prevEnd = e.subtract(const Duration(days: 1));
                                                item['endDate'] = '${prevEnd.year}-${prevEnd.month.toString().padLeft(2, '0')}-${prevEnd.day.toString().padLeft(2, '0')}';
                                              } else {
                                                _scheduleList.remove(item);
                                              }
                                              _saveAssignments();
                                            });
                                          },
                                          child: Icon(Icons.remove_circle_outline, size: 14, color: barColor),
                                        ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          onTap: () {
                                            if (_scheduleBusy) return;
                                            _updateView(() {
                                              final nextEnd = e.add(const Duration(days: 1));
                                              item['endDate'] = '${nextEnd.year}-${nextEnd.month.toString().padLeft(2, '0')}-${nextEnd.day.toString().padLeft(2, '0')}';
                                              _saveAssignments();
                                            });
                                          },
                                          child: Icon(Icons.add_circle_outline, size: 14, color: barColor),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (c2 < 6) Expanded(flex: 6 - c2, child: const SizedBox()),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
