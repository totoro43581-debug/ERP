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

        // 고객명
        _row(
          '고객명',
          labelStyle,
          child: _tf(_customerName, hint: '고객명'),
        ),
        _divider(),

        // 상담요청
        _row(
          '상담요청',
          labelStyle,
          child: SizedBox(
            height: 126,
            child: TextField(
              controller: _memo,
              expands: true,
              maxLines: null,
              minLines: null,
              decoration: _decoration(),
              onChanged: (_) => _updateView(() {}),
            ),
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
  List<Widget> _contactFields(TextStyle style) => [
        if (!_isEdit)
          const Text('빠른 접수  ·  고객명, 고객연락처, 상담요청만 입력해도 등록할 수 있습니다.',
              style: TextStyle(fontWeight: FontWeight.bold)),
        if (!_isEdit) Text(_draftNotice, style: const TextStyle(fontSize: 12)),
        _row('연락 상태', style,
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final name in ['신규접수', '연락대기', '부재중', '재연락예정', '상담예약', if (_isEdit) '상담전환', '보류', '취소'])
                ChoiceChip(
                    label: Text(name),
                    selected: _contact == name,
                    selectedColor: const Color(0xffdceeff),
                    backgroundColor: Colors.white,
                    onSelected: (_) => _updateView(() {
                          _contact = name;
                          if (name != '재연락예정') _callback = null;
                        }))
            ])),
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
        _row('예산 (원)', style, child: _tf(_budget, hint: '선택 입력', inputType: TextInputType.number)),
        _row('시공 범위', style, child: _options(['미정', '전체', '부분'], _scope, (s) => _scope = s)),
        _row('확장 여부', style, child: _options(['미정', '확장', '비확장'], _expansion, (s) => _expansion = s)),
        _divider(),
      ];
  Widget _options(List<String> options, String current, ValueChanged<String> set) =>
      Wrap(spacing: 8, children: [
        for (final s in options)
          ChoiceChip(
              label: Text(s),
              selected: current == s,
              selectedColor: const Color(0xffdceeff),
              backgroundColor: Colors.white,
              onSelected: (_) => _updateView(() => set(s)))
      ]);

  void _restoreContact(Map d) {
    _contact = d['contactState'] ?? '신규접수';
    _callback = DateTime.tryParse('${d['callbackAt']}');
    _scope = d['workScope'] ?? '미정';
    _expansion = d['expansion'] ?? '미정';
    _budget.text = (d['budgetWon'] ?? '').toString();
  }

  Map<String, dynamic> get _contactData => {
        'contactState': _contact,
        'callbackAt': _callback?.toIso8601String(),
        'budgetWon': int.tryParse(_budget.text.replaceAll(',', '').trim()),
        'workScope': _scope,
        'expansion': _expansion
      };
}
