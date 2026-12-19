part of '../../reception_register_screen_web.dart';

extension _InputEvents on _ReceptionRegisterScreenWebState {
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
      _updateView(() {});
    }
  }

  void _openKakaoPopup() {
    if (!kIsWeb) return;
    _updateView(() => _showAddrHint = true);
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

      _updateView(() {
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
}
