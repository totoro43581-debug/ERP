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

import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:hoho/service/reception_queries.dart';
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

part 'widget/register/reception_models.dart';
part 'widget/register/customer_lookup.dart';
part 'widget/register/draft.dart';
part 'widget/register/change_log.dart';
part 'widget/register/contact_fields.dart';

part 'widget/register/estimate_selection.dart';
part 'widget/register/bind_inputs.dart';
part 'widget/register/release_inputs.dart';
part 'widget/register/input_events.dart';
part 'widget/register/validation_and_save.dart';
part 'widget/register/load_reception.dart';
part 'widget/register/form_sections.dart';
part 'widget/register/consultation_rounds.dart';
part 'widget/register/staff_fields.dart';
part 'widget/register/customer_address.dart';
part 'widget/register/dates_and_actions.dart';
part 'widget/register/form_controls.dart';
part 'widget/register/date_pickers.dart';
part 'widget/register/month_grid.dart';
part 'widget/register/contract_details.dart';
part 'widget/register/payment_fields.dart';
part 'widget/register/construction_status.dart';
part 'widget/register/weekday_label.dart';

class ReceptionRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final void Function(Map<String, dynamic> data)? onSubmit;

  /// 편집할 문서 id (null => 신규 등록)
  final String? editingDocId;
  final bool contractOnly;

  const ReceptionRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.onSubmit,
    this.editingDocId,
    this.contractOnly = false,
  });

  @override
  State<ReceptionRegisterScreenWeb> createState() => _ReceptionRegisterScreenWebState();
}

class _ReceptionRegisterScreenWebState extends State<ReceptionRegisterScreenWeb> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) {if(!mounted)return;setState(change);_remember();}
  String _statusReason = '';
  String _contact='신규접수',_checkedPhone='',_draftNotice='현재 탭에 임시저장됩니다. 접수취소를 누르면 삭제됩니다.';
  bool _draftReady=false;
  DateTime? _callback;
  Timer? _lookupTimer;
  final _queries=ReceptionQueries();
  int _lookupVersion=0;
  List<ErpData> _duplicates=[];
  ErpData _original={};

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
  String get _firstCounselor=>_original['firstCounselor']?.toString()??_actor;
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
  final GlobalKey _keyCallback = GlobalKey();

  // ===== 라이프사이클 =====
  @override
  void initState() {
    super.initState();

    _bindInputs();
  }

  @override
  void dispose() {
    _lookupTimer?.cancel();_draftReady=false;_releaseInputs();

    super.dispose();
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
    final labelStyle = TextStyle(fontSize:widget.contractOnly ? 13 : 14, height:1.45,
      fontWeight: FontWeight.w600,
      color: dark ? const Color(0xFFDCEEFF) : Colors.black,
    );

    if (widget.contractOnly) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: const Color(0xFF285B51)),
          textTheme: Theme.of(context).textTheme.apply(fontSizeFactor: 1.0),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFFDDE5E3))),
          child: AbsorbPointer(absorbing: _saving, child: _form(labelStyle)),
        ),
      );
    }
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
              child: AbsorbPointer(absorbing: _saving, child: _form(labelStyle)),
            ),
          ),
        ),
      ),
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
