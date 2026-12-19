part of '../../reception_register_screen_web.dart';

extension _BindInputs on _ReceptionRegisterScreenWebState {
  void _bindInputs() {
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

              _updateView(() => _showAddrHint = false);
            }
          }
        } catch (_) {}
      };
      html.window.addEventListener('message', _popupListener);
    }

    // ✅ 사용자 목록 로딩 1회
    _loadUserOptions();
    _phone1.addListener(_queueLookup);
    if(_isEdit){_customerName.addListener(_queueLookup);_loadEditDocument();}
    else {_startDraft();}
  }
}
