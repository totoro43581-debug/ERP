import 'package:flutter/material.dart';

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
                  // 1. 헤더 카드 (상태 배지, 프로젝트명, 현장 전환, 수정 버튼)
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

                  // 4. 하단 액션 버튼들 (현장일지, 출근부, 정보복사, 일정복사)
                  const ProjectActionButtonsCard(),
                  const SizedBox(height: 24),

                  // 5. 탭 선택에 따른 하부 콘텐츠 영역 (예: 일정 탭일 경우 캘린더/스케줄 뷰)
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

// ==========================================
// 🧩 위젯 모듈들 (추후 수정 및 확장 용이)
// ==========================================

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
      color: Colors.white,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xfff3f4f6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('대표·총괄 전용', style: TextStyle(fontSize: 11, color: Colors.grey)),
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xfffef3c7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(statusText,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xffd97706))),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    projectName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.swap_horiz, size: 16),
                    label: const Text('현장 전환'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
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
                infoRow('현장정보', const Text('—', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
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
                infoRow('계약·수급', InkWell(onTap: () {}, child: const Text('계약·수급 금액 관리 >', style: TextStyle(fontSize: 13, color: Colors.blue, fontWeight: FontWeight.w600)))),
                infoRow(
                  '상황 메모',
                  TextField(
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '상황 메모 입력... (예: 입주 6/15 예정)',
                      hintStyle: const TextStyle(fontSize: 12),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ),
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
        actionBtn('현장일지', Icons.assignment),
        const SizedBox(width: 12),
        actionBtn('현장 출근부', Icons.badge),
        const SizedBox(width: 12),
        actionBtn('현장정보 복사', Icons.copy),
        const SizedBox(width: 12),
        actionBtn('일정 복사', Icons.calendar_today),
      ],
    );
  }
}

class ProjectScheduleTabContent extends StatelessWidget {
  const ProjectScheduleTabContent({super.key});

  @override
  Widget build(BuildContext context) {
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
                  OutlinedButton(onPressed: () {}, child: const Text('보기 설정')),
                  const SizedBox(width: 8),
                  const Text('단축키 9'),
                ],
              ),
              const Text('‹  일정  ›', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  OutlinedButton(onPressed: () {}, child: const Text('날짜 이동')),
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
              TableRow(
                children: List.generate(7, (i) => Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text('10/${11 + i}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                )),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
