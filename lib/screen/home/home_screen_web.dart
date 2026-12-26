import 'package:hoho/widget/backspace_region.dart';
// lib/screen/home/home_screen_web.dart
// ============================================================
// HomeScreenWeb — 왼쪽 사이드바 및 모던 UI 적용 버전
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SignOutScope;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoho/service/erp_store.dart';

// 접수, 수정
import 'package:hoho/screen/reception/reception_list_screen_web.dart';
import 'package:hoho/screen/reception/reception_register_screen_web.dart';
import 'package:hoho/screen/reception/reception_detail_screen_web.dart';
import 'package:hoho/screen/reception/reception_timeline_screen_web.dart';

// 상담
import 'package:hoho/screen/consultation/consultation_list_screen_web.dart';

// 사용자
import 'package:hoho/screen/setting/user_list_screen_web.dart';
import 'package:hoho/screen/setting/user_edit_screen_web.dart';
import 'package:hoho/screen/setting/management_screen_web.dart';
import 'package:hoho/screen/setting/trade_management_screen.dart';
import 'package:hoho/screen/setting/material_management_screen.dart';
import 'package:hoho/screen/setting/vendor_list_screen_web.dart';

// 휴지통
import 'package:hoho/screen/common/recycle_bin_screen_web.dart';
import 'package:hoho/screen/common/customer_sales_dashboard_web.dart';

// 통합일정
import 'package:hoho/screen/schedule/schedule_screen_web.dart';

// 공휴일 동기화
import 'package:hoho/service/holiday_sync_service.dart';

// 견적 & 프로젝트
import 'package:hoho/screen/project/project_list_screen_web.dart';
import 'package:hoho/screen/project/project_detail_screen_web.dart';
import 'package:hoho/screen/estimate/consultation_estimate.dart';
import 'package:hoho/screen/estimate/estimate_form_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_list_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_register_screen_web.dart';

import 'package:hoho/screen/project/project_overview_screen.dart';
import 'package:hoho/screen/project/project_expense_list_screen.dart';
import 'package:hoho/screen/project/project_dashboard.dart';
part 'widget/sidebar.dart';
part 'widget/project_menu.dart';
part 'widget/navigation.dart';
part 'widget/content_router.dart';
part 'widget/reception_routes.dart';
part 'widget/estimate_routes.dart';
part 'widget/consultation_entry.dart';
part 'widget/top_bar.dart';

class HomeScreenWeb extends StatefulWidget {
  const HomeScreenWeb({super.key});

  @override
  State<HomeScreenWeb> createState() => _HomeScreenWebState();
}

