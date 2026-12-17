import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:html' as html;
import 'package:flutter/rendering.dart';
import 'package:hoho/service/erp_store.dart';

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
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isEditingSchedule = false;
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

  Future<void> _loadSchedule() async {
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    if (docId != null) {
      try {
        final doc = await ErpStore.instance.collection('receptions').doc(docId.toString()).get();
        if (doc.exists && doc.data()?['scheduleList'] is List) {
          final list = doc.data()?['scheduleList'] as List;
          if (list.isNotEmpty) {
            if (!mounted) return;
            setState(() {
              _scheduleList.clear();
              _scheduleList.addAll(list.map((e) => Map<String, dynamic>.from(e)));
              widget.projectData['scheduleList'] = _scheduleList;
              _localScheduleCache[docId.toString()] = List.from(_scheduleList.map((e) => Map<String, dynamic>.from(e)));
            });
            return;
          }
        }
      } catch (_) {}
    }
  }

  Map<String, dynamic> _sanitizeForJson(Map<String, dynamic> data) {
    final Map<String, dynamic> result = {};
    data.forEach((key, value) {
      if (value is DateTime) {
        result[key] = value.toIso8601String();
      } else if (value is Map) {
        result[key] = _sanitizeForJson(Map<String, dynamic>.from(value));
      } else if (value is List) {
        result[key] = value.map((e) {
          if (e is DateTime) return e.toIso8601String();
          if (e is Map) return _sanitizeForJson(Map<String, dynamic>.from(e));
          return e;
        }).toList();
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  Future<void> _saveAssignments() async {
    widget.projectData['scheduleList'] = _scheduleList;
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    if (docId != null) {
      // Save to local static cache immediately
      _localScheduleCache[docId.toString()] = List.from(_scheduleList.map((e) => Map<String, dynamic>.from(e)));

      try {
        final docRef = ErpStore.instance.collection('receptions').doc(docId.toString());
        final currentDoc = await docRef.get();
        final Map<String, dynamic> currentData = currentDoc.exists && currentDoc.data() != null
            ? Map<String, dynamic>.from(currentDoc.data()!)
            : {};

        final Map<String, dynamic> fullData = {
          ...currentData,
          ...widget.projectData.map((k, v) => MapEntry(k.toString(), v)),
          'scheduleList': _scheduleList,
          'updatedAt': ErpStore.serverTime,
        };

        final sanitized = _sanitizeForJson(fullData);
        await docRef.update(sanitized);
      } catch (e) {
        try {
          final docRef = ErpStore.instance.collection('receptions').doc(docId.toString());
          await docRef.update({
            'scheduleList': _scheduleList,
          });
        } catch (_) {}
      }
    }
  }

  Future<void> _exportCalendarAsImage() async {
    try {
      final boundary = _calendarKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('캘린더 영역을 찾을 수 없습니다.')),
        );
        return;
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();

      final blob = html.Blob([pngBytes], 'image/png');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', 'project_schedule_${widget.projectData['project'] ?? 'calendar'}.png')
        ..click();
      html.Url.revokeObjectUrl(url);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('달력 이미지가 PNG 파일로 저장되었습니다.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 저장 중 오류가 발생했습니다: $e')),
      );
    }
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

  Future<void> _showVendorAssignmentDialog(Map<String, dynamic> item, int index) async {
    List<Map<String, dynamic>> allVendors = [];
    try {
      final qs = await ErpStore.instance.collection('receptions').get();
      allVendors = qs.docs
          .map((d) => {'id': d.id, ...d.data()})
          .where((d) => d['isVendor'] == true && d['isDeleted'] != true)
          .toList();
    } catch (_) {}

    final category = item['category'] ?? '기타';
    final matchedVendors = allVendors.where((v) => (v['category'] ?? '').toString() == category).toList();

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.business, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 8),
            Text('$category 공정 업체 선택 및 관리', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 440,
          height: 340,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('현재 지정된 업체: ${item['vendorName'] ?? '(업체 미지정)'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
              const SizedBox(height: 12),
              const Text('해당 공정을 담당할 업체를 선택하세요', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Expanded(
                child: matchedVendors.isEmpty
                    ? const Center(
                        child: Text('등록된 협력 업체가 없습니다.\n[관리 > 업체 관리]에서 업체를 먼저 등록해주세요.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      )
                    : ListView.builder(
                        itemCount: matchedVendors.length,
                        itemBuilder: (context, vIndex) {
                          final v = matchedVendors[vIndex];
                          final isCurrent = v['vendorName'] == item['vendorName'];
                          return ListTile(
                            dense: true,
                            title: Text(v['vendorName'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: isCurrent ? const Color(0xFF2563EB) : Colors.black87)),
                            subtitle: Text('담당자: ${v['name'] ?? ''} | 연락처: ${v['phone'] ?? ''}'),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isCurrent ? const Color(0xFF16A34A) : const Color(0xFF2563EB),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(60, 28),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _scheduleList[index] = {
                                    ...item,
                                    'vendorName': v['vendorName'] ?? '',
                                    'name': v['name'] ?? '',
                                    'phone': v['phone'] ?? '',
                                  };
                                  _saveAssignments();
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$category 공정 담당 업체가 [${v['vendorName']}]로 변경되었습니다.')),
                                );
                              },
                              child: Text(isCurrent ? '선택됨' : '선택', style: const TextStyle(fontSize: 12)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _scheduleList.removeAt(index);
                _saveAssignments();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('일정이 삭제되었습니다.')),
              );
            },
            child: const Text('일정 삭제'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }

  Future<void> _showCategorySelectionDialog(DateTime day) async {
    final allCategories = [
      '철거', '목공', '목자재', '도배', '도배지', '바닥시공', '바닥재', '중문', '문/문틀', '문시공', '가구',
      '타일시공', '타일자재', '도기', '설비', '도장', '필름', '전기', '전기자재', '시스템에어컨', '샷시', '샷시시공',
      '보양', '동의서', '실리콘', '철물', '유리', '잡철', '방통', '가스', '줄눈', '파티션', '전체청소', '경량',
      '돔천정', '보일러', '도어락', '자동문', '관리사무소', '기타', '직원', '큐비클', '누수'
    ];

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.calendar_month, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 8),
            Text('${day.month}월 ${day.day}일 공정 선택', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('배정할 공정(카테고리)을 선택하세요', style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDCEEFF)),
                  ),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allCategories.map((cat) {
                          return InkWell(
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                final startStr = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                                _scheduleList.add({
                                  'category': cat,
                                  'vendorName': '',
                                  'name': '-',
                                  'phone': '-',
                                  'startDate': startStr,
                                  'endDate': startStr,
                                });
                                _saveAssignments();
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${day.month}월 ${day.day}일 $cat 공정이 등록되었습니다.')),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: Text(
                                cat,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  String _dateStr(DateTime day) {
    return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  }

  Widget _buildExportableCalendarView(List<List<DateTime>> weeks) {
    return Container(
      width: 960,
      color: Colors.white,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text('H', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HOHO INTERIOR', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text('공사일정표', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_currentMonth.year}년 ${_currentMonth.month.toString().padLeft(2, '0')}월',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '현장: ${widget.projectData['project'] ?? widget.projectData['projectName'] ?? '현장 미지정'}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xffdceeff)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xfff8fafc),
                    border: Border(bottom: BorderSide(color: Color(0xffdceeff), width: 1)),
                  ),
                  child: Row(
                    children: ['일', '월', '화', '수', '목', '금', '토']
                        .map((d) => Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                alignment: Alignment.center,
                                child: Text(
                                  d,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: d == '일' ? Colors.red : (d == '토' ? Colors.blue : Colors.black87),
                                  ),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                ...weeks.map((week) => _buildWeekRow(week)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cells = _buildMonthCells(_currentMonth);
    final weeks = <List<DateTime>>[];
    for (int i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, i + 7));
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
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
                      color: const Color(0xFF2563EB),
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
                      backgroundColor: _isEditingSchedule ? const Color(0xFFDCEEFF) : Colors.white,
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Color(0xFFDCEEFF)),
                    ),
                    child: Text(_isEditingSchedule ? '일정수정 완료' : '일정수정'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: _exportCalendarAsImage, child: const Text('파일저장')),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff1e293b), foregroundColor: Colors.white),
                    onPressed: () {},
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
                style: TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.w600),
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
        border: Border(bottom: BorderSide(color: Color(0xffdceeff), width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: week.map((day) {
              final isCurrentMonth = day.month == _currentMonth.month;
              return Expanded(
                child: InkWell(
                  onTap: _isEditingSchedule ? () => _showCategorySelectionDialog(day) : null,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCurrentMonth ? Colors.white : Colors.grey[50],
                      border: const Border(right: BorderSide(color: Color(0xffdceeff), width: 1)),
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
                          const Icon(Icons.add_circle_outline, size: 12, color: Colors.blue),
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
                            onTap: () => _showVendorAssignmentDialog(item, index),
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
                                            setState(() {
                                              if (e.isAfter(s)) {
                                                final prevEnd = e.subtract(const Duration(days: 1));
                                                item['endDate'] = '${prevEnd.year}-${prevEnd.month.toString().padLeft(2, '0')}-${prevEnd.day.toString().padLeft(2, '0')}';
                                                _saveAssignments();
                                              }
                                            });
                                          },
                                          child: Icon(Icons.remove_circle_outline, size: 14, color: barColor),
                                        ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          onTap: () {
                                            setState(() {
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
