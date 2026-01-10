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
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
import 'package:hoho/screen/estimate/estimate_list_screen_web.dart'; // ✅ 수정1차: 견적 리스트

class HomeScreenWeb extends StatefulWidget
{
  const HomeScreenWeb({super.key});

  @override
  State<HomeScreenWeb> createState() => _HomeScreenWebState();
}

class _HomeScreenWebState extends State<HomeScreenWeb>
{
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

  int _selectedIndex = 0; // 0=접수, 1=상담, 4=통합일정 ...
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

  @override
  void initState()
  {
    super.initState();
    _loadUserName();
    _loadIsAdmin(); // ✅ 경량화1차
  }

  Future<void> _loadUserName() async
  {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try
    {
      final snap = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = snap.data();
      if (!mounted) return;

      final name = (data?['name'] ?? '').toString();
      if (name.isNotEmpty)
      {
        setState(() => _userName = name);
      } else
      {
        setState(() => _userName = (user.email ?? '사용자').split('@').first);
      }
    } catch (_)
    {
      // 실패해도 기본값 유지
    }
  }

  // ✅ 경량화1차: 관리자 여부 로드 (요금 없이 config/main/admins/{uid} 존재 여부)
  Future<void> _loadIsAdmin() async
  {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try
    {
      final adminDoc = await FirebaseFirestore.instance
          .collection('config')
          .doc('main')
          .collection('admins')
          .doc(user.uid)
          .get();

      if (!mounted) return;
      setState(() => _isAdmin = adminDoc.exists);
    } catch (_)
    {
      // 실패 시 false 유지
      if (!mounted) return;
      setState(() => _isAdmin = false);
    }
  }

  String _displayUserName(String v) => v.endsWith('님') ? v : '${v}님';

  // =========================
  // 상단바/메뉴바 (경량화: 위젯으로 분리했지만 "파일 분리"는 안 함)
  // =========================
  Widget _buildTopBar()
  {
    return _WebTopBar(
      title: '호호',
      userName: _displayUserName(_userName),
      isAdmin: _isAdmin, // ✅ 경량화1차
      onHolidaySync: _runHolidaySync, // ✅ 경량화1차
      onOpenUsers: () => _onPopupTap(98),
      onOpenRecycleBin: () => _onPopupTap(97),
      onLogout: _logout,
    );
  }

  Widget _buildMenuBar()
  {
    return _WebMenuBar(
      items: _menuItems,
      selectedIndex: (_popupIndex == null) ? _selectedIndex : -1,
      onTap: _onMenuTap,
    );
  }

  Future<void> _logout() async
  {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_route');
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }

  void _onMenuTap(int index)
  {
    setState(()
    {
      _selectedIndex = index;
      _popupIndex = null;

      // 탭 진입 시 초기화(필요한 것만)
      if (index == 0)
      {
        // 접수
        _receptionSubScreen = 'list';
        _selectedReceptionId = null;
        _selectedReceptionData = null;
      } else if (index == 1)
      {
        // 상담
        _consultationSubScreen = 'list';
        _selectedConsultationId = null;
        _selectedConsultationData = null;
      } else if (index == 4)
      {
        // ✅ 수정2차: 통합일정
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      }
    });
  }

  void _onPopupTap(int index)
  {
    setState(()
    {
      _popupIndex = index;
      _selectedIndex = -1;
    });
  }

  // ✅ 수정2차: 통합일정에서 클릭된 receptionId → doc 조회 → 상세(data) 렌더링
  Future<void> _openScheduleReceptionDetail(String receptionId) async
  {
    try
    {
      final doc = await FirebaseFirestore.instance.collection('receptions').doc(receptionId).get();
      if (!doc.exists) return;

      final data = doc.data() ?? <String, dynamic>{};
      data['id'] = doc.id; // ✅ 상세/리스트 공통 패턴

      if (!mounted) return;
      setState(()
      {
        _selectedScheduleReceptionData = data;
        _scheduleSubScreen = 'detail';
      });
    } catch (_)
    {
      // 조용히 무시(현재 단계)
    }
  }

