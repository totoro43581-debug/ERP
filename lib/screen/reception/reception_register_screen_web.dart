// lib/screen/reception/reception_register_screen_web.dart
// ============================================================================
// ReceptionRegisterScreenWeb — 접수 등록 & 수정(웹 전용)
// - 등록폼에는 '상담 차수' 섹션 미표시
// - 수정폼에는 '상담 차수' 섹션 표시(1차 + 차수 추가 UI)
// - 담당자 드롭다운(상담/계약담당자, 현장 정담당자, 현장 부담당자, 디자이너)은
//   Supabase users 컬렉션 연동. 드롭다운 value = String(id) 로 통일하여
//   재진입(수정 화면) 시 DropdownButton의 value 매칭 에러를 방지.
//
// ✅ 수정1차(신규 공통 분리 적용):
// - _DropdownOverlayRegistry 제거 → OverlayRegistry 사용(공통)
// - _MenuField 제거 → MenuField(공통) 사용
// - _buildPopover/_anchorRect/_removePopover 중복 제거 → AnchoredPopoverController(공통) 사용
// - _showSingleDatePopover 제거 → CalendarSinglePickerPopover(공통) 사용
// - _showDateTimePopover 제거 → CalendarDateTimePickerPopover(공통) 사용
//
// ✅ 수정2차(버그/중복 정리):
// - initState()에서 _loadUserOptions() 중복 호출 2회 → 1회로 정리
// - isConsultTarget: _selectedManagerId(더미) 제거 → _managerId 기준으로 저장(실제 동작)
// - 불필요한 UserOption/_UserDropdown/_DowText 제거(파일 경량화)
// - (중요) build() 내부 child 문법 파손 구간 제거 + 상세 UI는 _form() 내부에서만 처리
//
// ✅ 수정3차(진행상태/상세영역):
// - statusLabel <-> statusCode 매핑 통일
// - “계약/시공중” 일 때만 상세영역 표시 (현재는 TODO 형태의 틀만 제공)
// ============================================================================

import 'dart:convert';
import 'dart:html' as html;

import 'package:hoho/service/erp_store.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

// ✅ 공통 분리 파일들
import 'package:hoho/widget/overlay/overlay_registry.dart';
import 'package:hoho/widget/overlay/anchored_popover.dart';
import 'package:hoho/widget/common/menu_field.dart';
import 'package:hoho/widget/calendar/calendar_utils.dart';
import 'package:hoho/widget/calendar/calendar_single_picker.dart';
import 'package:hoho/widget/calendar/calendar_datetime_picker.dart';
import 'package:hoho/widget/list/web_list_utils.dart';

// ----------------------------------------------------------------------------
// (A) 가벼운 사용자 뷰모델: 드롭다운은 문자열 id만 value로 사용
// ----------------------------------------------------------------------------
class _UserLite {
  final String id;
  final String name;
  final String? email;
  const _UserLite({required this.id, required this.name, this.email});
}

// ----------------------------------------------------------------------------
// (B) 상담 차수(수정폼 전용) 모델
// consultRounds: [{ "dateTime": ISO8601, "method": "전화상담" }, ...]
// ----------------------------------------------------------------------------
class _ConsultRound {
  DateTime date;
  String method;

  _ConsultRound({required this.date, required this.method});

  Map<String, dynamic> toMap() => {
    'dateTime': date.toIso8601String(),
    'method': method,
  };

  static _ConsultRound? fromMap(dynamic raw) {
    if (raw is! Map) return null;
    try {
      final ds = (raw['dateTime'] ?? '').toString();
      final ms = (raw['method'] ?? '').toString();
      if (ds.isEmpty || ms.isEmpty) return null;
      return _ConsultRound(date: DateTime.parse(ds), method: ms);
    } catch (_) {
      return null;
    }
  }
}

class ReceptionRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final void Function(Map<String, dynamic> data)? onSubmit;

  /// 편집할 문서 id (null => 신규 등록)
  final String? editingDocId;

  const ReceptionRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.onSubmit,
    this.editingDocId,
  });

  @override
  State<ReceptionRegisterScreenWeb> createState() => _ReceptionRegisterScreenWebState();
}

class _ReceptionRegisterScreenWebState extends State<ReceptionRegisterScreenWeb> {
  // == 편집 모드 여부
  bool get _isEdit => widget.editingDocId != null;

  // == 카카오 콜백 접근용 별칭
  TextEditingController get _address1Controller => _addr1;
  TextEditingController get _address2Controller => _addr2;
  TextEditingController get _projectNameController => _project;

  // ✅ 수정1차: 공통 오버레이 닫기/팝오버 컨트롤러
  final AnchoredPopoverController _popover = AnchoredPopoverController();
  final CalendarSinglePickerPopover _singlePicker = CalendarSinglePickerPopover();
  final CalendarDateTimePickerPopover _dateTimePicker = CalendarDateTimePickerPopover();

  // ===== 컨트롤러 & 상태 =====
  String? _receptionSource;
  String? _type;
  final TextEditingController _phone1 = TextEditingController();
  final TextEditingController _phone2 = TextEditingController();
  String? _region;
  String? _branch = '미지정';
  final TextEditingController _project = TextEditingController();

  // 주소
  final TextEditingController _addr1 = TextEditingController();
  final TextEditingController _addr2 = TextEditingController();

  // 평수
  final TextEditingController _area = TextEditingController();

  // 공실여부
  String? _emptyStatus;

  // 일정
  DateTimeRange? _constructRange; // 시공예정일(기간)
  DateTime? _moveInDate; // 입주예정일(단일)

  // 상담예약(날짜+시간)
  DateTime? _reservationDate;
  int _reservationHour = 14;
  int _reservationMinute = 30;

  // 상담요청 메모
  final TextEditingController _memo = TextEditingController(
    text: '공실여부:\n\n공실일정:\n\n시공일정:\n\n입주일정:\n\n시공예산:\n',
  );

  // 상담방법/상담자/고객명
  String? _consultMethod;
  final String _firstCounselor = '지영환';
  final TextEditingController _customerName = TextEditingController();
  final TextEditingController _contractNoController = TextEditingController();

  // UI 보조
  bool _saving = false;
  bool _showAddrHint = false;
  bool _loadingEdit = false;

  // 카카오 팝업 메시지 수신
  html.EventListener? _popupListener;

  // 프로젝트명 자동 채우기 추적
  bool _projectUserEdited = false; // 사용자가 직접 수정했는지
  bool _settingProject = false; // 코드가 자동으로 넣는 중인지

  // ===== [수정폼 전용] 상담 차수 상태 =====
  final List<_ConsultRound> _rounds = [];
  final List<GlobalKey> _roundKeys = [];

  void _addRound({_ConsultRound? initial}) {
    setState(() {
      _rounds.add(
        initial ??
            _ConsultRound(
              date: DateTime.now(),
              method: _consultMethods.first,
            ),
      );
      _roundKeys.add(GlobalKey());
    });
  }

  void _removeRound(int i) {
    setState(() {
      if (i >= 0 && i < _rounds.length) {
        _rounds.removeAt(i);
        _roundKeys.removeAt(i);
      }
    });
  }

  // ===== 담당자 드롭다운용 상태 (id만 보관) =====
  List<_UserLite> _userOptions = [];
  Map<String, _UserLite> _userById = {};
  String? _managerId; // 상담/계약담당자
  String? _siteMainId; // 현장 정담당자
  String? _siteSubId; // 현장 부담당자
  String? _designerId; // 디자이너

  // ✅ 진행상태(스크린샷 기준)
  final List<String> _statusLabels = const [
    '접수',
    '상담',
    '계약',
    '시공중',
    '완료',
    '보류',
    '취소',
  ];

  final Map<String, String> _statusToCode = const {
    '접수': 'new',
    '상담': 'consult',
    '계약': 'contract',
    '시공중': 'construct',
    '완료': 'done',
    '보류': 'hold',
    '취소': 'cancel',
  };

  final Map<String, String> _codeToStatus = const {
    'new': '접수',
    'consult': '상담',
    'contract': '계약',
    'construct': '시공중',
    'done': '완료',
    'hold': '보류',
    'cancel': '취소',
  };

  String _statusLabel = '접수';

  // ===================================================================
  // ✅ 수정4차(계약상세): 계약 상세 폼 상태/컨트롤러
  // - 진행상태가 "계약"일 때만 노출
  // ===================================================================

  final NumberFormat _nf = NumberFormat('#,###');

  List<({String id, String title, int total})> _estimateOptions = [];

