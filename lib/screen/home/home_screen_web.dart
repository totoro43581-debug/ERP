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

part 'widget/sidebar.dart';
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
  void _updateView(VoidCallback change) => setState(change);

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

  Future<void> _saveWorkingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('home_selectedIndex', _selectedIndex);
      if (_popupIndex != null) {
        await prefs.setInt('home_popupIndex', _popupIndex!);
      } else {
        await prefs.remove('home_popupIndex');
      }
      await prefs.setString('home_projectSubScreen', _projectSubScreen);
      if (_selectedProjectId != null) {
        await prefs.setString('home_selectedProjectId', _selectedProjectId!);
      } else {
        await prefs.remove('home_selectedProjectId');
      }
      await prefs.setString('home_receptionSubScreen', _receptionSubScreen);
      if (_selectedReceptionId != null) {
        await prefs.setString('home_selectedReceptionId', _selectedReceptionId!);
      } else {
        await prefs.remove('home_selectedReceptionId');
      }
    } catch (_) {}
  }

  Future<void> _loadWorkingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final idx = prefs.getInt('home_selectedIndex');
      final pop = prefs.getInt('home_popupIndex');
      final projSub = prefs.getString('home_projectSubScreen');
      final projId = prefs.getString('home_selectedProjectId');
      final recSub = prefs.getString('home_receptionSubScreen');
      final recId = prefs.getString('home_selectedReceptionId');

      if (idx != null || pop != null || projSub != null || recSub != null) {
        setState(() {
          if (idx != null) _selectedIndex = idx;
          if (pop != null) _popupIndex = pop;
          if (projSub != null) _projectSubScreen = projSub;
          if (projId != null) _selectedProjectId = projId;
          if (recSub != null) _receptionSubScreen = recSub;
          if (recId != null) _selectedReceptionId = recId;
        });

        if (projSub == 'detail' && projId != null) {
          final doc = await ErpStore.instance.collection('receptions').doc(projId).get();
          if (doc.exists && doc.data() != null) {
            setState(() {
              _selectedProjectData = {...doc.data()!, 'id': doc.id};
            });
          }
        }
      }
    } catch (_) {}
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
