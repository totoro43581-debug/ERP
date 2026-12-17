import 'package:flutter/material.dart';
import 'package:hoho/screen/project/widget/project_header_card.dart';
import 'package:hoho/screen/project/widget/project_amount_card.dart';
import 'package:hoho/screen/project/widget/project_info_card.dart';
import 'package:hoho/screen/project/widget/project_schedule_tab.dart';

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
