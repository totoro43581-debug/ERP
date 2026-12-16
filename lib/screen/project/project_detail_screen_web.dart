import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';

class ProjectDetailScreenWeb extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final VoidCallback onBack;
  final VoidCallback onEdit;

  const ProjectDetailScreenWeb({
    super.key,
    required this.projectData,
    required this.onBack,
    required this.onEdit,
  });

  @override
  State<ProjectDetailScreenWeb> createState() => _ProjectDetailScreenWebState();
}

class _ProjectDetailScreenWebState extends State<ProjectDetailScreenWeb> {
  int _selectedTab = 0; // 0: 일정, 1: 상담, 2: 고객 페이지, 3: 견적·계약, ...

  final List<String> _tabs = const [
    '일정',
    '상담',
    '고객 페이지',
    '견적·계약',
    '마감재',
    '발주',
    '현장',
    '드라이브',
    '지출',
    '편의기능',
    'A/S',
    '정산'
  ];

  String _s(dynamic v) => (v ?? '').toString();

  @override
  Widget build(BuildContext context) {
    final d = widget.projectData;
    final projectName = _s(d['project']).ifEmpty(_s(d['projectName'])).ifEmpty('프로젝트명 미지정');
    final customerName = _s(d['customerName']).ifEmpty('미정');
    final phone = _s(d['phone1']).ifEmpty(_s(d['phone'])).ifEmpty('010-0000-0000');
    final address = _s(d['address1']).isNotEmpty ? '${_s(d['address1'])} ${_s(d['address2'])}'.trim() : _s(d['address']);
    final area = _s(d['area']).ifEmpty('—');
    final managerName = _s(d['siteMainName']).ifEmpty(_s(d['managerName'])).ifEmpty('미지정');
    final startDate = _s(d['constructStart']).split('T').first.ifEmpty('2026.10.12');
    final endDate = _s(d['constructEnd']).split('T').first.ifEmpty('2026.10.31');
    final statusText = _s(d['status']) == 'contract' ? '계약' : (_s(d['status']) == 'construct' ? '시공중' : '예정');

    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 상단 탭 네비게이션 바
          ProjectTabBar(
            tabs: _tabs,
            selectedIndex: _selectedTab,
            onTabSelected: (i) => setState(() => _selectedTab = i),
            onBack: widget.onBack,
          ),

          // 메인 콘텐츠 영역 (스크롤 가능)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. 헤더 카드
                  ProjectHeaderCard(
                    statusText: statusText,
                    projectName: projectName,
                    onEdit: widget.onEdit,
                  ),
                  const SizedBox(height: 16),

                  // 2. 프로젝트 금액 카드
                  const ProjectAmountCard(amountText: '74,690,000원'),
                  const SizedBox(height: 16),

                  // 3. 기본정보 및 상세 정보 그리드 카드
                  ProjectInfoGridCard(
                    customerName: customerName,
                    address: address,
                    area: area,
                    managerName: managerName,
                    period: '$startDate ~ $endDate (총 3주)',
                    phone: phone,
                  ),
                  const SizedBox(height: 16),

                  // 4. 하단 액션 버튼들
                  const ProjectActionButtonsCard(),
                  const SizedBox(height: 24),

                  // 5. 탭 선택에 따른 하부 콘텐츠 영역
                  _buildTabContent(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return const ProjectScheduleTabContent();
      default:
        return Container(
          padding: const EdgeInsets.all(40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xffdceeff)),
          ),
          child: Text('${_tabs[_selectedTab]} 화면 준비 중입니다.',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.grey)),
        );
    }
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}