  // ✅ 경량화1차: 공휴일 동기화 실행(톱니 메뉴에서 호출)
  Future<void> _runHolidaySync() async
  {
    final now = DateTime.now();
    final years = [now.year, now.year + 1]; // ✅ A안: 올해 + 내년

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('공휴일 동기화'),
        content: Text('${years[0]}년 + ${years[1]}년 공휴일을 Firestore(holidays)에 저장합니다.\n\n진행하시겠습니까?'),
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

    try
    {
      int totalInserted = 0; // ✅ A안: 합산

      for (final y in years)
      {
        final inserted = await HolidaySyncService.syncYear(y);
        totalInserted += inserted;
      }

      if (mounted) Navigator.pop(context); // 로딩 닫기
      if (mounted)
      {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('완료: ${years[0]}년+${years[1]}년 공휴일 $totalInserted건 저장됨')),
        );
      }
    } catch (e)
    {
      if (mounted) Navigator.pop(context); // 로딩 닫기
      if (mounted)
      {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동기화 실패: $e')),
        );
      }
    }
  }

  // =========================
  // 메인 컨텐츠 라우팅
  // =========================
  Widget _buildContent()
  {
    // ✅ 수정15차(디버그): 콘솔 로그 유지
    // ignore: avoid_print
    print('✅ _buildContent() called: selected=$_selectedIndex, popup=$_popupIndex, reception=$_receptionSubScreen');

    // ✅ 수정23차(디버그): 접수 탭이면 무조건 ReceptionListScreenWeb 강제 렌더링
    // - 여기서도 노란 배너가 안 보이면, import/빌드 반영 문제가 아니라
    //   앱이 다른 엔트리/다른 HomeScreen을 띄우고 있는 상태입니다.
    if (_popupIndex == null && _selectedIndex == 0) {
      // ✅ 수정24차: 접수 화면 강제 렌더링 + 예외 화면 노출(흰 화면 방지)
      return Builder(
        builder: (ctx) {
          try {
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
          } catch (e) {
            return Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Text('❌ ReceptionListScreenWeb 렌더링 중 예외: $e'),
            );
          }
        },
      );
    }

    // ✅ 수정32차: 접수 탭에서는 무조건 접수 리스트 렌더링(메인 컨텐츠 빈 화면 방지)
    if (_selectedIndex == 0 && _popupIndex == null) {
      return _buildReceptionContent();
    }

    // ===== 팝업: 사용자 =====
    if (_popupIndex == 98)
    {
      if (_userSubScreen == 'edit' && _selectedUserId != null)
      {
        return UserEditScreenWeb(
          userId: _selectedUserId!,
          onBack: ()
          {
            setState(()
            {
              _userSubScreen = 'list';
              _selectedUserId = null;
            });
          },
        );
      }
      return UserListScreenWeb(
        onBack: ()
        {
          setState(()
          {
            _popupIndex = null;
            _selectedIndex = 0;
            _receptionSubScreen = 'list';
          });
        },
        onEditTap: (uid)
        {
          setState(()
          {
            _selectedUserId = uid;
            _userSubScreen = 'edit';
          });
        },
      );
    }

    // ===== 팝업: 휴지통 =====
    if (_popupIndex == 97)
    {
      return RecycleBinScreenWeb(
        onBack: ()
        {
          setState(()
          {
            _popupIndex = null;
            _selectedIndex = 0;
          });
        },
      );
    }

    // ===== 상담 탭(강제 라우팅 유지) =====
    if (_selectedIndex == 1)
    {
      return _ForceConsultation(
        mode: _consultationSubScreen,
        onEditTap: (id)
        {
          setState(()
          {
            _selectedConsultationId = id;
            _consultationSubScreen = 'edit';
          });
        },
        onDetailTap: (rowData)
        {
          setState(()
          {
            _selectedConsultationData = rowData;
            _selectedConsultationId = rowData['id']?.toString();
            _consultationSubScreen = 'detail';
          });
        },
        editBuilder: ()
        {
          if (_selectedConsultationId == null)
          {
            setState(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          // ✅ 기존 흐름 유지: 상담 수정은 ReceptionRegisterScreenWeb(editingDocId) 재사용
          return ReceptionRegisterScreenWeb(
            editingDocId: _selectedConsultationId!,
            onCancel: ()
            {
              setState(()
              {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
          );
        },
        detailBuilder: ()
        {
          if (_selectedConsultationData == null)
          {
            setState(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: _selectedConsultationData!,
            onBack: ()
            {
              setState(()
              {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
            onEdit: (id)
            {
              setState(()
              {
                _selectedConsultationId = id;
                _consultationSubScreen = 'edit';
              });
            },
            onTimeline: (_)
            {},
          );
        },
      );
    }

    // ===== 메인 메뉴 =====
    switch (_selectedIndex)
        {
      case 0:
        return _buildReceptionContent();

      case 2: // ✅ 수정1차: 견적
        return EstimateListScreenWeb(
          onRegisterTap: ()
          {
            // 다음 단계에서 견적 등록 화면 연결
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('다음 단계: 견적 등록 화면 연결 예정')),
            );
          },
          onEditTap: (estimateId)
          {
            // 다음 단계에서 견적 수정 화면 연결
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('다음 단계: 견적 수정($estimateId) 화면 연결 예정')),
            );
          },
        );

      case 4:
        if (_scheduleSubScreen == 'detail')
        {
          final data = _selectedScheduleReceptionData;
          if (data == null)
          {
            setState(() => _scheduleSubScreen = 'calendar'); // 방어
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: data,
            onBack: ()
            {
              setState(()
              {
                _scheduleSubScreen = 'calendar';
                _selectedScheduleReceptionData = null;
              });
            },
            onEdit: (id)
            {
              // 통합일정 상세 → 접수 수정 흐름으로 연결(기존 주석 유지)
              setState(()
              {
                _selectedReceptionId = id;
                _receptionSubScreen = 'edit';
                _selectedIndex = 0;
              });
            },
            onTimeline: (detailData)
            {
              setState(()
              {
                _selectedReceptionData = detailData;
                _receptionSubScreen = 'timeline';
                _selectedIndex = 0;
              });
            },
          );
        }

        return ScheduleScreenWeb(
          onOpenDetail: (receptionId) => _openScheduleReceptionDetail(receptionId),
          onOpenEdit: (receptionId)
          {
            setState(()
            {
              _editFromSchedule = true; // ✅ 수정2차: 통합일정에서 수정 진입

              _selectedIndex = 0; // 접수 탭
              _popupIndex = null;

              _selectedReceptionId = receptionId;
              _receptionSubScreen = 'edit';

              // 통합일정 상태는 달력으로 복귀(원하시면 유지도 가능)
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
  Widget _buildReceptionContent()
  {
    switch (_receptionSubScreen)
    {
      case 'register':
        return ReceptionRegisterScreenWeb(
          onCancel: () => setState(() => _receptionSubScreen = 'list'),
        );

      case 'edit':
        final id = _selectedReceptionId;
        if (id == null)
        {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }

        void goBackAfterEdit()
        {
          // ✅ 수정3차: 통합일정에서 들어온 수정이면 통합일정으로 복귀
          if (_editFromSchedule)
          {
            setState(()
            {
              _editFromSchedule = false; // 플래그 OFF
              _selectedIndex = 4; // 통합일정 탭으로
              _scheduleSubScreen = 'calendar';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
            return;
          }

          // ✅ 기존: 접수에서 들어온 수정이면 접수 리스트로 복귀
          setState(()
          {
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
        if (data == null)
        {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionDetailScreenWeb(
          data: data,
          onBack: ()
          {
            setState(()
            {
              _receptionSubScreen = 'list';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
          },
          onEdit: (id)
          {
            setState(()
            {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onTimeline: (detailData)
          {
            setState(()
            {
              _selectedReceptionData = detailData;
              _receptionSubScreen = 'timeline';
            });
          },
        );

      case 'timeline':
        final data = _selectedReceptionData;
        if (data == null)
        {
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
      // ✅ 수정22차: 접수 리스트(Web) 강제 렌더링(배너 확인용)
        return ReceptionListScreenWeb(
          onRegisterTap: () => setState(() => _receptionSubScreen = 'register'),
          onEditTap: (id)
          {
            setState(()
            {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onDetailTap: (rowData)
          {
            setState(()
            {
              _selectedReceptionData = rowData;
              _selectedReceptionId = rowData['id']?.toString();
              _receptionSubScreen = 'detail';
            });
          },
        );
    }
  }

  @override
  Widget build(BuildContext context)
  {
    // ✅ 수정15차: 화면 오버레이 디버그 문자열 (메인 카드에 표기)
    final debugText =
        'DEBUG: selected=$_selectedIndex  popup=${_popupIndex ?? "null"}  '
        'reception=$_receptionSubScreen  schedule=$_scheduleSubScreen  '
        'consult=$_consultationSubScreen';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          _buildTopBar(),
          _buildMenuBar(),
          Expanded(
            child: Container(
              color: const Color(0xFFF5F7FA),
              padding: const EdgeInsets.all(16),
              child: ClipRRect( // ✅ 수정15차: Clip 적용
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
                    border: const Border.fromBorderSide(BorderSide(color: Color(0xFFE5E7EB))),
                  ),
                  child: Stack( // ✅ 수정15차: 오버레이 디버그 라벨
                    children: [
                      // ✅ 수정15차: child 크기 강제 (웹에서 "안 보임" 방지)
                      const SizedBox.expand(
                        child: ColoredBox(color: Colors.transparent),
                      ),
                      Positioned.fill(
                        child: SizedBox.expand(
                          child: _buildContent(),
                        ),
                      ),

                      // ✅ 수정15차: 화면에 “상태가 바뀌는지” 무조건 보이게
                      Positioned(
                        left: 12,
                        top: 12,
                        child: IgnorePointer(
                          ignoring: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.65),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              debugText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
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
    );
  }
}

// ============================================================
// 상담 강제 경로 위젯
// ============================================================
class _ForceConsultation extends StatelessWidget
{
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
  Widget build(BuildContext context)
  {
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
class _WebTopBar extends StatelessWidget
{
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
  Widget build(BuildContext context)
  {
    return Container(
      height: 64,
      color: const Color(0xFF2D2B31),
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
                  decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(20)),
                  child: Text(userName, style: const TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<int>(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onSelected: (value) async
                  {
                    // ✅ 경량화1차: 관리자 전용 공휴일 동기화
                    if (value == 10)
                    {
                      await onHolidaySync();
                      return;
                    }

                    if (value == 1)
                    {
                      onOpenUsers();
                    } else if (value == 2)
                    {
                      onOpenRecycleBin();
                    } else if (value == 3)
                    {
                      await onLogout();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 1, child: Text('사용자')),
                    const PopupMenuItem(value: 2, child: Text('휴지통')),

                    // ✅ 경량화1차: 관리자만 노출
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

class _WebMenuBar extends StatelessWidget
{
  final List<String> items;
  final int selectedIndex;
  final void Function(int index) onTap;

  const _WebMenuBar({
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context)
  {
    return Container(
      height: 52,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black12))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(items.length, (index)
        {
          final isSelected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onTap(index),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    items[index],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.black : Colors.black45,
                    ),
                  ),
                  if (isSelected)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      height: 2,
                      width: 20,
                      color: Colors.black,
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
