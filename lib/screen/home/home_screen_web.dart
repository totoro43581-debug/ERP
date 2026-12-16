import 'package:hoho/widget/backspace_region.dart';
// lib/screen/home/home_screen_web.dart
// ============================================================
// HomeScreenWeb — 수정1차(복구)
// - HomeScreenWeb 클래스 누락 문제 복구(빌드 에러 해결)
// - 통합일정 메뉴 연결(case 4) 포함
// - 기존 상담 강제 경로(_ForceConsultation) 유지
//
// ✅ 수정2차(통합일정 상세 연결)
// - 통합일정(ScheduleScreenWeb)에서 일정 클릭 시 receptionId(docId) 전달
// - HomeScreenWeb이 receptions/docId를 조회하여 data 생성
// - ReceptionDetailScreenWeb(data, onBack...)를 메인 컨텐츠 영역에 렌더링
// - "호출부 시그니처 불일치" 에러 근본 해결
//
// ✅ 경량화1차(이번 수정)
// - 톱니(설정) 메뉴에 "공휴일 동기화" 추가(관리자만 노출)
// - users/{uid}에서 role=='admin' 또는 isAdmin==true로 관리자 판정
// - 클릭 시 HolidaySyncService.syncYear(올해) 실행(로딩+스낵바)
//
// ✅ 수정14차(이번, 접수 탭 본문 흰 화면 해결):
// - _buildReceptionContent() list에서 ReceptionListScreen(구/모바일 클래스) 호출 중
// - Web 전용 UI(WebListScaffold TopBar/테이블)가 렌더링되지 않거나 런타임에서 깨져 본문이 비는 현상 발생
// - 해결: ReceptionListScreenWeb로 고정 호출
//
// ✅ 수정15차(이번, "무조건 보이게" 강제 + 원인 분리):
// - 메인 컨텐츠 카드에서 child 크기를 SizedBox.expand로 강제
// - 카드 내부에 DEBUG 오버레이 라벨을 Stack으로 상시 표시(선택 상태/서브상태 확인)
// - ClipRRect 적용(웹 레이어/오버레이 꼬임 방지)
//
// ✅ 수정16차(이번, 견적 등록 연결):
// - 견적 탭(case 2)에서 onRegisterTap 시 스낵바만 띄우던 흐름 제거
// - HomeScreenWeb 내부에 견적 서브상태(_estimateSubScreen) 추가
// - 견적 리스트(등록 클릭) → EstimateRegisterScreenWeb 폼을 메인 컨텐츠 영역에 렌더링
// - 저장/취소 시 견적 리스트로 복귀
// ============================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SignOutScope;
import 'package:hoho/service/erp_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// 휴지통
import 'package:hoho/screen/common/recycle_bin_screen_web.dart';

// 통합일정
import 'package:hoho/screen/schedule/schedule_screen_web.dart';

// ✅ 공휴일 동기화(무료 플랜용)
import 'package:hoho/service/holiday_sync_service.dart';

// 견적
import 'package:hoho/screen/project/project_list_screen_web.dart';
import 'package:hoho/screen/project/project_detail_screen_web.dart';
import 'package:hoho/screen/estimate/consultation_estimate.dart';
import 'package:hoho/screen/estimate/estimate_form_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_list_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_register_screen_web.dart'; // ✅ 수정16차: 견적 등록 폼

class HomeScreenWeb extends StatefulWidget {
  const HomeScreenWeb({super.key});

  @override
  State<HomeScreenWeb> createState() => _HomeScreenWebState();
}

class _HomeScreenWebState extends State<HomeScreenWeb> {
  // =========================
  // 수정1차/2차 기능 유지 + 코드 경량화
  // - UI/상태 흐름 동일
  // - 중복 setState/중복 분기 최소화
  // =========================

  // 메뉴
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

  int _selectedIndex = 0; // 0=접수, 1=상담, 2=견적, 4=통합일정 ...
  int? _popupIndex; // 98=사용자, 97=휴지통
  String _userName = '사용자';

  // ✅ 경량화1차: 관리자 여부(톱니 메뉴 노출용)
  bool _isAdmin = false;

  // 접수 서브상태
  String _receptionSubScreen = 'list'; // list | register | edit | detail | timeline
  String? _selectedReceptionId;
  Map<String, dynamic>? _selectedReceptionData;

  // 상담 서브상태
  String _consultationSubScreen = 'list'; // list | detail | edit
  String? _selectedConsultationId;
  Map<String, dynamic>? _selectedConsultationData;

  // 사용자 서브상태
  String _userSubScreen = 'list'; // list | edit
  String? _selectedUserId;

  // ✅ 수정2차: 통합일정 서브상태
  String _scheduleSubScreen = 'calendar'; // calendar | detail
  Map<String, dynamic>? _selectedScheduleReceptionData;
  // ✅ 수정3차: 통합일정에서 수정 진입했는지 플래그
  bool _editFromSchedule = false;

