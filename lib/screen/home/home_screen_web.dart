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

class HomeScreenWeb extends StatefulWidget {
  const HomeScreenWeb({super.key});

  @override
  State<HomeScreenWeb> createState() => _HomeScreenWebState();
}

class _HomeScreenWebState extends State<HomeScreenWeb> {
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

  Widget _buildTopBar() {
    return _WebTopBar(
      title: '호호 ERP',
      userName: _displayUserName(_userName),
      isAdmin: _isAdmin,
      onHolidaySync: _runHolidaySync,
      onOpenUsers: () => _leaveEstimate(() => _onPopupTap(98)),
      onOpenRecycleBin: () => _leaveEstimate(() => _onPopupTap(97)),
      onLogout: _logout,
    );
  }

  Widget _buildSidebar() {
    const icons = [
      Icons.inbox_outlined,
      Icons.chat_bubble_outline,
      Icons.request_quote_outlined,
      Icons.folder_open_outlined,
      Icons.calendar_month_outlined,
      Icons.edit_note_outlined,
      Icons.bar_chart_outlined,
      Icons.admin_panel_settings_outlined,
    ];

    final isCustomerActive = _selectedIndex == 0 || _selectedIndex == 1;
    final isManagementActive = _selectedIndex == 7;

    return Container(
      width: 200,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFDCEEFF))),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        children: [
          // 📁 고객 영업 폴더 (접수 + 상담)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => setState(() {
                    _isCustomerFolderExpanded = !_isCustomerFolderExpanded;
                    if (_isCustomerFolderExpanded) {
                      _isCustomerDashboard = true;
                      _selectedIndex = 0;
                    }
                  }),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isCustomerActive && !_isCustomerFolderExpanded
                          ? const Color(0xFFDCEEFF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.folder_shared_outlined, size: 18, color: Colors.black54),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            '고객 영업',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          _isCustomerFolderExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: Colors.black45,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isCustomerFolderExpanded) ...[
                  // 대시보드
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => setState(() {
                        _isCustomerDashboard = true;
                        _selectedIndex = 0;
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _isCustomerDashboard && (_selectedIndex == 0 || _selectedIndex == 1)
                              ? const Color(0xFFDCEEFF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.dashboard_outlined, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('대시보드', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  for (int i = 0; i <= 1; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                      child: InkWell(
                        onTap: () => _leaveEstimate(() {
                          setState(() => _isCustomerDashboard = false);
                          _onMenuTap(i);
                        }),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                ? const Color(0xFFDCEEFF)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icons[i],
                                size: 16,
                                color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                    ? Colors.black
                                    : Colors.black54,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _menuItems[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                      ? Colors.black
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          // 나머지 상위 메뉴들 (2 ~ 6)
          for (int i = 2; i <= 6; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                onTap: () => _leaveEstimate(() => _onMenuTap(i)),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: (_popupIndex == null) && _selectedIndex == i
                        ? const Color(0xFFDCEEFF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icons[i],
                        size: 18,
                        color: (_popupIndex == null) && _selectedIndex == i
                            ? Colors.black
                            : Colors.black54,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _menuItems[i],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: (_popupIndex == null) && _selectedIndex == i
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: (_popupIndex == null) && _selectedIndex == i
                              ? Colors.black
                              : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // 📁 관리 폴더 (대시보드 + 업체 + 이용자 + 공휴일 + 휴지통)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => setState(() {
                    _isManagementFolderExpanded = !_isManagementFolderExpanded;
                    if (_isManagementFolderExpanded) {
                      _selectedIndex = 7;
                      _managementSubScreen = 'dashboard';
                    }
                  }),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isManagementActive && !_isManagementFolderExpanded
                          ? const Color(0xFFDCEEFF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.admin_panel_settings_outlined, size: 18, color: Colors.black54),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            '관리',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          _isManagementFolderExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: Colors.black45,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isManagementFolderExpanded) ...[
                  // 대시보드
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'dashboard';
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'dashboard'
                              ? const Color(0xFFDCEEFF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.dashboard_outlined, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('대시보드', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 업체 관리
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'vendors';
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'vendors'
                              ? const Color(0xFFDCEEFF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.business_outlined, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('업체 관리', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 이용자 관리
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'users';
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'users'
                              ? const Color(0xFFDCEEFF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.people_outline, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('이용자 관리', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 공휴일 동기화
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => _runHolidaySync(),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.event_available_outlined, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('공휴일 동기화', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 휴지통 관리
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'recycleBin';
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'recycleBin'
                              ? const Color(0xFFDCEEFF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.delete_outline, size: 16, color: Colors.black54),
                            SizedBox(width: 10),
                            Text('휴지통 관리', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_route');
    await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }

  final _previousMenus = <int>[];
  int _beforePopup = 0;
  bool get _editing => _popupIndex == 98 && _userSubScreen == 'edit' ||
      _selectedIndex == 0 && {'register','edit'}.contains(_receptionSubScreen) ||
      _selectedIndex == 1 && _consultationSubScreen == 'edit' ||
      _selectedIndex == 2 && _estimateSubScreen != 'list';

  void _back() {
    setState(() {
      if (_popupIndex != null) {
        if (_popupIndex == 98 && _userSubScreen == 'edit') {
          _userSubScreen = 'list';
          _selectedUserId = null;
        } else {
          _popupIndex = null;
          _selectedIndex = _beforePopup;
        }
      } else if (_selectedIndex == 0 && _receptionSubScreen != 'list') {
        if (_editFromSchedule) {
          _editFromSchedule = false;
          _selectedIndex = 4;
          _receptionSubScreen = 'list';
        } else if (_receptionSubScreen == 'timeline' ||
            (_receptionSubScreen == 'edit' && _selectedReceptionData != null)) {
          _receptionSubScreen = 'detail';
        } else {
          _receptionSubScreen = 'list';
          _selectedReceptionId = null;
          _selectedReceptionData = null;
        }
      } else if (_selectedIndex == 1 && _consultationSubScreen != 'list') {
        _consultationSubScreen = _consultationSubScreen == 'edit' && _selectedConsultationData != null
            ? 'detail' : 'list';
        if (_consultationSubScreen == 'list') {
          _selectedConsultationData = null;
          _selectedConsultationId = null;
        }
      } else if (_selectedIndex == 2 && _estimateSubScreen != 'list') {
        if (_estimateSubScreen == 'fromConsultation') _selectedIndex = 1;
        _estimateSubScreen = 'list';
        _selectedEstimateId = null;
      } else if (_selectedIndex == 4 && _scheduleSubScreen == 'detail') {
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      } else if (_previousMenus.isNotEmpty) {
        _onMenuTap(_previousMenus.removeLast(), remember: false);
      }
    });
    _saveWorkingState();
  }

  void _onMenuTap(int index, {bool remember = true}) {
    if (remember && _selectedIndex >= 0 && _selectedIndex != index) {
      _previousMenus.add(_selectedIndex);
      if (_previousMenus.length > 64) _previousMenus.removeAt(0);
    }
    _editFromSchedule = false;
    setState(() {
      _selectedIndex = index;
      _popupIndex = null;

      if (index == 0) {
        _receptionSubScreen = 'list';
        _selectedReceptionId = null;
        _selectedReceptionData = null;
      } else if (index == 1) {
        _consultationSubScreen = 'list';
        _selectedConsultationId = null;
        _selectedConsultationData = null;
      } else if (index == 2) {
        _estimateSubScreen = 'list';
        _selectedEstimateId = null;
      } else if (index == 4) {
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      } else if (index == 3) {
        _projectSubScreen = 'list';
        _selectedProjectId = null;
        _selectedProjectData = null;
      } else if (index == 7) {
        _managementResetKey++;
        _managementSubScreen = 'dashboard';
      }
    });
    _saveWorkingState();
  }

  void _onPopupTap(int index) {
    setState(() {
      if (_selectedIndex >= 0) _beforePopup = _selectedIndex;
      _popupIndex = index;
      _selectedIndex = -1;
    });
    _saveWorkingState();
  }

  Future<void> _openScheduleReceptionDetail(String receptionId) async {
    try {
      final doc = await ErpStore.instance.collection('receptions').doc(receptionId).get();
      if (!doc.exists) return;
      final data = doc.data()!;
      data['id'] = receptionId;

      if (!mounted) return;
      setState(() {
        _selectedScheduleReceptionData = data;
        _scheduleSubScreen = 'detail';
      });
    } catch (_) {}
  }

  Future<void> _runHolidaySync() async {
    final now = DateTime.now();
    final years = [now.year, now.year + 1];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('공휴일 동기화'),
        content: Text('${years[0]}년 + ${years[1]}년 공휴일을 Supabase(holidays)에 저장합니다.\n\n진행하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('진행')),
        ],
      ),
    );
    if (ok != true) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: SizedBox(
          height: 70,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('동기화 중...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      int totalInserted = 0;
      for (final y in years) {
        final inserted = await HolidaySyncService.syncYear(y);
        totalInserted += inserted;
      }

      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('완료: ${years[0]}년+${years[1]}년 공휴일 $totalInserted건 저장됨')),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동기화 실패: $e')),
        );
      }
    }
  }

  Widget _buildContent() {
    if (_popupIndex == 98) {
      if (_userSubScreen == 'edit' && _selectedUserId != null) {
        return UserEditScreenWeb(
          userId: _selectedUserId!,
          onBack: () {
            setState(() {
              _userSubScreen = 'list';
              _selectedUserId = null;
            });
          },
        );
      }
      return UserListScreenWeb(
        onBack: () {
          setState(() {
            _popupIndex = null;
            _selectedIndex = 0;
            _receptionSubScreen = 'list';
          });
        },
        onEditTap: (uid) {
          setState(() {
            _selectedUserId = uid;
            _userSubScreen = 'edit';
          });
        },
      );
    }

    if (_popupIndex == 97) {
      return RecycleBinScreenWeb(
        onBack: () {
          setState(() {
            _popupIndex = null;
            _selectedIndex = 0;
          });
        },
      );
    }

    if (_selectedIndex == 1) {
      return _ForceConsultation(
        mode: _consultationSubScreen,
        onEditTap: (id) {
          setState(() {
            _selectedConsultationId = id;
            _consultationSubScreen = 'edit';
          });
        },
        onDetailTap: (rowData) {
          setState(() {
            _selectedConsultationData = rowData;
            _selectedConsultationId = rowData['id']?.toString();
            _consultationSubScreen = 'detail';
          });
        },
        editBuilder: () {
          if (_selectedConsultationId == null) {
            setState(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          return ReceptionRegisterScreenWeb(
            editingDocId: _selectedConsultationId!,
            onCancel: () {
              setState(() {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
          );
        },
        detailBuilder: () {
          if (_selectedConsultationData == null) {
            setState(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: _selectedConsultationData!,
            onCreateEstimate: () => setState(() {
              _selectedIndex = 2;
              _selectedEstimateId = null;
              _estimateSubScreen = 'fromConsultation';
            }),
            onBack: () {
              setState(() {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
            onEdit: (id) {
              setState(() {
                _selectedConsultationId = id;
                _consultationSubScreen = 'edit';
              });
            },
            onTimeline: (_) {},
          );
        },
      );
    }

    if (_isCustomerDashboard && (_selectedIndex == 0 || _selectedIndex == 1)) {
      return CustomerSalesDashboardWeb(
        onOpenReception: () => setState(() {
          _isCustomerDashboard = false;
          _onMenuTap(0);
        }),
        onOpenConsultation: () => setState(() {
          _isCustomerDashboard = false;
          _onMenuTap(1);
        }),
      );
    }

    switch (_selectedIndex) {
      case 0:
        return _buildReceptionContent();

      case 2:
        return _buildEstimateContent();

      case 3:
        if (_projectSubScreen == 'detail') {
          final data = _selectedProjectData;
          if (data == null) {
            setState(() => _projectSubScreen = 'list');
            return const SizedBox.shrink();
          }
          return ProjectDetailScreenWeb(
            projectData: data,
            onBack: () {
              setState(() {
                _projectSubScreen = 'list';
                _selectedProjectId = null;
                _selectedProjectData = null;
              });
              _saveWorkingState();
            },
            onEdit: () {
              final id = _selectedProjectId;
              if (id != null) {
                setState(() {
                  _selectedReceptionId = id;
                  _receptionSubScreen = 'edit';
                  _selectedIndex = 0;
                  _projectSubScreen = 'list';
                });
                _saveWorkingState();
              }
            },
          );
        }
        return ProjectListScreenWeb(
          onProjectTap: (id, rowData) {
            setState(() {
              _selectedProjectId = id;
              _selectedProjectData = rowData;
              _projectSubScreen = 'detail';
            });
            _saveWorkingState();
          },
        );
      case 4:
        if (_scheduleSubScreen == 'detail') {
          final data = _selectedScheduleReceptionData;
          if (data == null) {
            setState(() => _scheduleSubScreen = 'calendar');
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: data,
            onBack: () {
              setState(() {
                _scheduleSubScreen = 'calendar';
                _selectedScheduleReceptionData = null;
              });
            },
            onEdit: (id) {
              setState(() {
                _editFromSchedule = true;
                _selectedReceptionId = id;
                _receptionSubScreen = 'edit';
                _selectedIndex = 0;
              });
            },
            onTimeline: (detailData) {
              setState(() {
                _editFromSchedule = true;
                _selectedReceptionData = detailData;
                _receptionSubScreen = 'timeline';
                _selectedIndex = 0;
              });
            },
          );
        }

        return ScheduleScreenWeb(
          onOpenDetail: (receptionId) => _openScheduleReceptionDetail(receptionId),
          onOpenEdit: (receptionId) {
            setState(() {
              _editFromSchedule = true;
              _selectedIndex = 0;
              _popupIndex = null;
              _selectedReceptionId = receptionId;
              _receptionSubScreen = 'edit';
              _scheduleSubScreen = 'calendar';
              _selectedScheduleReceptionData = null;
            });
          },
        );

      case 7:
        if (_managementSubScreen == 'vendors') {
          return VendorListScreenWeb(
            onBack: () => setState(() => _managementSubScreen = 'dashboard'),
          );
        } else if (_managementSubScreen == 'users') {
          return UserListScreenWeb(
            onBack: () => setState(() => _managementSubScreen = 'dashboard'),
            onEditTap: (userId) {
              setState(() {
                _selectedUserId = userId;
                _userSubScreen = 'edit';
                _onPopupTap(98);
              });
            },
          );
        } else if (_managementSubScreen == 'recycleBin') {
          return RecycleBinScreenWeb(
            onBack: () => setState(() => _managementSubScreen = 'dashboard'),
          );
        }
        return ManagementScreenWeb(
          key: ValueKey(_managementResetKey),
          onOpenVendors: () => setState(() => _managementSubScreen = 'vendors'),
          onOpenUsers: () => setState(() => _managementSubScreen = 'users'),
          onOpenRecycleBin: () => setState(() => _managementSubScreen = 'recycleBin'),
          onHolidaySync: _runHolidaySync,
        );

      default:
        final safe = (_selectedIndex >= 0 && _selectedIndex < _menuItems.length) ? _menuItems[_selectedIndex] : '';
        return Center(child: Text(safe));
    }
  }

  Widget _buildReceptionContent() {
    switch (_receptionSubScreen) {
      case 'register':
        return ReceptionRegisterScreenWeb(
          onCancel: () => setState(() => _receptionSubScreen = 'list'),
        );

      case 'edit':
        final id = _selectedReceptionId;
        if (id == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }

        void goBackAfterEdit() {
          if (_editFromSchedule) {
            setState(() {
              _editFromSchedule = false;
              _selectedIndex = 4;
              _scheduleSubScreen = 'calendar';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
            return;
          }

          setState(() {
            _receptionSubScreen = 'list';
            _selectedReceptionId = null;
            _selectedReceptionData = null;
          });
        }

        return ReceptionRegisterScreenWeb(
          editingDocId: id,
          onCancel: goBackAfterEdit,
        );

      case 'detail':
        final data = _selectedReceptionData;
        if (data == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionDetailScreenWeb(
          data: data,
          onBack: () {
            setState(() {
              _receptionSubScreen = 'list';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
          },
          onEdit: (id) {
            setState(() {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onTimeline: (detailData) {
            setState(() {
              _selectedReceptionData = detailData;
              _receptionSubScreen = 'timeline';
            });
          },
        );

      case 'timeline':
        final data = _selectedReceptionData;
        if (data == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionTimelineScreenWeb(
          data: data,
          onBack: () => setState(() => _receptionSubScreen = 'detail'),
          onDetail: () => setState(() => _receptionSubScreen = 'detail'),
        );

      case 'list':
      default:
        return ReceptionListScreenWeb(
          onRegisterTap: () => setState(() => _receptionSubScreen = 'register'),
          onEditTap: (id) {
            setState(() {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onDetailTap: (rowData) {
            setState(() {
              _selectedReceptionData = rowData;
              _selectedReceptionId = rowData['id']?.toString();
              _receptionSubScreen = 'detail';
            });
          },
        );
    }
  }

  Widget _buildEstimateContent() {
    switch (_estimateSubScreen) {
      case 'fromConsultation':
      case 'register':
        final fromConsultation = _estimateSubScreen == 'fromConsultation';
        return EstimateRegisterScreenWeb(
          key: ValueKey(_estimateSubScreen),
          source: fromConsultation ? ConsultationEstimate(_selectedConsultationData!) : null,
          onCancel: () {
            setState(() {
              if (fromConsultation) _selectedIndex = 1;
              _estimateSubScreen = 'list';
              _selectedEstimateId = null;
            });
          },
          onCreated: (id) => setState(() {
            _selectedEstimateId = id;
            _estimateSubScreen = 'edit';
          }),
        );
      case 'edit':
        return EstimateFormScreenWeb(
          key: _estimateKey,
          estimateId: _selectedEstimateId!,
          onBack: () => setState(() {
            _estimateSubScreen = 'list';
            _selectedEstimateId = null;
          }),
        );
      case 'list':
      default:
        return EstimateListScreenWeb(
          onRegisterTap: () {
            setState(() {
              _estimateSubScreen = 'register';
              _selectedEstimateId = null;
            });
          },
          onEditTap: (estimateId) {
            setState(() {
              _selectedEstimateId = estimateId;
              _estimateSubScreen = 'edit';
            });
          },
          onContract: (estimateId, estimateData) async {
            final total = (estimateData['estimateTotal'] as num?)?.toInt() ?? 0;
            final deposit = (total * 0.10).round();
            final start = (total * 0.30).round();
            final mid1 = (total * 0.40).round();
            final mid2 = 0;
            final finalPay = total - (deposit + start + mid1 + mid2);

            final nowIso = DateTime.now().toIso8601String();
            final receptionData = {
              'customerName': estimateData['customerName'] ?? '',
              'phone1': estimateData['phone1'] ?? estimateData['phone'] ?? '',
              'project': estimateData['estimateTitle'] ?? estimateData['estimateName'] ?? '견적 계약',
              'address1': estimateData['address1'] ?? estimateData['address'] ?? '',
              'address2': estimateData['address2'] ?? '',
              'status': 'contract',
              'contractEstimate': estimateId,
              'payTotalSupply': total,
              'payTotalVat': (total * 0.1).round(),
              'payTotalSum': total + (total * 0.1).round(),
              'payDepositSupply': deposit,
              'payDepositVat': (deposit * 0.1).round(),
              'payDepositSum': deposit + (deposit * 0.1).round(),
              'payStartSupply': start,
              'payStartVat': (start * 0.1).round(),
              'payStartSum': start + (start * 0.1).round(),
              'payMid1Supply': mid1,
              'payMid1Vat': (mid1 * 0.1).round(),
              'payMid1Sum': mid1 + (mid1 * 0.1).round(),
              'payMid2Supply': mid2,
              'payMid2Vat': 0,
              'payMid2Sum': 0,
              'payFinalSupply': finalPay,
              'payFinalVat': (finalPay * 0.1).round(),
              'payFinalSum': finalPay + (finalPay * 0.1).round(),
              'isDeleted': false,
              'createdAt': nowIso,
              'createdAtTs': nowIso,
            };

            final record = await Supabase.instance.client
                .from('receptions')
                .insert(receptionData)
                .select()
                .single();
            final newId = record['id']?.toString() ?? '';

            if (!mounted) return;
            setState(() {
              _selectedIndex = 0;
              _selectedReceptionId = newId;
              _receptionSubScreen = 'edit';
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('견적을 기반으로 프로젝트 최초 계약서가 생성되었습니다!')),
            );
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackspaceRegion(onBack: _back, confirm: _editing, child: _frame());
  }

  Widget _frame() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: Row(
              children: [
                _buildSidebar(),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.all(16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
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

class _ForceConsultation extends StatelessWidget {
  final String mode;
  final VoidCallback? onRegisterTap;
  final void Function(String id)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  final Widget Function()? detailBuilder;
  final Widget Function()? editBuilder;

  const _ForceConsultation({
    required this.mode,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
    this.detailBuilder,
    this.editBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (mode == 'edit' && editBuilder != null) return editBuilder!.call();
    if (mode == 'detail' && detailBuilder != null) return detailBuilder!.call();

    return ConsultationListScreenWeb(
      onRegisterTap: onRegisterTap,
      onEditTap: onEditTap,
      onDetailTap: onDetailTap,
    );
  }
}

class _WebTopBar extends StatelessWidget {
  final String title;
  final String userName;
  final bool isAdmin;
  final Future<void> Function() onHolidaySync;
  final VoidCallback onOpenUsers;
  final VoidCallback onOpenRecycleBin;
  final Future<void> Function() onLogout;

  const _WebTopBar({
    required this.title,
    required this.userName,
    required this.isAdmin,
    required this.onHolidaySync,
    required this.onOpenUsers,
    required this.onOpenRecycleBin,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      color: const Color(0xFF000000),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Positioned(
            right: 0,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)),
                  child: Text(userName, style: const TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onSelected: (value) async {
                    if (value == 10) {
                      await onHolidaySync();
                      return;
                    }

                    if (value == 1) {
                      onOpenUsers();
                    } else if (value == 2) {
                      onOpenRecycleBin();
                    } else if (value == 3) {
                      await onLogout();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 1, child: Text('사용자')),
                    const PopupMenuItem(value: 2, child: Text('휴지통')),
                    if (isAdmin) ...[
                      const PopupMenuItem(value: 10, child: Text('공휴일 동기화')),
                    ],
                    const PopupMenuItem(value: 3, child: Text('로그아웃')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
