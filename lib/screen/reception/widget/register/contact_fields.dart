part of '../../reception_register_screen_web.dart';

extension _ContactFields on _ReceptionRegisterScreenWebState {
  List<Widget> _quickFields(TextStyle labelStyle) => [
        // 고객연락처
        _row(
          '고객연락처',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _tf(
                  _phone1,
                  hint: '고객연락처(000-0000-0000)',
                  inputType: TextInputType.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _tf(
                  _phone2,
                  hint: '부연락처(000-0000-0000)',
                  inputType: TextInputType.phone,
                ),
              ),
            ],
          ),
        ),
        _divider(),

        if (_checkedPhone == digits(_phone1.text) && _duplicates.isNotEmpty)
          TextButton(
              onPressed: () => showDialog(
                  context: context,
                  builder: (ctx) => SimpleDialog(title: const Text('기존 접수'), children: [
                        for (final d in _duplicates)
                          ListTile(
                              title: Text('${d['customerName']} · ${d['project'] ?? ''}'),
                              subtitle: Text(
                                  '${WebListUtils.formatCreatedAt(d)} · ${contactOf(d)}\n${d['memo'] ?? ''}'))
                      ])),
              child: Text('같은 연락처 ${_duplicates.length}건 · 기존 접수 보기')),
      ];
  List<Widget> _customerFields(TextStyle labelStyle) => [
        // 고객명
        _row(
          '고객명',
          labelStyle,
          child: _tf(_customerName, hint: '고객명'),
        ),
        _divider(),
      ];
  List<Widget> _requestFields(TextStyle labelStyle) => [
        // 상담요청
        _row(
          '상담요청',
          labelStyle,
          child: SizedBox(
            height: 228,
            child: TextField(
              key: const ValueKey('reception-request'),
              controller: _memo,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontSize: 14, height: 1.55),
              expands: true,
              maxLines: null,
              minLines: null,
              decoration: _decoration(),
              onChanged: (_) => _updateView(() {}),
            ),
          ),
        ),
        _divider(),
      ];
  bool get _closedContact => ['계약', '시공중', '완료'].contains(_statusLabel);

  void _setProgress(String label) {
    if (_statusLabel != label && ['보류', '취소'].contains(label)) _statusReason = '';
    _statusLabel = label;
    if (['보류', '취소'].contains(label)) {
      _contact = label;
    } else if (_closedContact) {
      _contact = label;
    } else if (label == '상담') {
      _contact = _reservationDate == null ? '상담' : '상담예약';
    } else if (!['신규접수', '부재중', '재연락예정'].contains(_contact)) {
      _contact = '신규접수';
    }
    if (_contact != '재연락예정') _callback = null;
  }

  List<Widget> _contactFields(TextStyle style) => [
        _row('연락 상태', style,
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final name in ['신규접수', '부재중', '재연락예정', '상담예약', '보류', '취소'])
                ChoiceChip(
                    label: Text(name),
                    selected: _contact == name,
                    selectedColor: const Color(0xffeaf0ee),
                    backgroundColor: Colors.white,
                    onSelected: _closedContact ? null : (_) => _updateView(() {
                          final next = ['보류', '취소'].contains(name) ? name : name == '상담예약' ? '상담' : '접수';
                          _setProgress(next);
                          _contact = name;
                          if (name != '재연락예정') _callback = null;
                        }))
            ])),
        if (['보류', '취소'].contains(_statusLabel))
          _row('${_statusLabel} 사유', style,
              child: TextFormField(
                key: ValueKey('reason-$_statusLabel'),
                initialValue: _statusReason,
                maxLines: 1,
                decoration: _decoration().copyWith(hintText: '사유를 입력하세요'),
                onChanged: (value) => _statusReason = value,
              )),
        if (_contact == '재연락예정')
          _row('재연락 일시', style,
              child: OutlinedButton(
                  onPressed: () async {
                    final day = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                        initialDate: _callback ?? DateTime.now());
                    if (day == null || !mounted) return;
                    final time = await showTimePicker(
                        context: context, initialTime: TimeOfDay.fromDateTime(_callback ?? DateTime.now()));
                    if (time != null && mounted)
                      _updateView(
                          () => _callback = DateTime(day.year, day.month, day.day, time.hour, time.minute));
                  },
                  child: Text(
                      _callback == null ? '날짜와 시간 선택' : DateFormat('yyyy-MM-dd HH:mm').format(_callback!)))),
        _divider(),
      ];
  void _restoreContact(Map d) {
    _callback = DateTime.tryParse('${d['callbackAt']}');
  }

  Map<String, dynamic> get _contactData => {
        'contactState': _contact,
        'statusReason': _statusReason.trim(),
        'callbackAt': _callback?.toIso8601String(),
      };
}
