part of '../../estimate_register_screen_web.dart';

extension _RegistrationActions on _EstimateRegisterScreenWebState {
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

      _updateView(() {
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

    _updateView(() => _saving = true);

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

      final record = await ErpStore.instance.collection(_EstimateRegisterScreenWebState.kCollection).add(data);
      if (!mounted) return;
      widget.onCreated?.call(record.id);

      widget.onSaved?.call();
    } catch (e) {
      if (mounted) {
        _showError('저장 중 오류가 발생했습니다.\n$e');
      }
    } finally {
      if (mounted) _updateView(() => _saving = false);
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

    _updateView(() {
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
}
