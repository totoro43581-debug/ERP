// lib/screen/estimate/estimate_register_screen_web.dart
// ============================================================================
// EstimateRegisterScreenWeb — 견적 전용 "심플 폼"(웹)
// - 목표: estimates 컬렉션에 draft 문서 1건 생성 → 견적 리스트 기반 마련
// - HomeScreenWeb 메인 컨텐츠 영역 안에서만 렌더링 (Scaffold/AppBar 금지)
//
// ✅ 수정1차(신규 완성본):
// - 이미지(기본정보 입력 UI) 기준 폼 구성
// - 저장 시 status=draft, totalAmount=0
// - createdAt/updatedAt serverTimestamp
// - 담당 매니저: users/{uid}.displayName 우선, 없으면 auth displayName/email fallback
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EstimateRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final void Function(String estimateId)? onSaved; // 저장 후 콜백(선택)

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
  // 입력 컨트롤러
  // -----------------------------
  final TextEditingController _customerName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();

  final TextEditingController _areaSupply = TextEditingController(); // 공급면적
  final TextEditingController _areaExclusive = TextEditingController(); // 전용(또는 확장)
  final TextEditingController _buildYear = TextEditingController(); // 준공년도

  final TextEditingController _address = TextEditingController();

  // 공간구분(라디오)
  String _spaceType = '주거공간';

  // 날짜
  DateTime? _startDate;
  DateTime? _endDate;

  bool _saving = false;

  // -----------------------------
  // 유효성(심플 폼 1차 기준)
  // -----------------------------
  bool get _canSave {
    if (_saving) return false;

    // 필수(이미지 기준 + 견적 문서 생성 최소치)
    if (_customerName.text.trim().isEmpty) return false;
    if (_phone.text.trim().isEmpty) return false;
    if (_address.text.trim().isEmpty) return false;
    if (_startDate == null || _endDate == null) return false;

    // 면적/준공년도는 운영상 필수로 하고 싶으면 여기서 체크 추가
    return true;
  }

  // -----------------------------
  // 날짜 선택
  // -----------------------------
  Future<void> _pickDate({required bool isStart}) async {
    final DateTime initial = (isStart ? _startDate : _endDate) ?? DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );

    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        // 시작일이 바뀌어 마감일보다 늦으면 마감일 초기화
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = null;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  int? _toIntOrNull(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t.replaceAll(',', ''));
  }

  // -----------------------------
  // 담당자 이름 로드(users 우선)
  // -----------------------------
  Future<String> _loadManagerName(User user) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data();
      final name = (data?['displayName'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;
    } catch (_) {
      // 무시 (fallback 사용)
    }
    return user.displayName ?? user.email ?? '담당자';
  }

  // -----------------------------
  // Firestore 저장
  // -----------------------------
  Future<void> _save() async {
    if (!_canSave) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인이 필요합니다.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final managerName = await _loadManagerName(user);
      final managerUid = user.uid;

      final docRef = FirebaseFirestore.instance.collection('estimates').doc();

      await docRef.set({
        // -----------------------------
        // 기본 정보(심플 폼)
        // -----------------------------
        'spaceType': _spaceType, // 주거공간/상업공간
        'customerName': _customerName.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),

        'areaSupply': _toIntOrNull(_areaSupply.text),
        'areaExclusive': _toIntOrNull(_areaExclusive.text),
        'buildYear': _toIntOrNull(_buildYear.text),

        'address': _address.text.trim(),
        'startDate': _fmtDate(_startDate),
        'endDate': _fmtDate(_endDate),

        // -----------------------------
        // 담당자
        // -----------------------------
        'managerUid': managerUid,
        'managerName': managerName,

        // -----------------------------
        // 상태/합계(초안)
        // -----------------------------
        'status': 'draft',
        'totalAmount': 0,

        // 접수 연결(추후 "접수에서 견적작성"으로 들어올 때 세팅)
        'receptionId': null,

        // -----------------------------
        // 타임스탬프
        // -----------------------------
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      widget.onSaved?.call(docRef.id);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('견적 초안이 저장되었습니다.')),
      );

      // 저장 후 닫기(원하면 유지로 변경 가능)
      widget.onCancel();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // -----------------------------
  // dispose
  // -----------------------------
  @override
  void dispose() {
    _customerName.dispose();
    _phone.dispose();
    _email.dispose();
    _areaSupply.dispose();
    _areaExclusive.dispose();
    _buildYear.dispose();
    _address.dispose();
    super.dispose();
  }

  // -----------------------------
  // UI
  // -----------------------------
  @override
  Widget build(BuildContext context) {
    // 메인 컨텐츠 영역 내부 렌더링 전제 (Scaffold 금지)
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E8EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '인테리어 견적서',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),

          // 이미지 상단 라인 느낌
          Container(height: 3, color: const Color(0xFF2ECC71)),
          const SizedBox(height: 18),

          const Text(
            '기본 정보를 입력해주세요.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF2ECC71)),
          ),
          const SizedBox(height: 20),

          // 라디오
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _radio('주거공간'),
              const SizedBox(width: 16),
              _radio('상업공간'),
            ],
          ),
          const SizedBox(height: 18),

          // 고객명 / 휴대폰
          Row(
            children: [
              Expanded(
                child: _labeledField(
                  label: '*고객명',
                  child: _textField(_customerName, hint: ''),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _labeledField(
                  label: '*휴대폰',
                  child: _textField(
                    _phone,
                    hint: "'-'를 제외한 숫자만 입력하세요",
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 면적(2) + 이메일
          Row(
            children: [
              Expanded(
                child: _labeledField(
                  label: '*면적(공급면적)',
                  child: _textField(
                    _areaSupply,
                    hint: '숫자만',
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _labeledField(
                  label: '*면적(전용면적)',
                  child: _textField(
                    _areaExclusive,
                    hint: '숫자만',
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _labeledField(
                  label: '이메일',
                  child: _textField(_email, hint: ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 준공년도 + 주소
          Row(
            children: [
              Expanded(
                child: _labeledField(
                  label: '년식/준공일',
                  child: _textField(
                    _buildYear,
                    hint: 'YYYY',
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _labeledField(
                  label: '*주소',
                  child: _textField(_address, hint: '주소를 입력하세요.'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 공사 시작/마감
          Row(
            children: [
              Expanded(
                child: _labeledField(
                  label: '공사시작 예정일',
                  child: _dateField(
                    value: _fmtDate(_startDate),
                    onTap: () => _pickDate(isStart: true),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _labeledField(
                  label: '공사마감 예정일',
                  child: _dateField(
                    value: _fmtDate(_endDate),
                    onTap: () => _pickDate(isStart: false),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 담당 매니저(표시)
          _labeledField(
            label: '담당 매니저',
            child: Container(
              height: 44,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F4F7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE6E8EC)),
              ),
              child: Text(
                FirebaseAuth.instance.currentUser?.displayName ??
                    FirebaseAuth.instance.currentUser?.email ??
                    '담당자',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // 저장 버튼
          Center(
            child: SizedBox(
              width: 160,
              height: 46,
              child: ElevatedButton(
                onPressed: _canSave ? _save : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3D3D3D),
                  disabledBackgroundColor: const Color(0xFFBDBDBD),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _saving
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Text('저장하기', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _radio(String v) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: v,
          groupValue: _spaceType,
          onChanged: (nv) => setState(() => _spaceType = nv ?? _spaceType),
        ),
        Text(v, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  Widget _labeledField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  Widget _textField(
      TextEditingController c, {
        String? hint,
        List<TextInputFormatter>? inputFormatters,
      }) {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: c,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE6E8EC)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF2ECC71)),
          ),
        ),
      ),
    );
  }

  Widget _dateField({required String value, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE6E8EC)),
        ),
        child: Text(value.isEmpty ? '날짜 선택' : value),
      ),
    );
  }
}
