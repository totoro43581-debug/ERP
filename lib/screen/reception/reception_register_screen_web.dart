// lib/screen/reception/reception_register_screen_web.dart
// ===================================================================
// 접수 등록 & 수정 (웹 전용 - Supabase 안정화 버전)
// ===================================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:html' as html;

class _UserLite {
  final String id;
  final String name;
  final String email;
  _UserLite({required this.id, required this.name, required this.email});
}

class ReceptionRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final String? editingDocId;
  final FutureOr<void> Function(Map<String, dynamic> savedData)? onSubmit;

  const ReceptionRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.editingDocId,
    this.onSubmit,
  });

  @override
  State<ReceptionRegisterScreenWeb> createState() => _ReceptionRegisterScreenWebState();
}

class _ReceptionRegisterScreenWebState extends State<ReceptionRegisterScreenWeb> {
  bool get _isEdit => widget.editingDocId != null;

  // 컨트롤러들
  final TextEditingController _projectNameController = TextEditingController();
  final TextEditingController _address1Controller = TextEditingController();
  final TextEditingController _address2Controller = TextEditingController();
  final TextEditingController _area = TextEditingController();
  final TextEditingController _phone1 = TextEditingController();
  final TextEditingController _phone2 = TextEditingController();
  final TextEditingController _customerName = TextEditingController();
  final TextEditingController _memo = TextEditingController();

  // 날짜/상태
  String? _region;
  String? _branch;
  String? _emptyStatus;
  String? _consultMethod;
  String? _firstCounselor;
  String? _receptionSource;
  String? _type = '주거';

  DateTimeRange? _constructRange;
  DateTime? _moveInDate;
  DateTime? _reservationDate;
  int _reservationHour = 10;
  int _reservationMinute = 0;

  // 담당자
  String? _managerId;
  String? _siteMainId;
  String? _siteSubId;
  String? _designerId;
  final Map<String, _UserLite> _userById = {};

  // 계약 및 비용
  String _statusLabel = '신규접수';
  final Map<String, String> _statusToCode = {
    '신규접수': 'new',
    '상담중': 'consulting',
    '계약': 'contract',
    '시공중': 'constructing',
    '완료': 'done',
  };

  DateTime? _contractDate;
  double? _contractEstimate;
  bool _siteFinalEstimatePublic = false;
  bool _sitePhotoPublic = false;
  bool _autoCalc = true;

  final TextEditingController _totalSupply = TextEditingController();
  final TextEditingController _totalVat = TextEditingController();
  final TextEditingController _totalSum = TextEditingController();

  final TextEditingController _depositSupply = TextEditingController();
  final TextEditingController _depositVat = TextEditingController();
  final TextEditingController _depositSum = TextEditingController();
  DateTime? _depositDate;
  bool _depositChecked = false;

  final TextEditingController _startSupply = TextEditingController();
  final TextEditingController _startVat = TextEditingController();
  final TextEditingController _startSum = TextEditingController();
  DateTime? _startDate;
  bool _startChecked = false;

  final TextEditingController _mid1Supply = TextEditingController();
  final TextEditingController _mid1Vat = TextEditingController();
  final TextEditingController _mid1Sum = TextEditingController();
  DateTime? _mid1Date;
  bool _mid1Checked = false;

  final TextEditingController _mid2Supply = TextEditingController();
  final TextEditingController _mid2Vat = TextEditingController();
  final TextEditingController _mid2Sum = TextEditingController();
  DateTime? _mid2Date;
  bool _mid2Checked = false;

  final TextEditingController _finalSupply = TextEditingController();
  final TextEditingController _finalVat = TextEditingController();
  final TextEditingController _finalSum = TextEditingController();
  DateTime? _finalDate;
  bool _finalChecked = false;

  List<dynamic> _rounds = [];

  bool _saving = false;
  bool _loadingEdit = false;
  bool _showAddrHint = false;

  @override
  void initState() {
    super.initState();
    _loadUserOptions().then((_) {
      if (_isEdit) {
        _loadEditDocument();
      } else {
        _setDefaultCounselor();
      }
    });
  }

  @override
  void dispose() {
    _projectNameController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _area.dispose();
    _phone1.dispose();
    _phone2.dispose();
    _customerName.dispose();
    _memo.dispose();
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

  Future<void> _loadUserOptions() async {
    try {
      final res = await Supabase.instance.client
          .from('users')
          .select();

      final list = <_UserLite>[];
      for (final data in res) {
        final name = (data['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final id = (data['id'] ?? data['uid'] ?? '').toString();
        list.add(
          _UserLite(
            id: id,
            name: name,
            email: (data['email'] ?? '').toString(),
          ),
        );
      }

      final dedup = {for (final u in list) u.id: u}.values.toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _userById.clear();
        for (final u in dedup) {
          _userById[u.id] = u;
        }
      });
    } catch (_) {}
  }

  void _setDefaultCounselor() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    for (final u in _userById.values) {
      if (u.email.toLowerCase() == (user.email ?? '').toLowerCase() || u.name == user.userMetadata?['name']) {
        setState(() {
          _firstCounselor = u.name;
          _managerId = u.id;
        });
        break;
      }
    }
    if (_firstCounselor == null && _userById.isNotEmpty) {
      final first = _userById.values.first;
      setState(() {
        _firstCounselor = first.name;
        _managerId = first.id;
      });
    }
  }

