part of '../../reception_register_screen_web.dart';

extension _CustomerAddress on _ReceptionRegisterScreenWebState {
  List<Widget> _customerAddress(TextStyle labelStyle) => [
        // 유형
        _row(
          '유형',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _types
                .map(
                  (e) => _radioChip(
                groupValue: _type,
                value: e,
                onChanged: (v) => _updateView(() => _type = v),
                label: e,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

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

        // 간편지역
        _row(
          '간편지역',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _regions
                .map(
                  (e) => _radioChip(
                groupValue: _region,
                value: e,
                onChanged: (v) => _updateView(() => _region = v),
                label: e,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 지점
        _row(
          '지점',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _branches
                .map(
                  (e) => _radioChip(
                groupValue: _branch,
                value: e,
                onChanged: (v) => _updateView(() => _branch = v),
                label: e,
                selectedColor: Colors.black,
              ),
            )
                .toList(),
          ),
        ),
        _divider(),

        // 프로젝트명
        _row(
          '프로젝트명',
          labelStyle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: _openKakaoPopup,
                behavior: HitTestBehavior.opaque,
                child: AbsorbPointer(
                  absorbing: false,
                  child: _tf(
                    _projectNameController,
                    hint: '아파트명/빌딩-상가명/동',
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '- 아파트 동/호수 및 번지 정보를 입력하지 마세요!!',
                style: TextStyle(color: Colors.black, fontSize: 12),
              ),
            ],
          ),
        ),
        _divider(),

        // 주소
        _row(
          '주소',
          labelStyle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('reception-address'),
                      controller: _address1Controller,
                      readOnly: true,
                      enableInteractiveSelection: true,
                      mouseCursor: SystemMouseCursors.text,
                      decoration: _decoration(hintText: '주소1 (자동: 도로명주소 (빌딩명))'),
                      onTap: () {
                        if (_address1Controller.text.isEmpty) _openKakaoPopup();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: OutlinedButton(
                      onPressed: _openKakaoPopup,
                      child: const Text('주소검색'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _tf(
                _address2Controller,
                hint: '주소2 (상세주소: 동/호, 번지 등 직접 입력)',
              ),
              const SizedBox(height: 6),
              const Text(
                '- 상세주소에 동/호수 및 번지를 입력하세요.',
                style: TextStyle(color: Colors.black, fontSize: 12),
              ),
              if (_showAddrHint)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    '팝업에서 주소 선택 후 자동 입력됩니다.',
                    style: TextStyle(fontSize: 12, color: Colors.black),
                  ),
                ),
            ],
          ),
        ),
        _divider(),
      ];
}