  // ✅ 수정16차: 견적 서브상태
  final _estimateKey = GlobalKey<EstimateFormState>();
  void _leaveEstimate(VoidCallback action) {
    final editor = _estimateKey.currentState;
    if (editor == null) {
      action();
    } else {
      editor.requestLeave(action);
    }
  }

  String _estimateSubScreen = 'list'; // list | register | edit
  String? _selectedEstimateId;

  String _projectSubScreen = 'list'; // list | detail
  Map<String, dynamic>? _selectedProjectData;
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadIsAdmin(); // ✅ 경량화1차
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
    } catch (_) {
      // 실패해도 기본값 유지
    }
  }

  // ✅ 경량화1차: 관리자 여부 로드 (요금 없이 config/main/admins/{uid} 존재 여부)
  Future<void> _loadIsAdmin() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final me = await ErpStore.instance.collection('users').doc(user.id).get();
      if(mounted) setState(() => _isAdmin = me.data()?['isAdmin'] == true);
    } catch (_) {
      // 실패 시 false 유지
      if (!mounted) return;
      setState(() => _isAdmin = false);
    }
  }

  String _displayUserName(String v) => v.endsWith('님') ? v : '${v}님';

  // =========================
  // 상단바/메뉴바
  // =========================
  Widget _buildTopBar() {
    return _WebTopBar(
      title: '호호',
      userName: _displayUserName(_userName),
      isAdmin: _isAdmin, // ✅ 경량화1차
      onHolidaySync: _runHolidaySync, // ✅ 경량화1차
      onOpenUsers: () => _leaveEstimate(() => _onPopupTap(98)),
      onOpenRecycleBin: () => _leaveEstimate(() => _onPopupTap(97)),
      onLogout: _logout,
    );
  }

  Widget _buildSidebar(bool isNarrow) {
    return Container(
      width: isNarrow ? 120 : 180,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFDCEEFF))),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (int i = 0; i < _menuItems.length; i++) ...[
            _buildSidebarItem(_menuItems[i], i, isNarrow),
          ],
        ],
      ),
    );
  }

  Widget _buildSidebarItem(String title, int index, bool isNarrow) {
    final isSelected = (_popupIndex == null) && _selectedIndex == index;
    return InkWell(
      onTap: () => _leaveEstimate(() => _onMenuTap(index)),
      child: Container(
        height: isNarrow ? 40 : 46,
        padding: EdgeInsets.symmetric(horizontal: isNarrow ? 10 : 16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFDCEEFF) : Colors.transparent,
          border: isSelected
              ? const Border(left: BorderSide(color: Colors.black, width: 3))
              : null,
        ),
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: isNarrow ? 13 : 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.black : Colors.black87,
          ),
        ),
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
        _onMenuTap(_previousMenus.removeLast(),remember:false);
      }
    });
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

      // 탭 진입 시 초기화(필요한 것만)
      if (index == 0) {
        // 접수
        _receptionSubScreen = 'list';
        _selectedReceptionId = null;
        _selectedReceptionData = null;
      } else if (index == 1) {
        // 상담
        _consultationSubScreen = 'list';
        _selectedConsultationId = null;
        _selectedConsultationData = null;
      } else if (index == 2) {
        // ✅ 수정16차: 견적
        _estimateSubScreen = 'list';
        _selectedEstimateId = null;
      } else if (index == 4) {
        // ✅ 수정2차: 통합일정
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      }
    });
  }

  void _onPopupTap(int index) {
    setState(() {
      if (_selectedIndex >= 0) _beforePopup = _selectedIndex;
      _popupIndex = index;
      _selectedIndex = -1;
    });
  }

  // ✅ 수정2차: 통합일정에서 클릭된 receptionId → doc 조회 → 상세(data) 렌더링
  Future<void> _openScheduleReceptionDetail(String receptionId) async {
    try {
      final doc = await ErpStore.instance.collection('receptions').doc(receptionId).get();
      if (!doc.exists) return;

      final data = doc.data() ?? <String, dynamic>{};
      data['id'] = doc.id; // ✅ 상세/리스트 공통 패턴

      if (!mounted) return;
      setState(() {
        _selectedScheduleReceptionData = data;
        _scheduleSubScreen = 'detail';
      });
    } catch (_) {
      // 조용히 무시(현재 단계)
    }
  }

  // ✅ 경량화1차: 공휴일 동기화 실행(톱니 메뉴에서 호출)
  Future<void> _runHolidaySync() async {
    final now = DateTime.now();
    final years = [now.year, now.year + 1]; // ✅ A안: 올해 + 내년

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

    // 로딩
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
      int totalInserted = 0; // ✅ A안: 합산

      for (final y in years) {
        final inserted = await HolidaySyncService.syncYear(y);
        totalInserted += inserted;
      }

      if (mounted) Navigator.pop(context); // 로딩 닫기
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('완료: ${years[0]}년+${years[1]}년 공휴일 $totalInserted건 저장됨')),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // 로딩 닫기
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동기화 실패: $e')),
        );
      }
    }
  }

  // =========================
  // 메인 컨텐츠 라우팅
  // =========================
  Widget _buildContent() {
    // ===== 팝업: 사용자 =====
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

    // ===== 팝업: 휴지통 =====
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

    // ===== 상담 탭(강제 라우팅 유지) =====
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
            onSubmit: (data) async {
              final status = data['status']?.toString();
              if (status == 'contract' || status == 'construct' || status == 'done') {
                setState(() {
                  _selectedIndex = 3; // Project List (프로젝트 목록)
                  _consultationSubScreen = 'list';
                  _selectedConsultationId = null;
                  _selectedConsultationData = null;
                });
              } else {
                setState(() {
                  _consultationSubScreen = 'list';
                  _selectedConsultationId = null;
                  _selectedConsultationData = null;
                });
              }
            },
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

    // ===== 메인 메뉴 =====
    switch (_selectedIndex) {
      case 0:
        return _buildReceptionContent();

      case 2: // ✅ 견적
        return _buildEstimateContent(); // ✅ 수정16차: 견적 서브 라우팅

      case 3:
        if (_projectSubScreen == 'detail') {
          final data = _selectedProjectData;
          if (data == null) {
            setState(() => _projectSubScreen = 'list');
            return const SizedBox.shrink();
          }
          return ProjectDetailScreenWeb(
            projectData: data,
            onBack: () => setState(() => _projectSubScreen = 'list'),
            onEdit: () {
              final id = _selectedProjectId;
              if (id != null) {
                setState(() {
                  _selectedReceptionId = id;
                  _receptionSubScreen = 'edit';
                  _selectedIndex = 0;
                  _projectSubScreen = 'list';
                });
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
          },
          onEditTap: (id, rowData) {
            setState(() {
              _selectedProjectId = id;
              _selectedProjectData = rowData;
              _projectSubScreen = 'detail';
            });
          },
        );
      case 4:
        if (_scheduleSubScreen == 'detail') {
          final data = _selectedScheduleReceptionData;
          if (data == null) {
            setState(() => _scheduleSubScreen = 'calendar'); // 방어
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
              _editFromSchedule = true; // ✅ 수정2차: 통합일정에서 수정 진입

              _selectedIndex = 0; // 접수 탭
              _popupIndex = null;

              _selectedReceptionId = receptionId;
              _receptionSubScreen = 'edit';

              _scheduleSubScreen = 'calendar';
              _selectedScheduleReceptionData = null;
            });
          },
        );

      default:
        final safe = (_selectedIndex >= 0 && _selectedIndex < _menuItems.length) ? _menuItems[_selectedIndex] : '';
        return Center(child: Text(safe));
    }
  }

  // ===== 접수 컨텐츠 =====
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
              _editFromSchedule = false; // 플래그 OFF
              _selectedIndex = 4; // 통합일정 탭으로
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

  // ===== ✅ 수정16차: 견적 컨텐츠 =====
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

            final receptionData = {
              'customerName': estimateData['customerName'] ?? '',
              'phone1': estimateData['phone1'] ?? estimateData['phone'] ?? '',
              'project': estimateData['estimateTitle'] ?? estimateData['estimateName'] ?? '견적 계약',
              'address1': estimateData['address1'] ?? estimateData['address'] ?? '',
              'address2': estimateData['address2'] ?? '',
              'status': 'contract', // 계약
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
              'createdAt': ErpStore.serverTime,
              'createdAtTs': ErpStore.serverTime,
            };

            final docRef = await ErpStore.instance.collection('receptions').add(receptionData);
            await docRef.update({'id': docRef.id});

            if (!mounted) return;
            setState(() {
              _selectedIndex = 0; // 접수 탭
              _selectedReceptionId = docRef.id;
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
      backgroundColor: const Color(0xFFFFFFFF),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 900;
                final contentPadding = isNarrow ? 4.0 : 12.0;
                return Row(
                  children: [
                    _buildSidebar(isNarrow),
                    Expanded(
                      child: Container(
                        color: const Color(0xFFFFFFFF),
                        padding: EdgeInsets.all(contentPadding),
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
                                  blurRadius: 8,
                                  spreadRadius: 0,
                                  offset: Offset(0, 2),
                                  color: Color(0x10000000),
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 상담 강제 경로 위젯
// ============================================================
class _ForceConsultation extends StatelessWidget {
  final String mode; // 'list' | 'detail' | 'edit'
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

// ============================================================
// 파일 분리 없이(최소 분리), HomeScreenWeb 안에서만 쓰는 내부 위젯
// ============================================================
class _WebTopBar extends StatelessWidget {
  final String title;
  final String userName;
  final bool isAdmin; // ✅ 경량화1차
  final Future<void> Function() onHolidaySync; // ✅ 경량화1차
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


