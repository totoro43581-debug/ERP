import 'package:flutter/material.dart';
import 'widget/project_expense_tab.dart';
import 'widget/project_settlement_tab.dart';
import 'widget/project_dashboard_tab.dart';
import 'widget/project_site_tab.dart';
import 'widget/project_material_tab.dart';
import 'widget/project_order_tab.dart';
import 'package:hoho/screen/reception/reception_register_screen_web.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/project/widget/project_header_card.dart';
import 'package:hoho/screen/project/widget/project_amount_card.dart';
import 'package:hoho/screen/project/widget/project_info_card.dart';
import 'package:hoho/screen/project/widget/project_schedule_tab.dart';
import 'package:hoho/screen/project/widget/project_consultation_tab.dart';
import 'package:hoho/screen/project/widget/project_estimate_tab.dart';

class ProjectDetailScreenWeb extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final ValueChanged<String>? onOpenEstimateEdit;

  const ProjectDetailScreenWeb({
    super.key,
    required this.projectData,
    required this.onBack,
    required this.onEdit,
    this.onOpenEstimateEdit,
  });

  @override
  State<ProjectDetailScreenWeb> createState() => _ProjectDetailScreenWebState();
}

class _ProjectDetailScreenWebState extends State<ProjectDetailScreenWeb> {
  int _contractFormVersion = 0;
  final _selectedTab = ValueNotifier<int>(0);
  MaterialDraft _materialDraft = MaterialDraft();

