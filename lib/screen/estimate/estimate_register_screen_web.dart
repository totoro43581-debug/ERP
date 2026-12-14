// lib/screen/estimate/estimate_register_screen_web.dart
// ===================================================================
// 견적 등록 (Web - Supabase 버전)
// ===================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EstimateRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final VoidCallback? onSaved; // 저장 후 리스트로 돌아가거나 리프레시 트리거

  const EstimateRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.onSaved,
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

  // 담당 매니저 표시
  String _managerName = '';

  // Supabase 테이블명
  static const String kCollection = 'estimates';

  @override
  void initState() {
    super.initState();
    _loadManagerName();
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

  Future<void> _loadManagerName() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final uid = user.id;
      final res = await Supabase.instance.client
          .from('users')
          .select()
          .eq('uid', uid)
          .maybeSingle();

      final dn = res?['name'] ?? res?['displayName'] ?? user.userMetadata?['name'];

      setState(() {
        _managerName = (dn is String && dn.trim().isNotEmpty)
            ? dn.trim()
            : ((user.email ?? '').trim());
      });
    } catch (_) {
      // 조용히 무시
    }
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }

  bool get _canSave {
    final nameOk = _customerName.text.trim().isNotEmpty;
    final phoneOk = _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10;
    final addrOk = _address.text.trim().isNotEmpty;
    final dateOk = _startDate != null && _endDate != null;
    final areaOk = _area1.text.trim().isNotEmpty || _area2.text.trim().isNotEmpty;
    return nameOk && phoneOk && addrOk && dateOk && areaOk && !_saving;
  }

  Future<void> _save() async {
    if (!_canSave) return;

    setState(() => _saving = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      final uid = user?.id ?? '';

      final phoneDigits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');

      final data = <String, dynamic>{
        'spaceType': _spaceType,
        'customerName': _customerName.text.trim(),
        'phone': phoneDigits,
        'phoneFormatted': _phone.text.trim(),
        'area1': _area1.text.trim(),
        'area2': _area2.text.trim(),
        'email': _email.text.trim(),
        'year': _year.text.trim(),
        'address': _address.text.trim(),
        'startDate': _startDate?.toIso8601String(),
        'endDate': _endDate?.toIso8601String(),
        'managerUid': uid,
        'managerName': _managerName,
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      await Supabase.instance.client.from(kCollection).insert(data);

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
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
        if (_startDate != null && _startDate!.isAfter(picked)) {
          _startDate = picked;
        }
      }
    });
  }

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
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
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
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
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

  @override
  Widget build(BuildContext context) {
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
            border: Border.all(color: const Color(0xFFE5E7EB)),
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
              Container(height: 4, width: double.infinity, color: const Color(0xFF22C55E)),
              const SizedBox(height: 18),
              const Text(
                '기본 정보를 입력해주세요.',
                style: TextStyle(color: Color(0xFF22C55E), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('고객명', required: true),
                        _textField(controller: _customerName, hint: '', keyboardType: TextInputType.text),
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
                        _textField(controller: _email, hint: '이메일', keyboardType: TextInputType.emailAddress),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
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
                        _textField(controller: _address, hint: '주소를 입력하세요.', keyboardType: TextInputType.text),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _dateField(
                      label: '공사시작 예정일',
                      required: true,
                      value: _startDate,
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _dateField(
                      label: '공사마감 예정일',
                      required: true,
                      value: _endDate,
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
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
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF3F4F6),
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
                        backgroundColor: const Color(0xFF3F3F46),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF9CA3AF),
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
      formatted = '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    } else {
      final cut = digits.substring(0, 11);
      formatted = '${cut.substring(0, 3)}-${cut.substring(3, 7)}-${cut.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