  Future<void> _loadEstimates() async {
    try {
      final snap = await ErpStore.instance.collection('estimates').get();
      final list = <({String id, String title, int total})>[];
      final currentName = _customerName.text.trim().toLowerCase();
      final currentPhone = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '');

      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['isDeleted'] == true) continue;
        final name = data['customerName']?.toString() ?? '고객미정';
        final phone = (data['phone']?.toString() ?? data['phone1']?.toString() ?? '').replaceAll(RegExp(r'[^0-9]'), '');
        final total = (data['estimateTotal'] as num?)?.toInt() ?? 0;

        bool matches = true;
        if (currentName.isNotEmpty || currentPhone.isNotEmpty) {
          bool nameMatch = currentName.isNotEmpty && name.toLowerCase().contains(currentName);
          bool phoneMatch = currentPhone.isNotEmpty && phone.contains(currentPhone);
          matches = nameMatch || phoneMatch;
        }

        if (matches) {
          final createdAt = WebListUtils.formatCreatedAt(data);
          final title = '[$name / ${_nf.format(total)}원 / $createdAt]';
          list.add((id: doc.id, title: title, total: total));
        }
      }
      if (mounted) {
        setState(() {
          _estimateOptions = list;
        });
      }
    } catch (_) {}
  }

  void _applyEstimateById(String? estId) {
    if (estId == null || estId.isEmpty) return;
    final match = _estimateOptions.where((e) => e.id == estId).firstOrNull;
    if (match != null && _autoCalc) {
      final total = match.total;
      final supply = (total / 1.1).round();
      final vat = total - supply;
      _setMoney(_totalSupply, supply);
      _setMoney(_totalVat, vat);
      _setMoney(_totalSum, total);

      final deposit = (total * 0.10).round();
      final start = (total * 0.30).round();
      final mid1 = (total * 0.40).round();
      final mid2 = 0;
      final finalPay = total - (deposit + start + mid1 + mid2);

      _setMoney(_depositSupply, (deposit / 1.1).round());
      _setMoney(_depositVat, deposit - (deposit / 1.1).round());
      _setMoney(_depositSum, deposit);

      _setMoney(_startSupply, (start / 1.1).round());
      _setMoney(_startVat, start - (start / 1.1).round());
      _setMoney(_startSum, start);

      _setMoney(_mid1Supply, (mid1 / 1.1).round());
      _setMoney(_mid1Vat, mid1 - (mid1 / 1.1).round());
      _setMoney(_mid1Sum, mid1);

      _setMoney(_mid2Supply, 0);
      _setMoney(_mid2Vat, 0);
      _setMoney(_mid2Sum, 0);

      _setMoney(_finalSupply, (finalPay / 1.1).round());
      _setMoney(_finalVat, finalPay - (finalPay / 1.1).round());
      _setMoney(_finalSum, finalPay);
    }
  }

  DateTime? _contractDate;              // 계약일자
  String? _contractEstimate;            // 계약 견적서(문자열/ID)

  String _siteFinalEstimatePublic = '불가능'; // 사이트 최종견적서 공개여부: 공개가능/불가능
  String _sitePhotoPublic = '불가능';         // 사이트 사진 공개여부: 공개가능/불가능
  bool _autoCalc = true;                      // 자동계산

  // 금액 입력(공급가/부가세/합계)
  final TextEditingController _totalSupply = TextEditingController();
  final TextEditingController _totalVat = TextEditingController();
  final TextEditingController _totalSum = TextEditingController();

  // 계약금
  final TextEditingController _depositSupply = TextEditingController();
  final TextEditingController _depositVat = TextEditingController();
  final TextEditingController _depositSum = TextEditingController();
  DateTime? _depositDate;
  bool _depositChecked = false;

  // 시작금
  final TextEditingController _startSupply = TextEditingController();
  final TextEditingController _startVat = TextEditingController();
  final TextEditingController _startSum = TextEditingController();
  DateTime? _startDate;
  bool _startChecked = false;

  // 중도금1차
  final TextEditingController _mid1Supply = TextEditingController();
  final TextEditingController _mid1Vat = TextEditingController();
  final TextEditingController _mid1Sum = TextEditingController();
  DateTime? _mid1Date;
  bool _mid1Checked = false;

  // 중도금2차
  final TextEditingController _mid2Supply = TextEditingController();
  final TextEditingController _mid2Vat = TextEditingController();
  final TextEditingController _mid2Sum = TextEditingController();
  DateTime? _mid2Date;
  bool _mid2Checked = false;

  // 막대금
  final TextEditingController _finalSupply = TextEditingController();
  final TextEditingController _finalVat = TextEditingController();
  final TextEditingController _finalSum = TextEditingController();
  DateTime? _finalDate;
  bool _finalChecked = false;

  // 계약상세 날짜 앵커키(팝오버 위치)
  final GlobalKey _keyContractDate = GlobalKey();
  final GlobalKey _keyDepositDate = GlobalKey();
  final GlobalKey _keyStartDate = GlobalKey();
  final GlobalKey _keyMid1Date = GlobalKey();
  final GlobalKey _keyMid2Date = GlobalKey();
  final GlobalKey _keyFinalDate = GlobalKey();


  // ---- 앵커 키(팝오버 위치) ----
  final GlobalKey _keyConstruct = GlobalKey();
  final GlobalKey _keyMoveIn = GlobalKey();
  final GlobalKey _keyReserve = GlobalKey();

  // ===== 라이프사이클 =====
  @override
  void initState() {
    super.initState();

    _phone1.addListener(() => _applyPhoneMask(_phone1));
    _phone2.addListener(() => _applyPhoneMask(_phone2));

    if (kIsWeb) {
      _popupListener = (html.Event e) {
        try {
          final me = e as html.MessageEvent;
          if (me.data is String) {
            final obj = jsonDecode(me.data as String);
            if (obj is Map &&
                (obj['type'] == 'kakao-postcode-result' || obj['type'] == 'postcode_result')) {
              final address = (obj['address'] ?? '') as String;
              final building = (obj['buildingName'] ?? '') as String;

              final combined = building.isNotEmpty ? '$address ($building)' : address;
              _address1Controller.text = combined;

              // 프로젝트명 자동 채우기 (빌딩명)
              final current = _projectNameController.text.trim();
              final canOverwrite = !_projectUserEdited || current.isEmpty;

              if (building.isNotEmpty && canOverwrite) {
                _settingProject = true;
                _projectNameController.text = building;
                _settingProject = false;
              }

              setState(() => _showAddrHint = false);
            }
          }
        } catch (_) {}
      };
      html.window.addEventListener('message', _popupListener);
    }

    // ✅ 사용자 목록 로딩 1회
    _loadUserOptions();
    _loadEstimates().then((_) {
      if (_contractEstimate != null) {
        _applyEstimateById(_contractEstimate);
      }
    });
    _customerName.addListener(_loadEstimates);
    _phone1.addListener(_loadEstimates);
    _phone1.addListener(_loadEstimates);

    // 수정 모드면 기존 데이터 로드
    if (_isEdit) _loadEditDocument();
  }

  @override
  void dispose() {
    // ✅ 공통 오버레이 닫기
    OverlayRegistry.closeAll();
    _popover.close();
    _singlePicker.close();
    _dateTimePicker.close();

    if (_popupListener != null) {
      html.window.removeEventListener('message', _popupListener);
      _popupListener = null;
    }

    _phone1.dispose();
    _phone2.dispose();
    _project.dispose();
    _addr1.dispose();
    _addr2.dispose();
    _area.dispose();
    _memo.dispose();
    _customerName.dispose();
    _contractNoController.dispose();

    // ✅ 수정4차(계약상세) 컨트롤러 dispose
    _totalSupply.dispose();
    _totalVat.dispose();
    _totalSum.dispose();

    _depositSupply.dispose();
    _depositVat.dispose();
    _depositSum.dispose();

    _startSupply.dispose();
    _startVat.dispose();
    _startSum.dispose();

    _mid1Supply.dispose();
    _mid1Vat.dispose();
    _mid1Sum.dispose();

    _mid2Supply.dispose();
    _mid2Vat.dispose();
    _mid2Sum.dispose();

    _finalSupply.dispose();
    _finalVat.dispose();
    _finalSum.dispose();


    super.dispose();
  }

  // ===== 유틸 =====
  void _applyPhoneMask(TextEditingController c) {
    final d = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    String f;

    if (d.startsWith('02')) {
      if (d.length <= 2) {
        f = d;
      } else if (d.length <= 5) {
        f = '${d.substring(0, 2)}-${d.substring(2)}';
      } else if (d.length <= 9) {
        f = '${d.substring(0, 2)}-${d.substring(2, 5)}-${d.substring(5)}';
      } else {
        f = '${d.substring(0, 2)}-${d.substring(2, 6)}-${d.substring(6, 10)}';
      }
    } else {
      if (d.length <= 3) {
        f = d;
      } else if (d.length <= 7) {
        f = '${d.substring(0, 3)}-${d.substring(3)}';
      } else if (d.length <= 11) {
        f = '${d.substring(0, 3)}-${d.substring(3, 7)}-${d.substring(7)}';
      } else {
        f = '${d.substring(0, 3)}-${d.substring(3, 7)}-${d.substring(7, 11)}';
      }
    }

    if (c.text != f) {
      c.value = TextEditingValue(
        text: f,
        selection: TextSelection.collapsed(offset: f.length),
      );
      setState(() {});
    }
  }

  void _openKakaoPopup() {
    if (!kIsWeb) return;
    setState(() => _showAddrHint = true);
    html.window.open(
      '/kakao_postcode.html?v=2',
      'kakao_postcode',
      'width=520,height=640,menubar=no,toolbar=no,location=no,status=no',
    );
  }

  Future<void> _loadUserOptions() async {
    try {
      final qs = await ErpStore.instance
          .collection('users')
      // 운영 전환 시 A안(권장): .where('isActive', isEqualTo: true)
          .get();

      final list = <_UserLite>[];
      for (final d in qs.docs) {
        final data = d.data();
        final name = (data['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        list.add(
          _UserLite(
            id: d.id,
            name: name,
            email: (data['email'] ?? '').toString(),
          ),
        );
      }

      final dedup = {for (final u in list) u.id: u}.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _userOptions = dedup;
        _userById = {for (final u in dedup) u.id: u};

        if (_managerId != null && !_userById.containsKey(_managerId!)) _managerId = null;
        if (_siteMainId != null && !_userById.containsKey(_siteMainId!)) _siteMainId = null;
        if (_siteSubId != null && !_userById.containsKey(_siteSubId!)) _siteSubId = null;
        if (_designerId != null && !_userById.containsKey(_designerId!)) _designerId = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('사용자 목록 불러오기 실패: $e')),
      );
    }
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('입력 안내'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('확인')),
        ],
      ),
    );
  }

  // ===== 검증 =====
  bool get _valid {
    final phoneOk = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9;

    // 수정 시 담당자가 입력되어 있는 경우에만 사용자 존재 여부 확인 (필수 아님)
    if (_isEdit && _managerId != null && _managerId!.trim().isNotEmpty && !_userById.containsKey(_managerId)) return false;

    return (_receptionSource != null) &&
        (_type != null) &&
        phoneOk &&
        (_region != null) &&
        (_branch != null) &&
        _projectNameController.text.trim().isNotEmpty &&
        _address1Controller.text.trim().isNotEmpty &&
        _address2Controller.text.trim().isNotEmpty &&
        _area.text.trim().isNotEmpty &&
        (_emptyStatus != null) &&
        (_consultMethod != null) &&
        (_reservationDate != null) &&
        _memo.text.trim().isNotEmpty &&
        _customerName.text.trim().isNotEmpty &&
        (_siteMainId != null && _siteMainId!.trim().isNotEmpty);
  }

  // ===== 저장 =====
  Future<void> _submit() async {
    final nameOk = _customerName.text.trim().isNotEmpty;
    final phoneOk = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9;
    final projOk = _projectNameController.text.trim().isNotEmpty;
    final addrOk = _address1Controller.text.trim().isNotEmpty;
    final areaOk = _area.text.trim().isNotEmpty;
    final managerOk = _siteMainId != null && _siteMainId!.trim().isNotEmpty;
    final sourceOk = _receptionSource != null;
    final typeOk = _type != null;
    final regionOk = _region != null;
    final branchOk = _branch != null;
    final emptyOk = _emptyStatus != null;
    final methodOk = _consultMethod != null;
    final reserveOk = _reservationDate != null;

    if (!nameOk || !phoneOk || !projOk || !addrOk || !areaOk || !managerOk || !sourceOk || !typeOk || !regionOk || !branchOk || !emptyOk || !methodOk || !reserveOk) {
      List<String> missing = [];
      if (!sourceOk) missing.add('접수경로');
      if (!typeOk) missing.add('유형');
      if (!nameOk) missing.add('고객명');
      if (!phoneOk) missing.add('고객연락처 (최소 9자리 이상)');
      if (!regionOk) missing.add('간편지역');
      if (!branchOk) missing.add('지점');
      if (!projOk) missing.add('프로젝트명');
      if (!addrOk) missing.add('주소');
      if (!areaOk) missing.add('면적');
      if (!emptyOk) missing.add('공실여부');
      if (!methodOk) missing.add('상담방법');
      if (!reserveOk) missing.add('상담예약일');
      if (!managerOk) missing.add('현장 정담당자');

      _showError('필수 입력 항목이 누락되었거나 올바르지 않습니다.\n\n[누락/확인 필요 항목]\n- ${missing.join('\n- ')}');
      return;
    }

    if (!_valid) {
      _showError('입력 내용을 다시 확인해 주세요.');
      return;
    }

    setState(() => _saving = true);

    final reservation = DateTime(
      _reservationDate!.year,
      _reservationDate!.month,
      _reservationDate!.day,
      _reservationHour,
      _reservationMinute,
    );

    final map = <String, dynamic>{
      'receptionSource': _receptionSource,
      'type': _type,
      'phone1': _phone1.text,
      'phone2': _phone2.text,
      'region': _region,
      'branch': _branch,
      'project': _projectNameController.text.trim(),
      'address1': _address1Controller.text.trim(),
      'address2': _address2Controller.text.trim(),
      'area': _area.text.trim(),
      'emptyStatus': _emptyStatus,

      // 일정
      'constructStart': _constructRange?.start.toIso8601String(),
      'constructEnd': _constructRange?.end.toIso8601String(),
      'moveInDate': _moveInDate?.toIso8601String(),

      // 상담 예약
      'reservationDateTime': reservation.toIso8601String(),
      'consultMethod': _consultMethod,

      'memo': _memo.text.trim(),
      'firstCounselor': _firstCounselor,
      'customerName': _customerName.text.trim(),
      'contractNo': _contractNoController.text.trim(),

      // 담당자 저장 (id + name 복제 저장)
      'managerId': _managerId,
      'managerName': _userById[_managerId]?.name,
      'siteMainId': _siteMainId,
      'siteMainName': _userById[_siteMainId]?.name,
      'siteSubId': _siteSubId,
      'siteSubName': _userById[_siteSubId]?.name,
      'designerId': _designerId,
      'designerName': _userById[_designerId]?.name,

      // 삭제기능(소프트삭제)
      'isDeleted': false,
      'deletedAt': null,

      // ✅ 상담 대상으로 볼지 여부(실동작 기준)
      'isConsultTarget': _managerId != null && _managerId!.isNotEmpty,

      // ✅ 진행상태 저장
      'status': _statusToCode[_statusLabel] ?? 'new',

      // ✅ 수정4차(계약상세) 저장
      'contractDate': _contractDate?.toIso8601String(),
      'contractEstimate': _contractEstimate,
      'siteFinalEstimatePublic': _siteFinalEstimatePublic,
      'sitePhotoPublic': _sitePhotoPublic,
      'autoCalc': _autoCalc,

      'payTotalSupply': _moneyToInt(_totalSupply),
      'payTotalVat': _moneyToInt(_totalVat),
      'payTotalSum': _moneyToInt(_totalSum),

      'payDepositSupply': _moneyToInt(_depositSupply),
      'payDepositVat': _moneyToInt(_depositVat),
      'payDepositSum': _moneyToInt(_depositSum),
      'payDepositDate': _depositDate?.toIso8601String(),
      'payDepositChecked': _depositChecked,

      'payStartSupply': _moneyToInt(_startSupply),
      'payStartVat': _moneyToInt(_startVat),
      'payStartSum': _moneyToInt(_startSum),
      'payStartDate': _startDate?.toIso8601String(),
      'payStartChecked': _startChecked,

      'payMid1Supply': _moneyToInt(_mid1Supply),
      'payMid1Vat': _moneyToInt(_mid1Vat),
      'payMid1Sum': _moneyToInt(_mid1Sum),
      'payMid1Date': _mid1Date?.toIso8601String(),
      'payMid1Checked': _mid1Checked,

      'payMid2Supply': _moneyToInt(_mid2Supply),
      'payMid2Vat': _moneyToInt(_mid2Vat),
      'payMid2Sum': _moneyToInt(_mid2Sum),
      'payMid2Date': _mid2Date?.toIso8601String(),
      'payMid2Checked': _mid2Checked,

      'payFinalSupply': _moneyToInt(_finalSupply),
      'payFinalVat': _moneyToInt(_finalVat),
      'payFinalSum': _moneyToInt(_finalSum),
      'payFinalDate': _finalDate?.toIso8601String(),
      'payFinalChecked': _finalChecked,

      // (수정폼 전용) 상담 차수
      if (_isEdit) 'consultRounds': _rounds.map((r) => r.toMap()).toList(),
    };

    try {
      if (_isEdit) {
        await ErpStore.instance.collection('receptions').doc(widget.editingDocId!).update({
          ...map,
          'updatedAt': ErpStore.serverTime,
        });

        if (widget.onSubmit != null) {
          await Future.sync(() => widget.onSubmit!({...map, 'id': widget.editingDocId}));
        }
      } else {
        final docRef = await ErpStore.instance.collection('receptions').add({
          ...map,
          'createdAtTs': ErpStore.serverTime,
          'createdAt': ErpStore.serverTime,
          'createdAtIso': DateTime.now().toIso8601String(),
        });

        await docRef.update({'id': docRef.id});
        if (widget.onSubmit != null) {
          await Future.sync(() => widget.onSubmit!({...map, 'id': docRef.id}));
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? '수정 완료' : '접수등록 완료')),
      );
      widget.onCancel();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
      setState(() => _saving = false);
    }
  }

  Future<void> _loadEditDocument() async {
    setState(() => _loadingEdit = true);
    try {
      final snap =
      await ErpStore.instance.collection('receptions').doc(widget.editingDocId!).get();

      if (!snap.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('문서를 찾을 수 없습니다.')),
          );
          widget.onCancel();
        }
        return;
      }

      final d = snap.data()!;

      // ✅ 진행상태 로드
      final code = (d['status'] ?? 'new').toString();
      _statusLabel = _codeToStatus[code] ?? '접수';

      // ===== 텍스트/선택 값 =====
      _receptionSource = d['receptionSource'];
      _type = d['type'];
      _phone1.text = (d['phone1'] ?? '').toString();
      _phone2.text = (d['phone2'] ?? '').toString();
      _region = d['region'];
      _branch = d['branch'];
      _project.text = (d['project'] ?? '').toString();
      _addr1.text = (d['address1'] ?? '').toString();
      _addr2.text = (d['address2'] ?? '').toString();
      _area.text = (d['area'] ?? '').toString();
      _emptyStatus = d['emptyStatus'];
      _consultMethod = d['consultMethod'];
      _memo.text = (d['memo'] ?? '').toString();
      _customerName.text = (d['customerName'] ?? '').toString();
      _contractNoController.text = (d['contractNo'] ?? '').toString();

      DateTime? _parseIso(dynamic v) {
        if (v == null) return null;
        try {
          return DateTime.parse(v.toString());
        } catch (_) {
          return null;
        }
      }

      // ===== 일정 =====
      final cs = _parseIso(d['constructStart']);
      final ce = _parseIso(d['constructEnd']);
      if (cs != null && ce != null) {
        _constructRange = DateTimeRange(
          start: DateTime(cs.year, cs.month, cs.day),
          end: DateTime(ce.year, ce.month, ce.day),
        );
      }

      final md = _parseIso(d['moveInDate']);
      if (md != null) {
        _moveInDate = DateTime(md.year, md.month, md.day);
      }

      final rdt = _parseIso(d['reservationDateTime']);
      if (rdt != null) {
        _reservationDate = DateTime(rdt.year, rdt.month, rdt.day);
        _reservationHour = rdt.hour;
        _reservationMinute = rdt.minute;
      }

      // ===== 담당자 id =====
      _managerId = d['managerId']?.toString();
      _siteMainId = d['siteMainId']?.toString();
      _siteSubId = d['siteSubId']?.toString();
      _designerId = d['designerId']?.toString();

      // ✅ 수정4차(계약상세) 로드
      DateTime? _parseIso2(dynamic v) {
        if (v == null) return null;
        try { return DateTime.parse(v.toString()); } catch (_) { return null; }
      }

      _contractDate = _parseIso2(d['contractDate']);
      _contractEstimate = d['contractEstimate']?.toString();

      _siteFinalEstimatePublic = (d['siteFinalEstimatePublic'] ?? '불가능').toString();
      _sitePhotoPublic = (d['sitePhotoPublic'] ?? '불가능').toString();
      _autoCalc = (d['autoCalc'] ?? true) == true;

      _setMoney(_totalSupply, (d['payTotalSupply'] ?? 0) as int);
      _setMoney(_totalVat, (d['payTotalVat'] ?? 0) as int);
      _setMoney(_totalSum, (d['payTotalSum'] ?? 0) as int);

      _setMoney(_depositSupply, (d['payDepositSupply'] ?? 0) as int);
      _setMoney(_depositVat, (d['payDepositVat'] ?? 0) as int);
      _setMoney(_depositSum, (d['payDepositSum'] ?? 0) as int);
      _depositDate = _parseIso2(d['payDepositDate']);
      _depositChecked = (d['payDepositChecked'] ?? false) == true;

      _setMoney(_startSupply, (d['payStartSupply'] ?? 0) as int);
      _setMoney(_startVat, (d['payStartVat'] ?? 0) as int);
      _setMoney(_startSum, (d['payStartSum'] ?? 0) as int);
      _startDate = _parseIso2(d['payStartDate']);
      _startChecked = (d['payStartChecked'] ?? false) == true;

      _setMoney(_mid1Supply, (d['payMid1Supply'] ?? 0) as int);
      _setMoney(_mid1Vat, (d['payMid1Vat'] ?? 0) as int);
      _setMoney(_mid1Sum, (d['payMid1Sum'] ?? 0) as int);
      _mid1Date = _parseIso2(d['payMid1Date']);
      _mid1Checked = (d['payMid1Checked'] ?? false) == true;

      _setMoney(_mid2Supply, (d['payMid2Supply'] ?? 0) as int);
      _setMoney(_mid2Vat, (d['payMid2Vat'] ?? 0) as int);
      _setMoney(_mid2Sum, (d['payMid2Sum'] ?? 0) as int);
      _mid2Date = _parseIso2(d['payMid2Date']);
      _mid2Checked = (d['payMid2Checked'] ?? false) == true;

      _setMoney(_finalSupply, (d['payFinalSupply'] ?? 0) as int);
      _setMoney(_finalVat, (d['payFinalVat'] ?? 0) as int);
      _setMoney(_finalSum, (d['payFinalSum'] ?? 0) as int);
      _finalDate = _parseIso2(d['payFinalDate']);
      _finalChecked = (d['payFinalChecked'] ?? false) == true;

      // 자동계산 켜져 있으면 한번 정합
      if (_autoCalc) {
        _recalcAll();
      }


      // ===== 상담 차수 =====
      _rounds.clear();
      _roundKeys.clear();
      if (d['consultRounds'] is List) {
        for (final item in (d['consultRounds'] as List)) {
          final r = _ConsultRound.fromMap(item);
          if (r != null) {
            _rounds.add(r);
            _roundKeys.add(GlobalKey());
          }
        }
      }
      if (_rounds.isEmpty) {
        _addRound(); // 기본 1차
      }

      if (mounted) setState(() => _loadingEdit = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingEdit = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('불러오기 실패: $e')));
      widget.onCancel();
    }
  }

  // ===================================================================
  // UI
  // ===================================================================
  @override
  Widget build(BuildContext context) {
    if (_isEdit && _loadingEdit) {
      return const Center(child: CircularProgressIndicator());
    }

    final dark = Theme.of(context).brightness == Brightness.dark;
    final labelStyle = TextStyle(
      fontWeight: FontWeight.w600,
      color: dark ? const Color(0xFFDCEEFF) : Colors.black,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Card(
            margin: EdgeInsets.zero,
            color: dark ? const Color(0xFF000000) : Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: dark ? const Color(0xFF000000) : const Color(0xFFDCEEFF),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _form(labelStyle), // ✅ build에서는 _form만 렌더링 (문법 파손 방지)
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(TextStyle labelStyle) {
    // ✅ 수정1차: 계약/시공중/완료에서는 "접수유형/상담차수" 숨김
    final bool _hideMeetingSection =
        _isEdit && (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ✅ 진행상태(수정모드에서만) - 접수유형 위로
        if (_isEdit) ...[
          _row(
            '진행상태',
            labelStyle,
            child: Wrap(
              spacing: 14,
              runSpacing: 10,
              children: _statusLabels.map((label) {
                final selected = _statusLabel == label;
                return InkWell(
                  onTap: () => setState(() => _statusLabel = label),
                  borderRadius: BorderRadius.circular(999),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: selected ? Colors.black : Colors.black45,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.black : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          _divider(),
        ],

        // ✅ 진행상태 “계약/시공중”일 때만 상세영역 표시
        if (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료') ...[
          _buildDetailByStatus(labelStyle),
          _divider(),
        ],

        // ✅ 수정1차: 접수유형은 계약/시공중/완료에서는 미노출
        if (!_hideMeetingSection) ...[
          _row(
            '접수유형',
            labelStyle,
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: _receptionSources
                  .map(
                    (e) => _radioChip(
                  groupValue: _receptionSource,
                  value: e,
                  onChanged: (v) => setState(() => _receptionSource = v),
                  label: e,
                ),
              )
                  .toList(),
            ),
          ),
          _divider(),
        ],


        // (수정폼 전용) 상담 차수 섹션
        if (_isEdit && !(_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료')) ...[
          _row(
            '상담 차수',
            labelStyle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1차(기존 예약일시 + 상담방법 묶음)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      width: 40,
                      child: Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          '1차',
                          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _dateFieldAnchor(
                            anchorKey: _keyReserve,
                            text: _reservationDate == null
                                ? ''
                                : '${DateFormat('yyyy-MM-dd').format(_reservationDate!)} '
                                '${CalendarUtils.two(_reservationHour)}:${CalendarUtils.two(_reservationMinute)}',
                            hint: '상담일시 선택',
                            onTap: () => _openDateTimePicker(
                              anchorKey: _keyReserve,
                              initialDate: _reservationDate,
                              initialHour: _reservationHour,
                              initialMinute: _reservationMinute,
                              onPicked: (d, h, m) {
                                setState(() {
                                  _reservationDate = d;
                                  _reservationHour = h;
                                  _reservationMinute = m;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 32,
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _reservationDate = null;
                                  _reservationHour = 14;
                                  _reservationMinute = 30;
                                });
                              },
                              child: const Text('초기화', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _menuField<String>(
                        label: '상담방법',
                        value: _consultMethod ?? _consultMethods.first,
                        items: _consultMethods,
                        toText: (v) => v,
                        onSelected: (v) => setState(() => _consultMethod = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // (추가 차수 리스트)
                ...List.generate(_rounds.length, (i) {
                  final r = _rounds[i];
                  final key = _roundKeys[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFDCEEFF)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${i + 2}차',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: _dateFieldAnchor(
                            anchorKey: key,
                            text: DateFormat('yyyy-MM-dd HH:mm').format(r.date),
                            hint: '날짜/시간',
                            onTap: () => _openDateTimePicker(
                              anchorKey: key,
                              initialDate: DateTime(r.date.year, r.date.month, r.date.day),
                              initialHour: r.date.hour,
                              initialMinute: r.date.minute,
                              onPicked: (d, h, m) {
                                setState(() {
                                  r.date = DateTime(d.year, d.month, d.day, h, m);
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: _menuField<String>(
                            label: '상담방법',
                            value: r.method,
                            items: _consultMethods,
                            toText: (v) => v,
                            onSelected: (v) => setState(() => r.method = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: '삭제',
                          onPressed: () => _removeRound(i),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  );
                }),

                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _addRound,
                    icon: const Icon(Icons.add),
                    label: const Text('차수 추가'),
                  ),
                ),
              ],
            ),
          ),
          _divider(),
        ],

        // === 담당자 4개 드롭다운 (수정 모드에서만 노출) ===
        if (_isEdit) ...[
          _row(
            '상담/계약담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _managerId,
              requiredManager: false,
              onChanged: (v) {
                _managerId = v;
                if (v != null && v.trim().isNotEmpty) {
                  _statusLabel = '상담';
                } else {
                  _statusLabel = '접수';
                }
              },
            ),
          ),
          _divider(),
          _row(
            '현장 정담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _siteMainId,
              onChanged: (v) => _siteMainId = v,
            ),
          ),
          _divider(),
          _row(
            '현장 부담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _siteSubId,
              onChanged: (v) => _siteSubId = v,
            ),
          ),
          _divider(),
          _row(
            '디자이너',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _designerId,
              onChanged: (v) => _designerId = v,
            ),
          ),
          _divider(),
          if (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료') ...[
            _row(
              '계약번호',
              labelStyle,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _contractNoController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        hintText: '계약번호 입력 (예: a26-196)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '계약번호 검색',
                    onPressed: () {
                      // 검색 또는 조회
                    },
                    icon: const Icon(Icons.search, size: 20),
                  ),
                ],
              ),
            ),
            _divider(),
          ],
        ],

        // 유형
        _row(
          '유형',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _types
                .map(
                  (e) => _radioChip(
                groupValue: _type,
                value: e,
                onChanged: (v) => setState(() => _type = v),
                label: e,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 고객연락처
        _row(
          '고객연락처',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _tf(
                  _phone1,
                  hint: '고객연락처(000-0000-0000)',
                  inputType: TextInputType.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _tf(
                  _phone2,
                  hint: '부연락처(000-0000-0000)',
                  inputType: TextInputType.phone,
                ),
              ),
            ],
          ),
        ),
        _divider(),

        // 고객명
        _row(
          '고객명',
          labelStyle,
          child: _tf(_customerName, hint: '고객명'),
        ),
        _divider(),

        // 간편지역
        _row(
          '간편지역',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _regions
                .map(
                  (e) => _radioChip(
                groupValue: _region,
                value: e,
                onChanged: (v) => setState(() => _region = v),
                label: e,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 지점
        _row(
          '지점',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _branches
                .map(
                  (e) => _radioChip(
                groupValue: _branch,
                value: e,
                onChanged: (v) => setState(() => _branch = v),
                label: e,
                selectedColor: Colors.black,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 프로젝트명
        _row(
          '프로젝트명',
          labelStyle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _openKakaoPopup,
                behavior: HitTestBehavior.opaque,
                child: AbsorbPointer(
                  absorbing: false,
                  child: _tf(
                    _projectNameController,
                    hint: '아파트명/빌딩-상가명/동',
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '- 아파트 동/호수 및 번지 정보를 입력하지 마세요!!',
                style: TextStyle(color: Colors.black, fontSize: 12),
              ),
            ],
          ),
        ),
        _divider(),

        // 주소
        _row(
          '주소',
          labelStyle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('reception-address'),
                      controller: _address1Controller,
                      readOnly: true,
                      enableInteractiveSelection: true,
                      mouseCursor: SystemMouseCursors.text,
                      decoration: _decoration(hintText: '주소1 (자동: 도로명주소 (빌딩명))'),
                      onTap: () {
                        if (_address1Controller.text.isEmpty) _openKakaoPopup();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: OutlinedButton(
                      onPressed: _openKakaoPopup,
                      child: const Text('주소검색'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _tf(
                _address2Controller,
                hint: '주소2 (상세주소: 동/호, 번지 등 직접 입력)',
              ),
              const SizedBox(height: 6),
              Text(
                '- 상세주소에 동/호수 및 번지를 입력하세요.',
                style: TextStyle(color: Colors.black, fontSize: 12),
              ),
              if (_showAddrHint)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    '팝업에서 주소 선택 후 자동 입력됩니다.',
                    style: TextStyle(fontSize: 12, color: Colors.black),
                  ),
                ),
            ],
          ),
        ),
        _divider(),

        // 평수
        _row(
          '평수',
          labelStyle,
          child: _tf(
            _area,
            hint: '평수',
            inputType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        _divider(),

        // 공실여부
        _row(
          '공실여부',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _emptyOptions
                .map(
                  (e) => _radioChip(
                groupValue: _emptyStatus,
                value: e,
                onChanged: (v) => setState(() => _emptyStatus = v),
                label: e,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 시공예정일(기간)
        _row(
          '시공예정일',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _dateFieldAnchor(
                  anchorKey: _keyConstruct,
                  text: _constructRange == null
                      ? ''
                      : '${DateFormat('yyyy-MM-dd').format(_constructRange!.start)} ~ '
                      '${DateFormat('yyyy-MM-dd').format(_constructRange!.end)}',
                  hint: '시공예정일(시작~종료)',
                  onTap: () => _showRangePopoverSynced(
                    anchorKey: _keyConstruct,
                    initial: _constructRange,
                    onPicked: (r) => setState(() => _constructRange = r),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _resetButton(onPressed: () => setState(() => _constructRange = null)),
            ],
          ),
        ),
        _divider(),

        // 입주예정일(단일)
        _row(
          '입주예정일',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _dateFieldAnchor(
                  anchorKey: _keyMoveIn,
                  text: _moveInDate == null ? '' : DateFormat('yyyy-MM-dd').format(_moveInDate!),
                  hint: '입주예정일',
                  onTap: () => _openSingleDatePicker(
                    anchorKey: _keyMoveIn,
                    initial: _moveInDate,
                    onPicked: (d) => setState(() => _moveInDate = d),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _resetButton(onPressed: () => setState(() => _moveInDate = null)),
            ],
          ),
        ),
        _divider(),

        // 상담요청
        _row(
          '상담요청',
          labelStyle,
          child: SizedBox(
            height: 240,
            child: TextField(
              controller: _memo,
              expands: true,
              maxLines: null,
              minLines: null,
              decoration: _decoration(),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        _divider(),

        // (등록폼 전용) 상담 예약/방법
        if (!_isEdit) ...[
          _row(
            '상담 예약일',
            labelStyle,
            child: Row(
              children: [
                Expanded(
                  child: _dateFieldAnchor(
                    anchorKey: _keyReserve,
                    text: _reservationDate == null
                        ? ''
                        : '${DateFormat('yyyy-MM-dd').format(_reservationDate!)} '
                        '${CalendarUtils.two(_reservationHour)}:${CalendarUtils.two(_reservationMinute)}',
                    hint: '상담예약일시',
                    onTap: () => _openDateTimePicker(
                      anchorKey: _keyReserve,
                      initialDate: _reservationDate,
                      initialHour: _reservationHour,
                      initialMinute: _reservationMinute,
                      onPicked: (d, h, m) {
                        setState(() {
                          _reservationDate = d;
                          _reservationHour = h;
                          _reservationMinute = m;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _resetButton(
                  onPressed: () {
                    setState(() {
                      _reservationDate = null;
                      _reservationHour = 14;
                      _reservationMinute = 30;
                    });
                  },
                ),
              ],
            ),
          ),
          _divider(),
          _row(
            '상담방법',
            labelStyle,
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              children: _consultMethods
                  .map(
                    (e) => _radioChip(
                  groupValue: _consultMethod,
                  value: e,
                  onChanged: (v) => setState(() => _consultMethod = v),
                  label: e,
                ),
              )
                  .toList(),
            ),
          ),
          _divider(),
        ],

        _row('최초상담자', labelStyle, child: Text(_firstCounselor)),
        const SizedBox(height: 18),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: _saving ? null : widget.onCancel,
              child: Text(_isEdit ? '수정취소' : '접수취소'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: (!_saving && _valid) ? _submit : null,
              child: _saving
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : Text(_isEdit ? '수정완료' : '접수등록'),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------- 공용 입력/레이블 ----------------
  Widget _row(String label, TextStyle labelStyle, {required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(label, style: labelStyle),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _divider() => const Divider(height: 24, thickness: 1, color: Color(0xFFDCEEFF));

  Widget _tf(
      TextEditingController c, {
        String? hint,
        TextInputType? inputType,
        List<TextInputFormatter>? inputFormatters,
      }) {
    return TextField(
      controller: c,
      keyboardType: inputType,
      inputFormatters: inputFormatters,
      decoration: _decoration(hintText: hint),
      onChanged: (_) => setState(() {
        // 사용자가 프로젝트명 직접 수정했는지 체크
        if (c == _projectNameController && !_settingProject) {
          _projectUserEdited = true;
        }
      }),
    );
  }

  InputDecoration _decoration({String? hintText}) {
    return const InputDecoration(
      border: OutlineInputBorder(),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ).copyWith(hintText: hintText);
  }

  Widget _radioChip({
    required String? groupValue,
    required String value,
    required ValueChanged<String?> onChanged,
    required String label,
    Color? selectedColor,
  }) {
    final selected = groupValue == value;
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 18,
            color: selected ? (selectedColor ?? Colors.black) : Colors.black45,
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }

  // ✅ 공통 MenuField 래퍼
  Widget _menuField<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) toText,
    required ValueChanged<T> onSelected,
  }) {
    return MenuField<T>(
      label: label,
      value: value,
      items: items,
      toText: toText,
      onSelected: onSelected,
    );
  }

  // == 담당자 드롭다운 공용 위젯 (value, items 모두 String id)
  Widget _userDropdown({
    required String label,
    required String? valueId,
    required ValueChanged<String?> onChanged,
    bool requiredManager = false,
  }) {
    final selected = _userById.containsKey(valueId) ? valueId : null;
    return DropdownButtonFormField<String>(
      initialValue: selected ?? (requiredManager ? null : ''),
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ).copyWith(labelText: label),
      items: [
        if (!requiredManager)
          const DropdownMenuItem(value: '', child: Text('-')),
        for (final user in _userOptions)
          DropdownMenuItem(value: user.id, child: Text(user.name)),
      ],
      onChanged: (v) => setState(() => onChanged(v == '' ? null : v)),
    );
  }

  // ---------------- 팝오버/캘린더 ----------------
  Widget _dateFieldAnchor({
    required GlobalKey anchorKey,
    required String text,
    required String hint,
    required VoidCallback onTap,
  }) {
    final showPlaceholder = text.isEmpty;
    return InkWell(
      key: anchorKey,
      onTap: onTap,
      child: InputDecorator(
        decoration: _decoration().copyWith(hintText: null),
        isEmpty: showPlaceholder,
        child: Row(
          children: [
            Expanded(
              child: Text(
                showPlaceholder ? hint : text,
                style: TextStyle(
                  color: showPlaceholder ? Colors.black45 : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.calendar_today, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _resetButton({required VoidCallback onPressed}) {
    return SizedBox(
      height: 40,
      child: OutlinedButton(onPressed: onPressed, child: const Text('초기화')),
    );
  }

  // ✅ 단일 날짜 선택(공통 위젯 사용)
  void _openSingleDatePicker({
    required GlobalKey anchorKey,
    required DateTime? initial,
    required ValueChanged<DateTime> onPicked,
  }) {
    OverlayRegistry.closeAll();
    _popover.close();

    _singlePicker.show(
      context: context,
      anchorKey: anchorKey,
      initial: initial,
      onPicked: onPicked,
      title: '입주예정일 선택',
      width: 420,
      height: 480,
    );
  }

  // ✅ 날짜+시간 선택(공통 위젯 사용)
  void _openDateTimePicker({
    required GlobalKey anchorKey,
    required DateTime? initialDate,
    required int initialHour,
    required int initialMinute,
    required void Function(DateTime date, int hour, int minute) onPicked,
  }) {
    OverlayRegistry.closeAll();
    _popover.close();

    _dateTimePicker.show(
      context: context,
      anchorKey: anchorKey,
      initialDate: initialDate,
      initialHour: initialHour,
      initialMinute: initialMinute,
      onPicked: onPicked,
      title: '상담예약일시 선택',
      width: 640,
      height: 520,
    );
  }

  // ✅ 시공예정일 "기간" 2개월 패널 팝오버
  void _showRangePopoverSynced({
    required GlobalKey anchorKey,
    required DateTimeRange? initial,
    required ValueChanged<DateTimeRange> onPicked,
  }) {
    OverlayRegistry.closeAll();
    _singlePicker.close();
    _dateTimePicker.close();

    DateTime d(DateTime v) => DateTime(v.year, v.month, v.day);
    final now = DateTime.now();

    DateTimeRange temp = initial ??
        DateTimeRange(
          start: d(now),
          end: d(now.add(const Duration(days: 1))),
        );

    DateTime? startSel = d(temp.start);
    DateTime? endSel = d(temp.end);
    bool pickingStart = endSel == null;

    DateTime leftMonth = DateTime((startSel ?? now).year, (startSel ?? now).month, 1);
    DateTime rightMonth = CalendarUtils.addMonths(leftMonth, 1);

    void handlePick(StateSetter setSB, DateTime pickedRaw) {
      final picked = d(pickedRaw);
      if (pickingStart || startSel == null) {
        startSel = picked;
        endSel = null;
        pickingStart = false;
      } else {
        if (picked.isBefore(startSel!)) {
          startSel = picked;
          endSel = null;
          pickingStart = false;
        } else {
          endSel = picked;
          pickingStart = true;
        }
      }
      setSB(() {});
    }

    final content = StatefulBuilder(
      builder: (context, setSB) {
        return SizedBox(
          width: 760,
          child: Column(
            children: [
              _popoverHeader('시공예정일(기간) 선택'),
              Row(
                children: [
                  Expanded(
                    child: _buildMonthPanel(
                      month: leftMonth,
                      start: startSel,
                      end: endSel,
                      onPrev: () => setSB(() {
                        leftMonth = CalendarUtils.addMonths(leftMonth, -1);
                        rightMonth = CalendarUtils.addMonths(leftMonth, 1);
                      }),
                      onNext: () => setSB(() {
                        leftMonth = CalendarUtils.addMonths(leftMonth, 1);
                        rightMonth = CalendarUtils.addMonths(leftMonth, 1);
                      }),
                      onPick: (d) => handlePick(setSB, d),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: _buildMonthPanel(
                      month: rightMonth,
                      start: startSel,
                      end: endSel,
                      onPrev: () => setSB(() {
                        rightMonth = CalendarUtils.addMonths(rightMonth, -1);
                        leftMonth = CalendarUtils.addMonths(rightMonth, -1);
                      }),
                      onNext: () => setSB(() {
                        rightMonth = CalendarUtils.addMonths(rightMonth, 1);
                        leftMonth = CalendarUtils.addMonths(rightMonth, -1);
                      }),
                      onPick: (d) => handlePick(setSB, d),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 24,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      (startSel == null)
                          ? ''
                          : (endSel == null)
                          ? '시작: ${DateFormat('yyyy-MM-dd').format(startSel!)}'
                          : '선택: ${DateFormat('yyyy-MM-dd').format(startSel!)} ~ ${DateFormat('yyyy-MM-dd').format(endSel!)}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ),
              ),
              _popoverActions(
                onOk: () {
                  if (startSel == null) {
                    _popover.close();
                    return;
                  }
                  final start = startSel!;
                  final end = endSel ?? startSel!;
                  onPicked(DateTimeRange(start: start, end: end));
                  _popover.close();
                },
                onClose: _popover.close,
              ),
            ],
          ),
        );
      },
    );

    _popover.show(
      context: context,
      anchorKey: anchorKey,
      width: 760,
      height: 500,
      child: content,
    );
  }

  Widget _buildMonthPanel({
    required DateTime month,
    required DateTime? start,
    required DateTime? end,
    required VoidCallback onPrev,
    required VoidCallback onNext,
    required ValueChanged<DateTime> onPick,
  }) {
    final theme = Theme.of(context);
    final ymText = '${month.year}년 ${month.month}월';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: onPrev,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ymText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: onNext,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: const [
              Expanded(child: _DowText('일')),
              Expanded(child: _DowText('월')),
              Expanded(child: _DowText('화')),
              Expanded(child: _DowText('수')),
              Expanded(child: _DowText('목')),
              Expanded(child: _DowText('금')),
              Expanded(child: _DowText('토')),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: _buildMonthGrid(
            month: month,
            start: start,
            end: end,
            onPick: onPick,
            primary: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid({
    required DateTime month,
    required DateTime? start,
    required DateTime? end,
    required ValueChanged<DateTime> onPick,
    required Color primary,
  }) {
    DateTime d(int y, int m, int day) => DateTime(y, m, day);
    final first = d(month.year, month.month, 1);
    final last = d(month.year, month.month + 1, 0);
    final firstWeekday = first.weekday % 7; // 일=0
    final days = last.day;

    final cells = <Widget>[];
    for (int i = 0; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }

    for (int day = 1; day <= days; day++) {
      final date = d(month.year, month.month, day);
      final isStart = (start != null &&
          start!.year == date.year &&
          start!.month == date.month &&
          start!.day == day);
      final isEnd =
      (end != null && end!.year == date.year && end!.month == date.month && end!.day == day);

      bool inRange = false;
      if (start != null && end != null) {
        final a = DateTime(start!.year, start!.month, start!.day);
        final b = DateTime(end!.year, end!.month, end!.day);
        inRange = !isStart && !isEnd && (date.isAfter(a) && date.isBefore(b));
      }

      cells.add(
        InkWell(
          onTap: () => onPick(date),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: inRange ? primary.withOpacity(0.12) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isStart || isEnd)
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                Text(
                  '$day',
                  style: TextStyle(
                    color: (isStart || isEnd) ? Colors.white : null,
                    fontWeight: (isStart || isEnd) ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }

    return GridView.count(
      crossAxisCount: 7,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: cells,
    );
  }

  Widget _popoverHeader(String title) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black.withOpacity(.2))),
      ),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  // ✅ 여기가 “정상 문법” (지영환님 파일은 여기 괄호가 깨져서 전체가 터졌던 상태)
  Widget _popoverActions({
    required VoidCallback onOk,
    required VoidCallback onClose,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: onClose, child: const Text('닫기')),
          const SizedBox(width: 8),
          FilledButton(onPressed: onOk, child: const Text('확인')),
        ],
      ),
    );
  }

  // ===============================
  // ✅ 진행상태별 상세 UI 분기 (State 클래스 안쪽)
  // ===============================
  Widget _buildDetailByStatus(TextStyle labelStyle) {
    if (_statusLabel == '계약') {
      return _contractDetailView(labelStyle);
    }
    if (_statusLabel == '시공중') {
      return _constructDetailView(labelStyle);
    }
    if (_statusLabel == '완료') {
      return _doneDetailView(labelStyle);
    }
    return const SizedBox.shrink();
  }

  // ===================================================================
  // ✅ 수정4차(계약상세) UI
  // ===================================================================
  Widget _contractDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('계약 상세', style: labelStyle),
        const SizedBox(height: 12),

        // 계약일자
        _row(
          '계약일자',
          labelStyle,
          child: _dateFieldAnchor(
            anchorKey: _keyContractDate,
            text: _contractDate == null ? '' : DateFormat('yyyy-MM-dd').format(_contractDate!),
            hint: '계약일자',
            onTap: () => _openSingleDatePicker(
              anchorKey: _keyContractDate,
              initial: _contractDate,
              onPicked: (d) => setState(() => _contractDate = d),
            ),
          ),
        ),
        _divider(),

        // 계약 견적서
        _row(
          '계약 견적서',
          labelStyle,
          child: DropdownButtonFormField<String>(
            value: _estimateOptions.any((e) => e.id == _contractEstimate) ? _contractEstimate : null,
            isExpanded: true,
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('선택해 주세요')),
              for (final est in _estimateOptions)
                DropdownMenuItem(value: est.id, child: Text(est.title, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) {
              setState(() {
                _contractEstimate = v;
                _applyEstimateById(v);
              });
            },
          ),
        ),
        _divider(),

        // 사이트 최종견적서 공개여부
        _row(
          '사이트 최종견적서 공개여부',
          labelStyle,
          child: _twoRadio(
            left: '공개가능',
            right: '불가능',
            value: _siteFinalEstimatePublic,
            onChanged: (v) => setState(() => _siteFinalEstimatePublic = v),
          ),
        ),
        _divider(),

        // 사이트 사진 공개여부
        _row(
          '사이트 사진 공개여부',
          labelStyle,
          child: _twoRadio(
            left: '공개가능',
            right: '불가능',
            value: _sitePhotoPublic,
            onChanged: (v) => setState(() => _sitePhotoPublic = v),
          ),
        ),
        _divider(),

        // 자동계산
        _row(
          '자동계산',
          labelStyle,
          child: Row(
            children: [
              Checkbox(
                value: _autoCalc,
                onChanged: (v) => setState(() {
                  _autoCalc = v ?? true;
                  _recalcAll();
                }),
              ),
              const Text('자동계산'),
            ],
          ),
        ),
        _divider(),

        // 최초 결제금액(총액)
        _row(
          '최초 결제금액',
          labelStyle,
          child: _money3(
            supply: _totalSupply,
            vat: _totalVat,
            sum: _totalSum,
            onChanged: () {
              if (_autoCalc) _recalcRow(_totalSupply, _totalVat, _totalSum);
            },
          ),
        ),
        _divider(),

        // 계약금
        _row(
          '계약금',
          labelStyle,
          child: _payRow(
            supply: _depositSupply,
            vat: _depositVat,
            sum: _depositSum,
            dateKey: _keyDepositDate,
            date: _depositDate,
            onPickDate: (d) => setState(() => _depositDate = d),
            checked: _depositChecked,
            onChecked: (v) => setState(() => _depositChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_depositSupply, _depositVat, _depositSum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 시작금
        _row(
          '시작금',
          labelStyle,
          child: _payRow(
            supply: _startSupply,
            vat: _startVat,
            sum: _startSum,
            dateKey: _keyStartDate,
            date: _startDate,
            onPickDate: (d) => setState(() => _startDate = d),
            checked: _startChecked,
            onChecked: (v) => setState(() => _startChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_startSupply, _startVat, _startSum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 중도금1차
        _row(
          '중도금1차',
          labelStyle,
          child: _payRow(
            supply: _mid1Supply,
            vat: _mid1Vat,
            sum: _mid1Sum,
            dateKey: _keyMid1Date,
            date: _mid1Date,
            onPickDate: (d) => setState(() => _mid1Date = d),
            checked: _mid1Checked,
            onChecked: (v) => setState(() => _mid1Checked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_mid1Supply, _mid1Vat, _mid1Sum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 중도금2차
        _row(
          '중도금2차',
          labelStyle,
          child: _payRow(
            supply: _mid2Supply,
            vat: _mid2Vat,
            sum: _mid2Sum,
            dateKey: _keyMid2Date,
            date: _mid2Date,
            onPickDate: (d) => setState(() => _mid2Date = d),
            checked: _mid2Checked,
            onChecked: (v) => setState(() => _mid2Checked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_mid2Supply, _mid2Vat, _mid2Sum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 막대금
        _row(
          '막대금',
          labelStyle,
          child: _payRow(
            supply: _finalSupply,
            vat: _finalVat,
            sum: _finalSum,
            dateKey: _keyFinalDate,
            date: _finalDate,
            onPickDate: (d) => setState(() => _finalDate = d),
            checked: _finalChecked,
            onChecked: (v) => setState(() => _finalChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_finalSupply, _finalVat, _finalSum);
              _recalcTotalFromParts();
            },
          ),
        ),
      ],
    );
  }

  // ===================================================================
  // ✅ 수정4차(계약상세) helpers
  // ===================================================================

  Widget _twoRadio({
    required String left,
    required String right,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Row(
      children: [
        _miniRadio(left, value, onChanged),
        const SizedBox(width: 18),
        _miniRadio(right, value, onChanged, checkedIcon: true),
      ],
    );
  }

  Widget _miniRadio(
      String label,
      String group,
      ValueChanged<String> onChanged, {
        bool checkedIcon = false,
      }) {
    final selected = group == label;
    return InkWell(
      onTap: () => onChanged(label),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: selected ? Colors.black : Colors.black45,
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }

  // 공급가/부가세/합계 3칸(스크린샷 스타일)
  Widget _money3({
    required TextEditingController supply,
    required TextEditingController vat,
    required TextEditingController sum,
    required VoidCallback onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: _moneyTf(supply, onChanged)),
        const SizedBox(width: 8),
        Expanded(child: _moneyTf(vat, onChanged, readOnlyIfAuto: true)),
        const SizedBox(width: 8),
        Expanded(child: _moneyTf(sum, onChanged, readOnlyIfAuto: true)),
      ],
    );
  }

  Widget _payRow({
    required TextEditingController supply,
    required TextEditingController vat,
    required TextEditingController sum,
    required GlobalKey dateKey,
    required DateTime? date,
    required ValueChanged<DateTime> onPickDate,
    required bool checked,
    required ValueChanged<bool> onChecked,
    required VoidCallback onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: _moneyTf(supply, onChanged)),
        const SizedBox(width: 8),
        Expanded(child: _moneyTf(vat, onChanged, readOnlyIfAuto: true)),
        const SizedBox(width: 8),
        Expanded(child: _moneyTf(sum, onChanged, readOnlyIfAuto: true)),
        const SizedBox(width: 8),
        Expanded(
          child: _dateFieldAnchor(
            anchorKey: dateKey,
            text: date == null ? '' : DateFormat('yyyy-MM-dd').format(date),
            hint: '날짜 선택',
            onTap: () => _openSingleDatePicker(
              anchorKey: dateKey,
              initial: date,
              onPicked: onPickDate,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 74,
          child: Row(
            children: [
              Checkbox(value: checked, onChanged: (v) => onChecked(v ?? false)),
              const Text('확인'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _moneyTf(
      TextEditingController c,
      VoidCallback onChanged, {
        bool readOnlyIfAuto = false,
      }) {
    return TextField(
      controller: c,
      readOnly: readOnlyIfAuto ? _autoCalc : false,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _decoration(),
      onChanged: (_) {
        _formatMoney(c);
        onChanged();
      },
    );
  }

  void _formatMoney(TextEditingController c) {
    final raw = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return;
    final n = int.tryParse(raw) ?? 0;
    final formatted = _nf.format(n);
    if (c.text != formatted) {
      c.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  int _moneyToInt(TextEditingController c) {
    final raw = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(raw) ?? 0;
  }

  void _setMoney(TextEditingController c, int v) {
    c.text = v <= 0 ? '' : _nf.format(v);
  }

  // 한 줄(공급가) 기준으로 vat/합계 자동계산
  void _recalcRow(TextEditingController supply, TextEditingController vat, TextEditingController sum) {
    final s = _moneyToInt(supply);
    final v = (s * 0.1).round();
    final t = s + v;
    _setMoney(vat, v);
    _setMoney(sum, t);
  }

  void _recalcAll() {
    if (!_autoCalc) return;
    _recalcRow(_totalSupply, _totalVat, _totalSum);
    _recalcRow(_depositSupply, _depositVat, _depositSum);
    _recalcRow(_startSupply, _startVat, _startSum);
    _recalcRow(_mid1Supply, _mid1Vat, _mid1Sum);
    _recalcRow(_mid2Supply, _mid2Vat, _mid2Sum);
    _recalcRow(_finalSupply, _finalVat, _finalSum);
    _recalcTotalFromParts();
  }

  // 분할금(계약금~막대금) 합계로 최초 결제금액 자동 반영(원하신 화면 느낌 유지)
  void _recalcTotalFromParts() {
    if (!_autoCalc) return;

    final supplySum =
        _moneyToInt(_depositSupply) +
            _moneyToInt(_startSupply) +
            _moneyToInt(_mid1Supply) +
            _moneyToInt(_mid2Supply) +
            _moneyToInt(_finalSupply);

    final vatSum =
        _moneyToInt(_depositVat) +
            _moneyToInt(_startVat) +
            _moneyToInt(_mid1Vat) +
            _moneyToInt(_mid2Vat) +
            _moneyToInt(_finalVat);

    final totalSum =
        _moneyToInt(_depositSum) +
            _moneyToInt(_startSum) +
            _moneyToInt(_mid1Sum) +
            _moneyToInt(_mid2Sum) +
            _moneyToInt(_finalSum);

    _setMoney(_totalSupply, supplySum);
    _setMoney(_totalVat, vatSum);
    _setMoney(_totalSum, totalSum);
  }


  Widget _constructDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('시공 상세', style: labelStyle),
        const SizedBox(height: 12),
        // TODO: 시공 화면 구성 여기서 채우기
      ],
    );
  }

  Widget _doneDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('완료 상세', style: labelStyle),
        const SizedBox(height: 12),
        // TODO: 완료 화면 구성 여기서 채우기
      ],
    );
  }

  // ===== 옵션들 =====
  final List<String> _receptionSources = const [
    '채널톡',
    '오늘의집',
    '쇼룸방문',
    '지인',
    '인터넷검색',
  ];
  final List<String> _types = const ['주거공간', '상업공간'];
  final List<String> _regions = const ['대구/경북', '부산/경남', '그외지역'];
  final List<String> _branches = const ['미지정', '시지·경산', '월성', '수성못', '침산'];
  final List<String> _emptyOptions = const ['공실', '주거중', '세입자', '계약전'];
  final List<String> _consultMethods = const [
    '전화상담',
    '시지·경산점',
    '월성점',
    '수성못',
    '침산점',
    '현장실측',
    '기타',
    '취소',
  ];
}

// ✅ (기간 팝오버 내부에서만 쓰는 요일 텍스트) — State 밖에 둬야 안전
class _DowText extends StatelessWidget {
  final String text;
  const _DowText(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
    );
  }
}
