// lib/screen/estimate/estimate_register_screen_web.dart
// ===================================================================
// 견적 등록 (Web)
// - HomeScreenWeb 메인 컨텐츠 영역 안에서 렌더링 (Scaffold/AppBar 사용 금지)
// - 이미지 참고 UI: "인테리어 견적서" 폼 레이아웃
//
// ✅ 수정1차(이번):
// - 화이트 배경 라운드 폼 + 중앙 타이틀 + 초록 라인(상단 강조)
// - 주거공간/상업공간 라디오
// - 고객명/휴대폰(자동 포맷)/면적2칸/이메일/년식(YYYY)/주소
// - 공사시작/공사마감 예정일(캘린더 선택)
// - 담당 매니저(로그인 사용자 displayName 자동 표시, 읽기 전용)
// - 저장하기(필수값 검증 후 Supabase 저장)
// ===================================================================

import 'package:hoho/service/erp_store.dart';
import 'consultation_estimate.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EstimateRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final ConsultationEstimate? source;
  final ValueChanged<String>? onCreated;
  final VoidCallback? onSaved; // 저장 후 리스트로 돌아가거나 리프레시 트리거

  const EstimateRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.source,
    this.onSaved,
    this.onCreated,
  });

  @override
  State<EstimateRegisterScreenWeb> createState() => _EstimateRegisterScreenWebState();
}

class _EstimateRegisterScreenWebState extends State<EstimateRegisterScreenWeb> {
  // -----------------------------
  // 컨트롤러
  // -----------------------------
  final TextEditingController _customerName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _area1 = TextEditingController(); // 면적1
  final TextEditingController _area2 = TextEditingController(); // 면적2
  final TextEditingController _email = TextEditingController();
  final TextEditingController _year = TextEditingController(); // YYYY
  final TextEditingController _address = TextEditingController();

  DateTime? _startDate;
  DateTime? _endDate;

  String _spaceType = '주거공간'; // '주거공간' | '상업공간'
  bool _saving = false;

  // 담당 매니저 표시(로그인 사용자 displayName)
  String _managerName = '';

