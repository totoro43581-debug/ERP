part of '../../reception_register_screen_web.dart';

extension _ConsultationRounds on _ReceptionRegisterScreenWebState {
  List<Widget> _consultationRounds(TextStyle labelStyle) => [


        // (수정폼 전용) 상담 차수 섹션
        if (_isEdit && !(_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료')) ...[
          _row(
            '상담 차수',
            labelStyle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1차(기존 예약일시 + 상담방법 묶음)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      width: 40,
                      child: Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          '1차',
                          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _dateFieldAnchor(
                            anchorKey: _keyReserve,
                            text: _reservationDate == null
                                ? ''
                                : '${DateFormat('yyyy-MM-dd').format(_reservationDate!)} '
                                '${CalendarUtils.two(_reservationHour)}:${CalendarUtils.two(_reservationMinute)}',
                            hint: '상담일시 선택',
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
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 32,
                            child: OutlinedButton(
                              onPressed: () {
                                _updateView(() {
                                  _reservationDate = null;
                                  _reservationHour = 14;
                                  _reservationMinute = 30;
                                });
                              },
                              child: const Text('초기화', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: _menuField<String>(
                        label: '상담방법',
                        value: _consultMethod ?? _consultMethods.first,
                        items: _consultMethods,
                        toText: (v) => v,
                        onSelected: (v) => _updateView(() => _consultMethod = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // (추가 차수 리스트)
                ...List.generate(_rounds.length, (i) {
                  final r = _rounds[i];
                  final key = _roundKeys[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFDCEEFF)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${i + 2}차',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: _dateFieldAnchor(
                            anchorKey: key,
                            text: DateFormat('yyyy-MM-dd HH:mm').format(r.date),
                            hint: '날짜/시간',
                            onTap: () => _openDateTimePicker(
                              anchorKey: key,
                              initialDate: DateTime(r.date.year, r.date.month, r.date.day),
                              initialHour: r.date.hour,
                              initialMinute: r.date.minute,
                              onPicked: (d, h, m) {
                                _updateView(() {
                                  r.date = DateTime(d.year, d.month, d.day, h, m);
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: _menuField<String>(
                            label: '상담방법',
                            value: r.method,
                            items: _consultMethods,
                            toText: (v) => v,
                            onSelected: (v) => _updateView(() => r.method = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: '삭제',
                          onPressed: () => _removeRound(i),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  );
                }),

                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _addRound,
                    icon: const Icon(Icons.add),
                    label: const Text('차수 추가'),
                  ),
                ),
              ],
            ),
          ),
          _divider(),
        ],
      ];
}
