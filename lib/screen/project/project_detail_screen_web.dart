import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
                  // 1. 헤더 카드 (주소/프로젝트명)
                  ProjectHeaderCard(
                    statusText: statusText,
                    projectName: address.isNotEmpty ? address : projectName,
                    onEdit: widget.onEdit,
                  ),
                  const SizedBox(height: 16),

                  // 2. 프로젝트 금액 카드 (실제 견적 금액 연동)
                  ProjectAmountCard(projectData: widget.projectData),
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
        return ProjectScheduleTabContent(projectData: widget.projectData);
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
      child: Row(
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
    );
  }
}

class ProjectAmountCard extends StatelessWidget {
  final Map<String, dynamic> projectData;

  const ProjectAmountCard({super.key, required this.projectData});

  @override
  Widget build(BuildContext context) {
    final rawAmount = projectData['totalSum'] ?? projectData['contractAmount'] ?? projectData['amount'] ?? projectData['estimateAmount'] ?? 74690000;
    final amountNum = int.tryParse(rawAmount.toString()) ?? 74690000;
    final formatter = NumberFormat('#,###');
    final amountText = '${formatter.format(amountNum)}원';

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
  late Map<String, List<Map<String, dynamic>>> _scheduleAssignments;

  @override
  void initState() {
    super.initState();
    final existing = widget.projectData['scheduleAssignments'];
    if (existing is Map) {
      _scheduleAssignments = Map<String, List<Map<String, dynamic>>>.from(
        existing.map((k, v) => MapEntry(k.toString(), (v as List).map((e) => Map<String, dynamic>.from(e)).toList())),
      );
    } else {
      _scheduleAssignments = {};
    }
  }

  void _saveAssignments() {
    widget.projectData['scheduleAssignments'] = _scheduleAssignments;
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

  // 캘린더에 등록된 일정 배지를 눌렀을 때 업체 선택/변경 다이얼로그 호출
  Future<void> _showVendorAssignmentDialog(Map<String, dynamic> item, String key, int index, DateTime day) async {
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
                                  final list = List<Map<String, dynamic>>.from(_scheduleAssignments[key] ?? []);
                                  list[index] = {
                                    ...item,
                                    'vendorName': v['vendorName'] ?? '',
                                    'name': v['name'] ?? '',
                                    'phone': v['phone'] ?? '',
                                  };
                                  _scheduleAssignments = Map<String, List<Map<String, dynamic>>>.from(_scheduleAssignments)
                                    ..[key] = list;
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
                final list = List<Map<String, dynamic>>.from(_scheduleAssignments[key] ?? []);
                list.removeAt(index);
                if (list.isEmpty) {
                  _scheduleAssignments.remove(key);
                } else {
                  _scheduleAssignments[key] = list;
                }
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

  // 1단계: 날짜를 클릭했을 때는 깔끔하고 넓은 공정(카테고리) 선택 다이얼로그 표시
  Future<void> _showCompanySearchDialog(DateTime day) async {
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
            Text('${day.year}년 ${day.month}월 ${day.day}일 공정 선택', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                                final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                                final list = List<Map<String, dynamic>>.from(_scheduleAssignments[key] ?? []);
                                list.add({
                                  'category': cat,
                                  'vendorName': '(업체 미지정)',
                                  'name': '-',
                                  'phone': '-',
                                });
                                _scheduleAssignments = Map<String, List<Map<String, dynamic>>>.from(_scheduleAssignments)
                                  ..[key] = list;
                                _saveAssignments();
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$cat 공정이 ${day.month}월 ${day.day}일에 등록되었습니다. (업체는 일정을 눌러 선택하세요)')),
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

    final cellHeight = _isEditingSchedule ? 140.0 : 90.0;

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
          Table(
            border: TableBorder.all(color: const Color(0xffdceeff)),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: Color(0xfff8fafc)),
                children: ['일', '월', '화', '수', '목', '금', '토']
                    .map((d) => Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(d, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: d == '일' ? Colors.red : (d == '토' ? Colors.blue : Colors.black))),
                        ))
                    .toList(),
              ),
              for (final week in weeks)
                TableRow(
                  children: week.map((day) {
                    final isCurrentMonth = day.month == _currentMonth.month;
                    final key = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                    final List<Map<String, dynamic>> dayAssignments = _scheduleAssignments[key] ?? <Map<String, dynamic>>[];

                    return InkWell(
                      onTap: _isEditingSchedule ? () => _showCompanySearchDialog(day) : null,
                      child: Container(
                        height: cellHeight,
                        padding: const EdgeInsets.all(6),
                        color: isCurrentMonth ? Colors.white : Colors.grey[50],
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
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
                                  const Icon(Icons.search, size: 14, color: Colors.blue),
                              ],
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: cellHeight - 35,
                              child: SingleChildScrollView(
                                child: Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: dayAssignments.asMap().entries.map((entry) {
                                    final index = entry.key;
                                    final item = entry.value;
                                    final hasVendor = (item['vendorName'] ?? '').toString().isNotEmpty && item['vendorName'] != '(업체 미지정)';

                                    return InkWell(
                                      onTap: () => _showVendorAssignmentDialog(item, key, index, day),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: hasVendor ? const Color(0xFFDCEEFF) : const Color(0xFFFEF3C7),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: hasVendor ? const Color(0xFF2563EB) : const Color(0xFFD97706),
                                            width: 1.0,
                                          ),
                                        ),
                                        child: Text(
                                          hasVendor ? '${item['category']} (${item['vendorName']})' : '${item['category']} (업체선택)',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: hasVendor ? const Color(0xFF1E3A8A) : const Color(0xFF92400E),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
