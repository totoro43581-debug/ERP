import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:html' as html;
import 'package:flutter/rendering.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/service/trade_catalog.dart';

part 'schedule_tab/schedule_storage.dart';
part 'schedule_tab/calendar_export.dart';
part 'schedule_tab/assignment_dialogs.dart';
part 'schedule_tab/calendar_layout.dart';
part 'schedule_tab/week_row.dart';
part 'schedule_tab/notice_editor.dart';

class ProjectScheduleTabContent extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const ProjectScheduleTabContent({
    super.key,
    required this.projectData,
  });

  @override
  State<ProjectScheduleTabContent> createState() => _ProjectScheduleTabContentState();
}

class _ProjectScheduleTabContentState extends State<ProjectScheduleTabContent> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isEditingSchedule = false;
  bool _scheduleBusy = true;
  List<Map<String, dynamic>> _savedSchedule = [];
  final List<Map<String, dynamic>> _scheduleList = [];
  final GlobalKey _calendarKey = GlobalKey();

  // 3-tier local memory cache to guarantee zero schedule loss across navigation
  static final Map<String, List<Map<String, dynamic>>> _localScheduleCache = {};

  final List<Color> _palette = const [
    Color(0xFF2563EB), // 파란색
    Color(0xFF16A34A), // 초록색
    Color(0xFF9333EA), // 보라색
    Color(0xFFEA580C), // 주황색
    Color(0xFF0D9488), // 틸(청록)
    Color(0xFFDB2777), // 핑크색
    Color(0xFF4F46E5), // 인디고
  ];

  Color _getColorForIndex(int index) {
    return _palette[index % _palette.length];
  }

  @override
  void initState() {
    super.initState();
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];

    // 1. Check local static cache first (instant & reliable)
    if (docId != null && _localScheduleCache.containsKey(docId.toString())) {
      _scheduleList.addAll(_localScheduleCache[docId.toString()]!.map((e) => Map<String, dynamic>.from(e)));
    } else {
      // 2. Check widget.projectData
      final existing = widget.projectData['scheduleList'] ?? widget.projectData['scheduleAssignments'];
      if (existing is List) {
        _scheduleList.addAll(existing.map((e) => Map<String, dynamic>.from(e)));
      } else if (existing is Map) {
        existing.forEach((k, v) {
          if (v is List) {
            for (final item in v) {
              final m = Map<String, dynamic>.from(item);
              m['startDate'] ??= k;
              m['endDate'] ??= k;
              _scheduleList.add(m);
            }
          }
        });
      }
      if (docId != null && _scheduleList.isNotEmpty) {
        _localScheduleCache[docId.toString()] = List.from(_scheduleList.map((e) => Map<String, dynamic>.from(e)));
      }
    }

    // 3. Background sync from Supabase
    _loadSchedule();
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    });
  }

  List<DateTime> _buildMonthCells(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final weekday = first.weekday % 7; // Sun=0
    final start = first.subtract(Duration(days: weekday));
    return List.generate(42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  @override
  Widget build(BuildContext context) {
    final cells = _buildMonthCells(_currentMonth);
    final weeks = <List<DateTime>>[];
    for (int i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, i + 7));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFDDE5E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header Bar with Logo and Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF285B51),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: const Text('H', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  const Text('공사일정표', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(width: 24),
                  Row(
                    children: [
                      IconButton(icon: const Icon(Icons.chevron_left, size: 20), onPressed: _prevMonth),
                      Text(
                        '${_currentMonth.year}년 ${_currentMonth.month.toString().padLeft(2, '0')}월',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      IconButton(icon: const Icon(Icons.chevron_right, size: 20), onPressed: _nextMonth),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _isEditingSchedule = !_isEditingSchedule;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _isEditingSchedule ? const Color(0xFFDDE5E3) : Colors.white,
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Color(0xFFDDE5E3)),
                    ),
                    child: Text(_isEditingSchedule ? '일정수정 완료' : '일정수정'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: _exportCalendarAsImage, child: const Text('파일저장')),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF285B51), foregroundColor: Colors.white),
                    onPressed: _scheduleBusy ? null : _openNoticeEditor,
                    child: const Text('안내문 인쇄'),
                  ),
                ],
              ),
            ],
          ),
          if (_isEditingSchedule)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '💡 날짜를 클릭하여 공정을 등록하고, 일정 바의 [+] [-] 버튼을 눌러 기간을 정확하게 연장하거나 단축하세요.',
                style: TextStyle(fontSize: 12, color: const Color(0xFF285B51), fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 12),
          // Exportable & Viewable Calendar Component wrapped in RepaintBoundary with Solid White Background
          RepaintBoundary(
            key: _calendarKey,
            child: _buildExportableCalendarView(weeks),
          ),
        ],
      ),
    );
  }

}