class _HomeScreenWebState extends State<HomeScreenWeb> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) {
    if (!mounted || !_workingReady) return;
    setState(change);
    _saveWorkingState();
  }
  bool _workingReady = false;
  SharedPreferences? _workingPrefs;

  static const List<String> _menuItems = [
    '접수',
    '상담',
    '견적',
    '프로젝트',
    '통합일정',
    '업무일지',
    '통계',
    '관리',
  ];

  int _selectedIndex = 0;
  int? _popupIndex;
  String _userName = '사용자';
  bool _isAdmin = false;
  int _managementResetKey = 0;
  bool _isCustomerFolderExpanded = true;
  bool _isCustomerDashboard = true;
  bool _isManagementFolderExpanded = true;
  String _managementSubScreen = 'dashboard';

  String _receptionSubScreen = 'list';
  String? _selectedReceptionId;
  Map<String, dynamic>? _selectedReceptionData;

  String _consultationSubScreen = 'list';
  String? _selectedConsultationId;
  Map<String, dynamic>? _selectedConsultationData;

  String _userSubScreen = 'list';
  String? _selectedUserId;

  String _scheduleSubScreen = 'calendar';
  Map<String, dynamic>? _selectedScheduleReceptionData;
  bool _editFromSchedule = false;
  bool _editFromProject = false;

  final _estimateKey = GlobalKey<EstimateFormState>();
  void _leaveEstimate(VoidCallback action) {
    final editor = _estimateKey.currentState;
    if (editor == null) {
      action();
    } else {
      editor.requestLeave(action);
    }
  }

  String _estimateSubScreen = 'list';
  String? _selectedEstimateId;

  bool _isProjectFolderExpanded = true;
  String _projectSubScreen = 'list';
  Map<String, dynamic>? _selectedProjectData;
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadIsAdmin();
    _loadWorkingState();
  }

  String get _workingKey => 'home_working_${Supabase.instance.client.auth.currentUser?.id ?? ''}';

  Future<void> _saveWorkingState() async {
    if (!_workingReady || Supabase.instance.client.auth.currentUser == null) return;
    final key = _workingKey;
    final values = <String>[
      '$_selectedIndex', '${_selectedIndex == 0 && _isCustomerDashboard}', _receptionSubScreen,
      _selectedReceptionId ?? '', _consultationSubScreen, _selectedConsultationId ?? '',
      _projectSubScreen, _selectedProjectId ?? '', _estimateSubScreen,
      _selectedEstimateId ?? '', _managementSubScreen, _scheduleSubScreen,
      _selectedScheduleReceptionData?['id']?.toString() ?? '',
    ];
    try {
      final prefs = _workingPrefs ??= await SharedPreferences.getInstance();
      final saved = await prefs.setStringList(key, values);
      if (!saved) debugPrint('ERP working screen save failed');
    } catch (e) { debugPrint('ERP working screen save failed: $e'); }
  }

  Future<void> _loadWorkingState() async {
    try {
      final prefs = _workingPrefs ??= await SharedPreferences.getInstance();
      await prefs.reload();
      final v = prefs.getStringList(_workingKey);
      if (v == null || v.length != 13) return;
      final index = int.tryParse(v[0]) ?? 0;
      if (index < 0 || index >= _menuItems.length) return;
      Future<Map<String, dynamic>?> read(String id) async {
        if (id.isEmpty) return null;
        final doc = await ErpStore.instance.collection('receptions').doc(id).get();
        final data = doc.data();
        if (!doc.exists || data == null || data['isDeleted'] == true) return null;
        return {...data, 'id': id};
      }
      final rec = index == 0 ? await read(v[3]) : null;
      final con = index == 1 ? await read(v[5]) : null;
      final proj = index == 3 ? await read(v[7]) : null;
      final schedule = index == 4 ? await read(v[12]) : null;
      if (!mounted) return;
      setState(() {
        _selectedIndex = index;
        _isCustomerDashboard = index == 0 && v[1] == 'true' && v[2] == 'list';
        _selectedReceptionData = rec;
        _selectedReceptionId = rec?['id']?.toString();
        _receptionSubScreen = v[2] == 'register' ? 'register' :
            rec != null && ['detail','edit','timeline'].contains(v[2]) ? v[2] : 'list';
        _selectedConsultationData = con;
        _selectedConsultationId = con?['id']?.toString();
        _consultationSubScreen = con != null && ['detail','edit'].contains(v[4]) ? v[4] : 'list';
        _selectedProjectData = proj;
        _selectedProjectId = proj?['id']?.toString();
        _projectSubScreen = ['dashboard','overview','payments','expenses'].contains(v[6]) || (proj != null && ['detail','edit'].contains(v[6])) ? v[6] : 'list';
        _estimateSubScreen = 'list';
        _managementSubScreen = ['dashboard','vendors','users','recycleBin','trades','materials'].contains(v[10]) ? v[10] : 'dashboard';
        _selectedScheduleReceptionData = schedule;
        _scheduleSubScreen = schedule != null && v[11] == 'detail' ? 'detail' : 'calendar';
      });
    } catch (e) { debugPrint('ERP working screen restore failed: $e'); } finally {
      if (mounted) setState(() => _workingReady = true);
    }
  }

  Future<void> _loadUserName() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final snap = await ErpStore.instance.collection('users').doc(user.id).get();
      final data = snap.data();
      if (!mounted) return;

      final name = (data?['name'] ?? '').toString();
      if (name.isNotEmpty) {
        setState(() => _userName = name);
      } else {
        setState(() => _userName = (user.email ?? '사용자').split('@').first);
      }
    } catch (_) {}
  }

  Future<void> _loadIsAdmin() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final me = await ErpStore.instance.collection('users').doc(user.id).get();
      if (mounted) setState(() => _isAdmin = me.data()?['isAdmin'] == true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isAdmin = false);
    }
  }

  String _displayUserName(String v) => v.endsWith('님') ? v : '$v님';

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_route');
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }

  final _previousMenus = <int>[];
  int _beforePopup = 0;

  @override
  Widget build(BuildContext context) {
    if (!_workingReady) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return BackspaceRegion(onBack: _back, confirm: _editing, child: _frame());
  }

  final _shellKey=GlobalKey<ScaffoldState>();
  Widget _frame() {
    final width=MediaQuery.sizeOf(context).width;
    final narrow=width<1140;
    return Scaffold(
      key:_shellKey,
      drawer:narrow?Drawer(width:224,backgroundColor:Colors.white,child:SafeArea(child:_buildSidebar())):null,
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: Row(
              children: [
                if(!narrow) _buildSidebar(),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF8FAFC),
                    padding: EdgeInsets.all(width<720?4:10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 12,
                              spreadRadius: 0,
                              offset: Offset(0, 4),
                              color: Color(0x14000000),
                            ),
                          ],
                          border: const Border.fromBorderSide(BorderSide(color: Color(0xFFDCEEFF))),
                        ),
                        child: Stack(
                          children: [
                            const SizedBox.expand(
                              child: ColoredBox(color: Colors.transparent),
                            ),
                            Positioned.fill(
                              child: SizedBox.expand(
                                child: _buildContent(),
                              ),
                            ),
                          ],
                        ),
                      ),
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
