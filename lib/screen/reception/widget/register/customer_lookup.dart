part of '../../reception_register_screen_web.dart';

extension _CustomerLookup on _ReceptionRegisterScreenWebState {
  void _queueLookup() {
    _lookupTimer?.cancel();
    final revision = ++_lookupVersion;
    _lookupTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      if (_isEdit) {
        await _loadEstimates();
        return;
      }
      final phone = digits(_phone1.text);
      if (phone.length < 9 || phone == _checkedPhone) return;
      try {
        final matches = await _queries.lookup(phone);
        if (!mounted || revision != _lookupVersion) return;
        _checkedPhone = phone;
        _updateView(() => _duplicates = matches);
      } catch (_) {
        if (mounted && revision == _lookupVersion)
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('기존 접수 조회 실패. 전화번호를 다시 확인해 주세요.')));
      }
    });
  }

  Future<bool> _checkExisting() async {
    if (_isEdit) return true;
    final phone = digits(_phone1.text);
    _lookupTimer?.cancel();
    if (_checkedPhone != phone) {
      _duplicates = await _queries.lookup(phone);
      _checkedPhone = phone;
    }
    if (!mounted || digits(_phone1.text) != phone) return false;
    if (_duplicates.isEmpty) return true;
    return await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const Text('같은 연락처의 접수 이력'),
                    content: SingleChildScrollView(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                      for (final d in _duplicates)
                        ExpansionTile(
                            title: Text('${d['customerName']} · ${d['project'] ?? ''}'),
                            subtitle: Text('${WebListUtils.formatCreatedAt(d)} · ${contactOf(d)}'),
                            children: [
                              SelectableText(
                                  '${d['address1'] ?? ''} ${d['address2'] ?? ''}\n${d['memo'] ?? ''}')
                            ])
                    ])),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('돌아가기')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('신규 접수 계속'))
                    ])) ??
        false;
  }
}
