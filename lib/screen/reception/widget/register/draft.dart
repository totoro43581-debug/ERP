part of '../../reception_register_screen_web.dart';

extension _Draft on _ReceptionRegisterScreenWebState {
  String? get _draftKey {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    return uid == null || _isEdit ? null : 'hoho.reception.v1.$uid';
  }

  Map<String, TextEditingController> get _draftInputs => {
        'name': _customerName,
        'phone': _phone1,
        'extra': _phone2,
        'project': _project,
        'address': _addr1,
        'detail': _addr2,
        'area': _area,
        'memo': _memo,
        'budget': _budget
      };
  void _remember() {
    if (!_draftReady || _saving || _draftKey == null) return;
    try {
      html.window.sessionStorage[_draftKey!] = jsonEncode({
        ..._contactData,
        for (final entry in _draftInputs.entries) entry.key: entry.value.text,
        'source': _receptionSource,
        'type': _type,
        'region': _region,
        'branch': _branch,
        'empty': _emptyStatus,
        'method': _consultMethod,
        'start': _constructRange?.start.toIso8601String(),
        'end': _constructRange?.end.toIso8601String(),
        'move': _moveInDate?.toIso8601String(),
        'date': _reservationDate?.toIso8601String(),
        'hour': _reservationHour,
        'minute': _reservationMinute,
      });
    } catch (_) {
      _draftNotice = '이 브라우저에서는 임시저장이 제한됩니다.';
    }
  }

  void _clearDraft() {
    _draftReady = false;
    try {
      if (_draftKey != null) html.window.sessionStorage.remove(_draftKey!);
    } catch (_) {}
  }

  void _startDraft() {
    if (_draftKey == null) return;
    try {
      final raw = html.window.sessionStorage[_draftKey!];
      if (raw != null) {
        final d = jsonDecode(raw) as Map;
        _restoreContact(d);
        for (final entry in _draftInputs.entries) {
          entry.value.text = d[entry.key] ?? '';
        }
        _receptionSource = d['source'];
        _type = d['type'];
        _region = d['region'];
        _branch = d['branch'];
        _emptyStatus = d['empty'];
        _consultMethod = d['method'];
        DateTime? date(String k) => DateTime.tryParse('${d[k]}');
        if (date('start') != null && date('end') != null)
          _constructRange = DateTimeRange(start: date('start')!, end: date('end')!);
        _moveInDate = date('move');
        _reservationDate = date('date');
        _reservationHour = d['hour'];
        _reservationMinute = d['minute'];
        _draftNotice = '이 탭에서 작성하던 접수를 복구했습니다. 접수취소를 누르면 삭제됩니다.';
      }
      _draftReady = true;
      for (final c in _draftInputs.values) c.addListener(_remember);
    } catch (_) {
      _draftNotice = '임시저장을 사용할 수 없습니다.';
    }
  }
}
