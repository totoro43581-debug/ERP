part of '../../reception_register_screen_web.dart';

extension _DatesAndActions on _ReceptionRegisterScreenWebState {
  List<Widget> _datesAndActions(TextStyle labelStyle) => [
        // 평수
        _row(
          '평수',
          labelStyle,
          child: _tf(
            _area,
            hint: '평수',
            inputType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        _divider(),

        // 공실여부
        _row(
          '공실여부',
          labelStyle,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: _emptyOptions
                .map(
                  (e) => _radioChip(
                    groupValue: _emptyStatus,
                    value: e,
                    onChanged: (v) => _updateView(() => _emptyStatus = v),
                    label: e,
                  ),
                )
                .toList(),
          ),
        ),
        _divider(),

        // 시공예정일(기간)
        _row(
          '시공예정일',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _dateFieldAnchor(
                  anchorKey: _keyConstruct,
                  text: _constructRange == null
                      ? ''
                      : '${DateFormat('yyyy-MM-dd').format(_constructRange!.start)} ~ '
                          '${DateFormat('yyyy-MM-dd').format(_constructRange!.end)}',
                  hint: '시공예정일(시작~종료)',
                  onTap: () => _showRangePopoverSynced(
                    anchorKey: _keyConstruct,
                    initial: _constructRange,
                    onPicked: (r) => _updateView(() => _constructRange = r),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _resetButton(onPressed: () => _updateView(() => _constructRange = null)),
            ],
          ),
        ),
        _divider(),

        // 입주예정일(단일)
        _row(
          '입주예정일',
          labelStyle,
          child: Row(
            children: [
              Expanded(
                child: _dateFieldAnchor(
                  anchorKey: _keyMoveIn,
                  text: _moveInDate == null ? '' : DateFormat('yyyy-MM-dd').format(_moveInDate!),
                  hint: '입주예정일',
                  onTap: () => _openSingleDatePicker(
                    anchorKey: _keyMoveIn,
                    initial: _moveInDate,
                    onPicked: (d) => _updateView(() => _moveInDate = d),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _resetButton(onPressed: () => _updateView(() => _moveInDate = null)),
            ],
          ),
        ),
        _divider(),

        ..._requestFields(labelStyle),
        // (등록폼 전용) 상담 예약/방법
        if (!_isEdit) ...[
          _row(
            '상담방법',
            labelStyle,
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              children: _consultMethods
                  .map(
                    (e) => _radioChip(
                      groupValue: _consultMethod,
                      value: e,
                      onChanged: (v) => _updateView(() => _consultMethod = v),
                      label: e,
                    ),
                  )
                  .toList(),
            ),
          ),
          _divider(),
          _row(
            '상담예약일',
            labelStyle,
            child: Row(
              children: [
                Expanded(
                  child: _dateFieldAnchor(
                    anchorKey: _keyReserve,
                    text: _reservationDate == null
                        ? ''
                        : '${DateFormat('yyyy-MM-dd').format(_reservationDate!)} '
                            '${CalendarUtils.two(_reservationHour)}:${CalendarUtils.two(_reservationMinute)}',
                    hint: '상담예약일시',
                    onTap: () => _openDateTimePicker(
                      anchorKey: _keyReserve,
                      initialDate: _reservationDate,
                      initialHour: _reservationHour,
                      initialMinute: _reservationMinute,
                      onPicked: (d, h, m) {
                        _updateView(() {
                          _reservationDate = d;
                          _reservationHour = h;
                          _reservationMinute = m;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _resetButton(
                  onPressed: () {
                    _updateView(() {
                      _reservationDate = null;
                      _reservationHour = 14;
                      _reservationMinute = 30;
                    });
                  },
                ),
              ],
            ),
          ),
          _divider(),
        ],

        ..._customerFields(labelStyle),
        if (!_isEdit) Text(_draftNotice, style: Theme.of(context).textTheme.bodySmall),
        if (_isEdit) _row('최초상담자', labelStyle, child: Text(_firstCounselor)),
        const SizedBox(height: 18),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('작성 취소 확인'),
                          content: Text(_isEdit
                              ? '저장하지 않은 수정 내용이 사라집니다. 취소하시겠습니까?'
                              : '작성 내용과 임시저장이 삭제됩니다. 취소하시겠습니까?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('계속 작성')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('작성 취소')),
                          ],
                        ),
                      );
                      if (confirmed != true || !mounted || _saving) return;
                      _clearDraft();
                      widget.onCancel();
                    },
              child: Text(_isEdit ? '수정취소' : '접수취소'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: !_saving ? _submit : null,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? '수정완료' : '접수등록'),
            ),
          ],
        ),
      ];
}