  // Supabase 컬렉션명(프로젝트에 맞게 고정)
  static const String kCollection = 'estimates';

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    if (source != null) {
      _customerName.text = source.customer;
      _phone.text = source.phone;
      _spaceType = source.space;
      _area1.text = source.area;
      _address.text = source.address;
      _email.text = source.email;
      _year.text = source.year;
      _startDate = source.start;
      _endDate = source.end;
      _managerName = source.managerName;
    }
    if (_managerName.isEmpty) _loadManagerName();
  }

  @override
  void dispose() {
    _customerName.dispose();
    _phone.dispose();
    _area1.dispose();
    _area2.dispose();
    _email.dispose();
    _year.dispose();
    _address.dispose();
    super.dispose();
  }

  // -----------------------------
  // ✅ 수정1차: 담당자명 로드
  // - users/{uid}.displayName 우선
  // - 없으면 Auth displayName fallback
  // -----------------------------
  Future<void> _loadManagerName() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final assigned = widget.source?.managerId ?? '';
      final uid = assigned.isEmpty ? user?.id : assigned;
      if (uid == null) return;
      final doc = await ErpStore.instance.collection('users').doc(uid).get();
      final dn = (doc.data() ?? const {})['displayName'];

      setState(() {
        _managerName = (dn is String && dn.trim().isNotEmpty)
            ? dn.trim()
            : (assigned.isEmpty ? (user?.userMetadata?['name'] ?? '') : '').toString();
      });
    } catch (_) {
      // 조용히 무시(필드만 빈값)
    }
  }

  // -----------------------------
  // 유틸: 날짜 포맷
  // -----------------------------
  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }

  // -----------------------------
  // ✅ 수정1차: 필수값 검증
  // 고객명, 휴대폰, 주소, 면적 중 한 칸은 필수. 공사 예정일은 선택.
  // -----------------------------
  bool get _canSave {
    final nameOk = _customerName.text.trim().isNotEmpty;
    final phoneOk = _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10;
    final addrOk = _address.text.trim().isNotEmpty;
    final areaOk = _area1.text.trim().isNotEmpty || _area2.text.trim().isNotEmpty;
    return nameOk && phoneOk && addrOk && areaOk && !_saving;
  }

  // -----------------------------
  // ✅ 수정1차: 저장
  // -----------------------------
  Future<void> _save() async {
    if (!_canSave) return;

    setState(() => _saving = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      final uid = user?.id ?? '';

      final phoneDigits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');

      final data = <String, dynamic>{
        'spaceType': _spaceType, // 주거/상업
        'customerName': _customerName.text.trim(),
        'phone': phoneDigits,
        'phoneFormatted': _phone.text.trim(),
        'area1': _area1.text.trim(),
        'area2': _area2.text.trim(),
        'email': _email.text.trim(),
        'year': _year.text.trim(),
        'address': _address.text.trim(),
        'startDate': _startDate == null ? null : Timestamp.fromDate(_startDate!),
        'endDate': _endDate == null ? null : Timestamp.fromDate(_endDate!),
        if (widget.source != null) 'receptionId': widget.source!.id,
        'managerUid': (widget.source?.managerId.isNotEmpty ?? false) ||
                (widget.source?.managerName.isNotEmpty ?? false)
            ? widget.source!.managerId
            : uid,
        'managerName': _managerName,
        'createdAt': ErpStore.serverTime,
        'updatedAt': ErpStore.serverTime,
      };

      final record = await ErpStore.instance.collection(kCollection).add(data);
      if (!mounted) return;
      widget.onCreated?.call(record.id);

      widget.onSaved?.call();
    } catch (e) {
      if (mounted) {
        _showError('저장 중 오류가 발생했습니다.\n$e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('안내'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('확인')),
        ],
      ),
    );
  }

  // -----------------------------
  // 날짜 선택(기본 showDatePicker)
  // ※ 추후 원하시면 2개월(2패널) 커스텀 다이얼로그로 동일 UI로 맞춰드리겠습니다.
  // -----------------------------
  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final init = isStart ? (_startDate ?? now) : (_endDate ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(now.year - 10, 1, 1),
      lastDate: DateTime(now.year + 10, 12, 31),
    );

    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        // 시작일 선택 후, 마감일이 시작일보다 이전이면 자동 보정
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
        // 마감일 선택 후, 시작일이 마감일보다 이후이면 자동 보정
        if (_startDate != null && _startDate!.isAfter(picked)) {
          _startDate = picked;
        }
      }
    });
  }

  // -----------------------------
  // UI 컴포넌트
  // -----------------------------
  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            required ? '*$text' : text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    String? hint,
    List<TextInputFormatter>? inputFormatters,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return SizedBox(
      height: 38,
      child: TextField(
        onChanged: (_) => setState(() {}),
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
          ),
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required bool required,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        SizedBox(
          height: 38,
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
                ),
              ),
              child: Text(
                _fmtDate(value),
                style: TextStyle(
                  fontSize: 13,
                  color: value == null ? Colors.black38 : Colors.black87,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------
  // Build
  // -----------------------------
  @override
  Widget build(BuildContext context) {
    // 메인 컨텐츠 영역 안에서 “중앙 정렬 + 고정 폭” 느낌
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20, bottom: 30),
        child: Container(
          width: 640,
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFDCEEFF)),
            boxShadow: const [
              BoxShadow(
                blurRadius: 18,
                spreadRadius: 0,
                offset: Offset(0, 6),
                color: Color(0x11000000),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                '인테리어 견적서',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),

              // 상단 그린 라인
              Container(height: 4, width: double.infinity, color: const Color(0xFF000000)),
              const SizedBox(height: 18),

              const Text(
                '기본 정보를 입력해주세요.',
                style: TextStyle(color: Color(0xFF000000), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),

              // 라디오(주거/상업)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Radio<String>(
                    value: '주거공간',
                    groupValue: _spaceType,
                    onChanged: (v) => setState(() => _spaceType = v ?? '주거공간'),
                  ),
                  const Text('주거공간'),
                  const SizedBox(width: 16),
                  Radio<String>(
                    value: '상업공간',
                    groupValue: _spaceType,
                    onChanged: (v) => setState(() => _spaceType = v ?? '상업공간'),
                  ),
                  const Text('상업공간'),
                ],
              ),
              const SizedBox(height: 14),

              // 1행: 고객명 / 휴대폰
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('고객명', required: true),
                        _textField(
                          controller: _customerName,
                          hint: '',
                          keyboardType: TextInputType.text,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('휴대폰', required: true),
                        _textField(
                          controller: _phone,
                          hint: "'-'를 제외한 숫자만 입력하세요",
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            _PhoneAutoDashFormatter(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2행: 면적(2칸) / 이메일
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('면적(공급면적)', required: true),
                        Row(
                          children: [
                            Expanded(
                              child: _textField(
                                controller: _area1,
                                hint: '숫자만',
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _textField(
                                controller: _area2,
                                hint: '숫자만',
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('이메일', required: false),
                        _textField(
                          controller: _email,
                          hint: '이메일',
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3행: 년식(YYYY) / 주소
              Row(
                children: [
                  SizedBox(
                    width: 160,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('년식/준공일', required: false),
                        _textField(
                          controller: _year,
                          hint: 'YYYY',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('주소', required: true),
                        _textField(
                          controller: _address,
                          hint: '주소를 입력하세요.',
                          keyboardType: TextInputType.text,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 4행: 공사 시작/마감 예정일
              Row(
                children: [
                  Expanded(
                    child: _dateField(
                      label: '공사시작 예정일',
                      required: false,
                      value: _startDate,
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _dateField(
                      label: '공사마감 예정일',
                      required: false,
                      value: _endDate,
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 담당 매니저(읽기 전용)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('담당 매니저', required: false),
                  SizedBox(
                    height: 38,
                    width: double.infinity,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFDCEEFF),
                      ),
                      child: Text(
                        _managerName.isEmpty ? ' ' : _managerName,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 26),

              // 하단 버튼
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 42,
                    width: 140,
                    child: OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 42,
                    width: 160,
                    child: ElevatedButton(
                      onPressed: _canSave ? _save : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF000000), // 이미지 느낌의 다크 버튼
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF000000),
                        disabledForegroundColor: Colors.white70,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(_saving ? '저장중...' : '저장하기'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// ✅ 수정1차: 휴대폰 자동 하이픈 포맷터 (010-1234-5678 / 011-123-4567 등)
// - digitsOnly와 함께 사용
// ===================================================================
class _PhoneAutoDashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String formatted;
    if (digits.length <= 3) {
      formatted = digits;
    } else if (digits.length <= 7) {
      formatted = '${digits.substring(0, 3)}-${digits.substring(3)}';
    } else if (digits.length <= 11) {
      // 010-1234-5678
      formatted = '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    } else {
      // 너무 길면 11자리까지만
      final cut = digits.substring(0, 11);
      formatted = '${cut.substring(0, 3)}-${cut.substring(3, 7)}-${cut.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