  bool get _valid {
    return _area.text.trim().isNotEmpty &&
        (_emptyStatus != null) &&
        (_consultMethod != null) &&
        (_reservationDate != null) &&
        _memo.text.trim().isNotEmpty &&
        _customerName.text.trim().isNotEmpty;
  }

  int _moneyToInt(TextEditingController c) {
    final t = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(t) ?? 0;
  }

  // ===== 저장 (핵심 필드만 안정적으로 전송) =====
  Future<void> _submit() async {
    if (!_valid) return;
    setState(() => _saving = true);

    final reservation = DateTime(
      _reservationDate!.year,
      _reservationDate!.month,
      _reservationDate!.day,
      _reservationHour,
      _reservationMinute,
    );

    // ✅ Supabase에 안정적으로 존재하는 핵심 컬럼만 매핑
    final map = <String, dynamic>{
      'branch': _branch ?? '미지정',
      'emptyStatus': _emptyStatus ?? '공실',
      'reservationDate': reservation.toIso8601String(),
      'reservationDateTime': reservation.toIso8601String(),
      'consultMethod': _consultMethod ?? '전화상담',
      'receptionSource': _receptionSource ?? '채널톡',
      'receptionType': _type ?? '주거',
      'project': _projectNameController.text.trim(),
      'projectName': _projectNameController.text.trim(),
      'address1': _address1Controller.text.trim(),
      'address2': _address2Controller.text.trim(),
      'addressDetail': _address2Controller.text.trim(),
      'area': _area.text.trim(),
      'customerName': _customerName.text.trim(),
      'phone1': _phone1.text.trim(),
      'phone2': _phone2.text.trim(),
      'memo': _memo.text.trim(),
      'managerName': _userById[_managerId]?.name ?? '',
      'managerId': _managerId ?? '',
      'isDeleted': false,
    };

    try {
      final nowIso = DateTime.now().toIso8601String();
      if (_isEdit) {
        await Supabase.instance.client.from('receptions').update({
          ...map,
          'updatedAt': nowIso,
        }).eq('id', widget.editingDocId!);
      } else {
        final newId = DateTime.now().millisecondsSinceEpoch.toString();
        final insertData = {
          ...map,
          'id': newId,
          'createdAt': nowIso,
          'createdAtIso': nowIso,
        };
        await Supabase.instance.client.from('receptions').insert(insertData);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? '수정 완료' : '접수등록 완료')),
      );
      widget.onCancel();
    } catch (e) {
      if (!mounted) return;
      // ignore: avoid_print
      print('❌ 접수 저장 실패 상세: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('저장 실패: $e'),
          duration: const Duration(seconds: 5),
        ),
      );
      setState(() => _saving = false);
    }
  }

  Future<void> _loadEditDocument() async {
    setState(() => _loadingEdit = true);
    try {
      final res = await Supabase.instance.client
          .from('receptions')
          .select()
          .eq('id', widget.editingDocId!)
          .maybeSingle();

      if (res != null) {
        setState(() {
          _projectNameController.text = (res['project'] ?? res['projectName'] ?? '').toString();
          _address1Controller.text = (res['address1'] ?? '').toString();
          _address2Controller.text = (res['address2'] ?? res['addressDetail'] ?? '').toString();
          _area.text = (res['area'] ?? '').toString();
          _phone1.text = (res['phone1'] ?? '').toString();
          _phone2.text = (res['phone2'] ?? '').toString();
          _customerName.text = (res['customerName'] ?? '').toString();
          _memo.text = (res['memo'] ?? '').toString();
          _branch = res['branch']?.toString();
          _emptyStatus = res['emptyStatus']?.toString();
          _consultMethod = res['consultMethod']?.toString();
          _receptionSource = res['receptionSource']?.toString();
          _type = res['receptionType']?.toString() ?? '주거';
          _managerId = res['managerId']?.toString();
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingEdit = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingEdit) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '접수 등록 / 수정',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _customerName,
                  decoration: const InputDecoration(labelText: '고객명 *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _phone1,
                  decoration: const InputDecoration(labelText: '연락처', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _projectNameController,
                  decoration: const InputDecoration(labelText: '프로젝트명', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _address1Controller,
                  decoration: const InputDecoration(labelText: '주소', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _area,
                  decoration: const InputDecoration(labelText: '평수 *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _memo,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: '상담 메모 *', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('접수취소'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B4FC4),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_saving ? '저장중...' : (_isEdit ? '수정완료' : '접수등록')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
