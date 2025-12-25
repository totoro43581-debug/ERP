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
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 접수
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

class HomeScreenWeb extends StatefulWidget {
  const HomeScreenWeb({super.key});

  @override
  State<HomeScreenWeb> createState() => _HomeScreenWebState();
}

class _HomeScreenWebState extends State<HomeScreenWeb> {
  int _selectedIndex = 0; // 0=접수, 1=상담, 2=견적, 3=프로젝트, 4=통합일정 ...
  int? _popupIndex; // 98=사용자, 97=휴지통
  String _userName = '사용자';

  // 접수 서브상태
  String _receptionSubScreen = 'list';
  String? _selectedReceptionId;
  Map<String, dynamic>? _selectedReceptionData;

  // 상담 서브상태
  String _consultationSubScreen = 'list'; // 'list' | 'detail' | 'edit'
  String? _selectedConsultationId;
  Map<String, dynamic>? _selectedConsultationData;

  // 사용자 서브상태
  String _userSubScreen = 'list';
  String? _selectedUserId;

  // ✅ 수정2차: 통합일정 서브상태
  String _scheduleSubScreen = 'calendar'; // 'calendar' | 'detail'
  String? _selectedScheduleReceptionId;
  Map<String, dynamic>? _selectedScheduleReceptionData;

  final List<String> _menuItems = const [
    '접수',
    '상담',
    '견적',
    '프로젝트',
    '통합일정',
    '업무일지',
    '통계',
    '관리',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final snap = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = snap.data();
      if (data != null && (data['name'] ?? '').toString().isNotEmpty) {
        setState(() => _userName = data['name'].toString());
      } else {
        setState(() => _userName = (user.email ?? '사용자').split('@').first);
      }
    }
  }

  String _displayUserName(String? v) {
    if (v == null || v.isEmpty) return '사용자';
    return v.endsWith('님') ? v : '$v님';
  }

  Widget _buildTopBar() {
    return Container(
      height: 64,
      color: const Color(0xFF2D2B31),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Center(
            child: Text('호호', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          Positioned(
            right: 0,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(20)),
                  child: Text(_displayUserName(_userName), style: const TextStyle(color: Colors.white)),
                ),
                const SizedBox(width: 8),
                _buildPopupMenu(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopupMenu() {
    return PopupMenuButton<int>(
      icon: const Icon(Icons.settings, color: Colors.white),
      onSelected: (value) {
        if (value == 1) {
          _onPopupTap(98); // 사용자
        } else if (value == 2) {
          _onPopupTap(97); // 휴지통
        } else if (value == 3) {
          _logout();
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 1, child: Text('사용자')),
        PopupMenuItem(value: 2, child: Text('휴지통')),
        PopupMenuItem(value: 3, child: Text('로그아웃')),
      ],
    );
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_route');
    await FirebaseAuth.instance.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/');
  }

  Widget _buildMenuBar() {
    return Container(
      height: 52,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black12))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_menuItems.length, (index) {
          final isSelected = _selectedIndex == index && _popupIndex == null;
          return GestureDetector(
            onTap: () => _onMenuTap(index),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _menuItems[index],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.black : Colors.black45,
                    ),
                  ),
                  if (isSelected) Container(margin: const EdgeInsets.only(top: 4), height: 2, width: 20, color: Colors.black),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  void _onMenuTap(int index) {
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
      } else if (index == 4) {
        // ✅ 수정2차: 통합일정 탭 진입 시 초기화
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionId = null;
        _selectedScheduleReceptionData = null;
      }
    });
  }

  void _onPopupTap(int index) {
    setState(() {
      _popupIndex = index;
      _selectedIndex = -1;
    });
  }

  // ✅ 수정2차: 통합일정에서 클릭된 receptionId → doc 조회 → 상세(data) 렌더링
  Future<void> _openScheduleReceptionDetail(String receptionId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('receptions').doc(receptionId).get();
      if (!doc.exists) return;

      final data = doc.data() ?? <String, dynamic>{};

      // ✅ 리스트/상세에서 쓰는 패턴과 동일: data에 id를 포함시켜주는 것이 안전
      data['id'] = doc.id;

      if (!mounted) return;
      setState(() {
        _selectedScheduleReceptionId = receptionId;
        _selectedScheduleReceptionData = data;
        _scheduleSubScreen = 'detail';
      });
    } catch (_) {
      // 필요 시 스낵바 처리 가능(현 단계는 조용히)
    }
  }

  Widget _buildContent() {
    // ===== 상담 탭(강제 라우팅 유지) =====
    if (_popupIndex == null && _selectedIndex == 1) {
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

    // ===== 메인 메뉴 =====
    switch (_selectedIndex) {
      case 0:
        return _buildReceptionContent();

    // ✅ 수정1차: 통합일정 연결
    // ✅ 수정2차: 통합일정 상세 연결 (calendar/detail)
      case 4:
        if (_scheduleSubScreen == 'detail') {
          if (_selectedScheduleReceptionData == null) {
            // 방어 로직
            setState(() => _scheduleSubScreen = 'calendar');
            return const SizedBox.shrink();
          }
          return ReceptionDetailScreenWeb(
            data: _selectedScheduleReceptionData!,
            onBack: () {
              setState(() {
                _scheduleSubScreen = 'calendar';
                _selectedScheduleReceptionId = null;
                _selectedScheduleReceptionData = null;
              });
            },
            onEdit: (id) {
              // 통합일정에서 상세 → 수정까지 연결하고 싶으면 여기에서 접수 edit로 넘기는 방식도 가능
              setState(() {
                _selectedReceptionId = id;
                _receptionSubScreen = 'edit';
                _selectedIndex = 0; // 접수 탭으로 이동
              });
            },
            onTimeline: (detailData) {
              setState(() {
                _selectedReceptionData = detailData;
                _receptionSubScreen = 'timeline';
                _selectedIndex = 0; // 접수 탭으로 이동(타임라인은 접수 흐름)
              });
            },
          );
        }

        // calendar 모드
        return ScheduleScreenWeb(
          // ✅ 수정2차: 일정 클릭 시 docId 전달받기
          onOpenDetail: (receptionId) => _openScheduleReceptionDetail(receptionId),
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
        if (_selectedReceptionId == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionRegisterScreenWeb(
          editingDocId: _selectedReceptionId,
          onCancel: () {
            setState(() {
              _receptionSubScreen = 'list';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
          },
        );
      case 'detail':
        if (_selectedReceptionData == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionDetailScreenWeb(
          data: _selectedReceptionData!,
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
        if (_selectedReceptionData == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionTimelineScreenWeb(
          data: _selectedReceptionData!,
          onBack: () => setState(() => _receptionSubScreen = 'detail'),
          onDetail: () => setState(() => _receptionSubScreen = 'detail'),
        );
      case 'list':
      default:
        return ReceptionListScreen(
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

  @override
  Widget build(BuildContext context) {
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
              child: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(blurRadius: 12, spreadRadius: 0, offset: Offset(0, 4), color: Color(0x14000000)),
                  ],
                  border: const Border.fromBorderSide(BorderSide(color: Color(0xFFE5E7EB))),
                ),
                child: _buildContent(),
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