  @override
  void didUpdateWidget(covariant ProjectDetailScreenWeb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.projectData['id'] ?? oldWidget.projectData['docId']) !=
        (widget.projectData['id'] ?? widget.projectData['docId'])) {
      _materialDraft = MaterialDraft();
    }
  }

  @override
  void dispose() {
    _selectedTab.dispose();
    super.dispose();
  }

  final List<String> _tabs = const [
    '일정',
    '상담',
    '고객페이지',
    '계약',
    '견적',
    '마감재',
    '발주',
    '현장',
    '지출',
    'AS',
    '정산',
    '종합현황'
  ];

  String _s(dynamic v) => (v ?? '').toString();

  Future<void> _updateProjectField(Map<String, dynamic> patch) async {
    setState(() {
      widget.projectData.addAll(patch);
    });
    final docId = widget.projectData['id'] ?? widget.projectData['docId'];
    if (docId != null) {
      try {
        final docRef = ErpStore.instance.collection('receptions').doc(docId.toString());
        final currentDoc = await docRef.get();
        final Map<String, dynamic> currentData = currentDoc.exists && currentDoc.data() != null
            ? Map<String, dynamic>.from(currentDoc.data()!)
            : {};
        await docRef.update({
          ...currentData,
          ...widget.projectData.map((k, v) => MapEntry(k.toString(), v)),
          ...patch,
          'updatedAt': ErpStore.serverTime,
        });
      } catch (_) {}
    }
  }

  Future<void> _showUserSelectDialog(String title, String idField, String nameField) async {
    List<Map<String, dynamic>> users = [];
    try {
      final qs = await ErpStore.instance.collection('users').get();
      users = qs.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {}

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('$title 변경', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 360,
          height: 300,
          child: users.isEmpty
              ? const Center(child: Text('등록된 사용자가 없습니다.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final u = users[index];
                    return ListTile(
                      title: Text(u['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('연락처: ${u['phone'] ?? ''} | 직급: ${u['role'] ?? ''}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, minimumSize: const Size(60, 28)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _updateProjectField({
                            idField: u['id'],
                            nameField: u['name'],
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$title이(가) [${u['name']}]님으로 지정되었습니다.')),
                          );
                        },
                        child: const Text('선택', style: TextStyle(fontSize: 12)),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }

  Future<void> _showAccessCodeDialog() async {
    final d = widget.projectData;
    final frontCtrl = TextEditingController(text: _s(d['accessFront']));
    final unitCtrl = TextEditingController(text: _s(d['accessUnit']));

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('출입번호(현관 / 세대) 수정', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: frontCtrl,
                decoration: const InputDecoration(labelText: '현관입구 번호', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: unitCtrl,
                decoration: const InputDecoration(labelText: '세대입구 번호', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _updateProjectField({
                'accessFront': frontCtrl.text.trim(),
                'accessUnit': unitCtrl.text.trim(),
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('출입번호가 수정되었습니다.')),
              );
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.projectData;
    final projectName = _s(d['project']).ifEmpty(_s(d['projectName'])).ifEmpty('프로젝트명 미지정');
    final address = _s(d['address1']).isNotEmpty ? '${_s(d['address1'])} ${_s(d['address2'])}'.trim() : _s(d['address']);
    final statusText = _s(d['status']) == 'contract' ? '계약' : (_s(d['status']) == 'construct' ? '시공중' : _s(d['status']) == 'done' ? '완료' : '예정');

    return Scaffold(
      backgroundColor: const Color(0xffF5F8F7),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 상단 탭 네비게이션 바
          ValueListenableBuilder<int>(
            valueListenable: _selectedTab,
            builder: (context, index, _) => ProjectTabBar(
              tabs: _tabs,
              selectedIndex: index,
              onTabSelected: (i) => _selectedTab.value = i,
              onBack: widget.onBack,
            ),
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
                    projectData: widget.projectData,
                    onChangeMainManager: () => _showUserSelectDialog('현장 정담당자', 'siteMainId', 'siteMainName'),
                    onChangeSubManager: () => _showUserSelectDialog('현장 부담당자', 'siteSubId', 'siteSubName'),
                    onChangeDesigner: () => _showUserSelectDialog('디자이너', 'designerId', 'designerName'),
                    onEditAccessCode: _showAccessCodeDialog,
                  ),
                  const SizedBox(height: 16),

                  // 5. 탭 선택에 따른 하부 콘텐츠 영역
                  ValueListenableBuilder<int>(
                    valueListenable: _selectedTab,
                    builder: (context, index, _) => _buildTabContent(index),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(int index) {
    switch (index) {
      case 0:
        return ProjectScheduleTabContent(projectData: widget.projectData);
      case 1:
        return ProjectConsultationTabContent(projectData: widget.projectData);
      case 3:
        final id = _s(widget.projectData['id'] ?? widget.projectData['docId']);
        if (id.isEmpty) return const Text('프로젝트 식별 정보가 없습니다.');
        return ReceptionRegisterScreenWeb(
          key: ValueKey('contract:$id:$_contractFormVersion'),
          editingDocId: id,
          contractOnly: true,
          onSubmit: (data) => setState(() => widget.projectData.addAll(data)),
          onCancel: () => setState(() => _contractFormVersion++),
        );
      case 4:
        return ProjectEstimateTabContent(
          projectData: widget.projectData,
          onOpenEstimateEdit: widget.onOpenEstimateEdit,
        );
      case 5:
        return ProjectMaterialTab(key: ValueKey(_s(widget.projectData['id'] ?? widget.projectData['docId'])), draft: _materialDraft, projectId: _s(widget.projectData['id'] ?? widget.projectData['docId']), projectName: _s(widget.projectData['project']).ifEmpty(_s(widget.projectData['projectName'])));
      case 6:
        final orderProjectId = _s(widget.projectData['id'] ?? widget.projectData['docId']);
        return ProjectOrderTab(key: ValueKey(orderProjectId), projectId: orderProjectId);
      case 7:
        final siteId = _s(widget.projectData['id'] ?? widget.projectData['docId']);
        if (siteId.isEmpty) return const Text('프로젝트 식별 정보가 없습니다.');
        return ProjectSiteTab(key: ValueKey(siteId), projectId: siteId);
      case 8:
        return ProjectExpenseTabContent(projectId: _s(widget.projectData['id'] ?? widget.projectData['docId']));
      case 10:
        final settlementId=_s(widget.projectData['id'] ?? widget.projectData['docId']);
        return ProjectSettlementTab(key:ValueKey(settlementId),projectId:settlementId);
      case 11:
        final dashboardId=_s(widget.projectData['id'] ?? widget.projectData['docId']);
        return ProjectDashboardTab(key:ValueKey('dashboard:$dashboardId'),projectId:dashboardId,onOpenTab:(i)=>_selectedTab.value=i);
      default:
        return Container(
          padding: const EdgeInsets.all(40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xffDDE5E3)),
          ),
          child: Text('${_tabs[index]} 화면 준비 중입니다.',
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
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xffDDE5E3))),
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
            child: LayoutBuilder(builder:(context,box){
            if(box.maxWidth<tabs.fold<double>(0,(sum,t)=>sum+40+t.length*16)){
              return DropdownButton<int>(isExpanded:true,value:selectedIndex,items:[for(final (i,tab) in tabs.indexed)DropdownMenuItem(value:i,child:Text(tab,overflow:TextOverflow.ellipsis))],onChanged:(i){if(i!=null)onTabSelected(i);});
            }
            return Row(
                children: [
                  for (final (i, tab) in tabs.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: InkWell(
                        onTap: () => onTabSelected(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: selectedIndex == i ? const Color(0xFF285B51) : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Text(
                            tab,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: selectedIndex == i ? FontWeight.bold : FontWeight.normal,
                              color: selectedIndex == i ? const Color(0xFF285B51) : const Color(0xFF66736F),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );}),
          ),
        ],
      ),
    );
  }
}