class ProjectTabBar extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onBack;

  const ProjectTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xffdceeff))),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '목록으로',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, tab) in tabs.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 28),
                      child: InkWell(
                        onTap: () => onTabSelected(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: selectedIndex == i ? Colors.black : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Text(
                            tab,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: selectedIndex == i ? FontWeight.bold : FontWeight.normal,
                              color: selectedIndex == i ? Colors.black : Colors.grey[600],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectHeaderCard extends StatelessWidget {
  final String statusText;
  final String projectName;
  final VoidCallback onEdit;

  const ProjectHeaderCard({
    super.key,
    required this.statusText,
    required this.projectName,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    projectName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                ],
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  side: const BorderSide(color: Colors.black26),
                ),
                onPressed: onEdit,
                child: const Text('수정'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProjectAmountCard extends StatelessWidget {
  final String amountText;

  const ProjectAmountCard({super.key, required this.amountText});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('프로젝트 금액', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(amountText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                  const SizedBox(width: 8),
                  const Text('부가세 포함', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ],
      ),
    );
  }
}

class ProjectInfoGridCard extends StatelessWidget {
  final String customerName;
  final String address;
  final String area;
  final String managerName;
  final String period;
  final String phone;

  const ProjectInfoGridCard({
    super.key,
    required this.customerName,
    required this.address,
    required this.area,
    required this.managerName,
    required this.period,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    Widget infoRow(String label, Widget content, {Widget? extra}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ),
            Expanded(child: content),
            if (extra != null) extra,
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                infoRow('고객명', Text(customerName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('주소', Text(address, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('면적', Text(area, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow(
                  '현장 담당자',
                  Row(
                    children: [
                      Text(managerName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(50, 26),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        child: const Text('변경'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                infoRow('기간', Text(period, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('연락처', Text(phone, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('출입번호', const Text('—', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectActionButtonsCard extends StatelessWidget {
  const ProjectActionButtonsCard({super.key});

  @override
  Widget build(BuildContext context) {
    Widget actionBtn(String text, IconData icon) {
      return Expanded(
        child: OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(icon, size: 16),
          label: Text(text),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: const BorderSide(color: Color(0xffdceeff)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );
    }

    return Row(
      children: [
        actionBtn('현장정보 복사', Icons.copy),
        const SizedBox(width: 12),
        actionBtn('일정 복사', Icons.calendar_today),
      ],
    );
  }
}

class ProjectScheduleTabContent extends StatefulWidget {
  const ProjectScheduleTabContent({super.key});

  @override
  State<ProjectScheduleTabContent> createState() => _ProjectScheduleTabContentState();
}

class _ProjectScheduleTabContentState extends State<ProjectScheduleTabContent> {
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _isEditingSchedule = false;
  final List<Map<String, dynamic>> _assignments = [];

  void _resizeDuration(Map<String, dynamic> item, int dayDelta) {
    setState(() {
      final start = DateTime.parse(item['startDate']);
      final currentEnd = DateTime.parse(item['endDate'] ?? item['startDate']);
      final newEnd = currentEnd.add(Duration(days: dayDelta));
      if (!newEnd.isBefore(start)) {
        item['endDate'] = '${newEnd.year}-${newEnd.month.toString().padLeft(2, '0')}-${newEnd.day.toString().padLeft(2, '0')}';
      }
    });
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

  String _dateStr(DateTime day) {
    return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  }

  List<DateTime> _buildMonthCells(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final weekday = first.weekday % 7; // Sun=0
    final start = first.subtract(Duration(days: weekday));
    return List.generate(42, (i) => DateTime(start.year, start.month, start.day + i));
  }

  Future<void> _showVendorDetailDialog(Map<String, dynamic> item) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.business, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 8),
            Text('${item['category']} 공정 업체 정보', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('업체명', item['vendorName'] ?? '-'),
              _detailRow('담당자', item['name'] ?? '-'),
              _detailRow('연락처', item['phone'] ?? '-'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기')),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
        ],
      ),
    );
  }

  Future<void> _showCompanySearchDialog(DateTime day) async {
    List<Map<String, dynamic>> allVendors = [];
    try {
      final qs = await ErpStore.instance.collection('receptions').get();
      allVendors = qs.docs
          .map((d) => {'id': d.id, ...d.data()})
          .where((d) => d['isVendor'] == true && d['isDeleted'] != true)
          .toList();
    } catch (_) {}

    final allCategories = [
      '철거', '목공', '목자재', '도배', '도배지', '바닥시공', '바닥재', '중문', '문/문틀', '문시공', '가구',
      '타일시공', '타일자재', '도기', '설비', '도장', '필름', '전기', '전기자재', '시스템에어컨', '샷시', '샷시시공',
      '보양', '동의서', '실리콘', '철물', '유리', '잡철', '방통', '가스', '줄눈', '파티션', '전체청소', '경량',
      '돔천정', '보일러', '도어락', '자동문', '관리사무소', '기타', '직원', '큐비클', '누수'
    ];

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.calendar_month, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 8),
            Text('${day.year}년 ${day.month}월 ${day.day}일 공정 배정', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 480,
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('배정할 공정(카테고리)을 선택하세요', style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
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
                          final matchedVendor = allVendors.firstWhere(
                            (v) => (v['category'] ?? '').toString() == cat,
                            orElse: () => {},
                          );
                          final hasVendor = matchedVendor.isNotEmpty;

                          return InkWell(
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                final dateStr = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                                _assignments.add({
                                  'category': cat,
                                  'vendorName': matchedVendor['vendorName'] ?? '(업체 미등록)',
                                  'name': matchedVendor['name'] ?? '',
                                  'phone': matchedVendor['phone'] ?? '',
                                  'startDate': dateStr,
                                  'endDate': dateStr,
                                });
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$cat 공정이 ${day.month}월 ${day.day}일에 배정되었습니다.')),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: hasVendor ? const Color(0xFFDCEEFF) : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: hasVendor ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1)),
                              ),
                              child: Text(
                                cat,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: hasVendor ? const Color(0xFF1E3A8A) : Colors.black87,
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: _prevMonth),
                  Text(
                    '${_currentMonth.year}년 ${_currentMonth.month.toString().padLeft(2, '0')}월',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: _nextMonth),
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
                  OutlinedButton(onPressed: () {}, child: const Text('PDF 인쇄')),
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
                ...weeks.map((week) => _buildMonthWeekRow(week)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthWeekRow(List<DateTime> week) {
    final weekStartStr = _dateStr(week.first);
    final weekEndStr = _dateStr(week.last);

    final assignmentsInWeek = _assignments.where((item) {
      final start = item['startDate'] ?? weekStartStr;
      final end = item['endDate'] ?? weekStartStr;
      return start.compareTo(weekEndStr) <= 0 && end.compareTo(weekStartStr) >= 0;
    }).toList();

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xffdceeff), width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: week.map((day) {
              final isCurrentMonth = day.month == _currentMonth.month;
              return Expanded(
                child: InkWell(
                  onTap: _isEditingSchedule ? () => _showCompanySearchDialog(day) : null,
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
                          '${day.day}일',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCurrentMonth
                                ? (day.weekday == 7 ? Colors.red : (day.weekday == 6 ? Colors.blue : Colors.black87))
                                : Colors.black38,
                          ),
                        ),
                        if (_isEditingSchedule)
                          const Icon(Icons.search, size: 12, color: Colors.blue),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          Container(
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: Color(0xFFDCEEFF), width: 1)),
            ),
            child: Stack(
              children: [
                Row(
                  children: week.map((day) {
                    return Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          border: Border(right: BorderSide(color: Color(0xFFDCEEFF), width: 1)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                ...assignmentsInWeek.map((item) {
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

                  return Positioned(
                    top: 4,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        children: [
                          if (c1 > 0) Expanded(flex: c1, child: const SizedBox()),
                          Expanded(
                            flex: c2 - c1 + 1,
                            child: _ScheduleSpanBar(
                              item: item,
                              isEditing: _isEditingSchedule,
                              onTap: () => _showVendorDetailDialog(item),
                              onResizeDelta: (delta) => _resizeDuration(item, delta),
                            ),
                          ),
                          if (c2 < 6) Expanded(flex: 6 - c2, child: const SizedBox()),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleSpanBar extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool isEditing;
  final VoidCallback onTap;
  final Function(int) onResizeDelta;

  const _ScheduleSpanBar({
    required this.item,
    required this.isEditing,
    required this.onTap,
    required this.onResizeDelta,
  });

  @override
  State<_ScheduleSpanBar> createState() => _ScheduleSpanBarState();
}

class _ScheduleSpanBarState extends State<_ScheduleSpanBar> {
  double _dragAcc = 0.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFC084FC), width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: widget.isEditing ? null : widget.onTap,
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  widget.item['category'] ?? '',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7E22CE),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (widget.isEditing)
            MouseRegion(
              cursor: SystemMouseCursors.resizeRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) {
                  _dragAcc = 0.0;
                },
                onHorizontalDragUpdate: (details) {
                  _dragAcc += details.delta.dx;
                  if (_dragAcc > 90) {
                    widget.onResizeDelta(1);
                    _dragAcc = 0.0;
                  } else if (_dragAcc < -90) {
                    widget.onResizeDelta(-1);
                    _dragAcc = 0.0;
                  }
                },
                child: Container(
                  width: 20,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFC084FC),
                    borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
                  ),
                  child: const Icon(Icons.code, size: 12, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
