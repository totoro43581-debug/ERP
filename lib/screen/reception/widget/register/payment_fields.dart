part of '../../reception_register_screen_web.dart';

extension _PaymentFields on _ReceptionRegisterScreenWebState {
  // ===================================================================
  // ✅ 수정4차(계약상세) helpers
  // ===================================================================

  Widget _twoRadio({
    required String left,
    required String right,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Row(
      children: [
        _miniRadio(left, value, onChanged),
        const SizedBox(width: 18),
        _miniRadio(right, value, onChanged, checkedIcon: true),
      ],
    );
  }

  Widget _miniRadio(
      String label,
      String group,
      ValueChanged<String> onChanged, {
        bool checkedIcon = false,
      }) {
    final selected = group == label;
    return InkWell(
      onTap: () => onChanged(label),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: selected ? (widget.contractOnly ? const Color(0xFF285B51) : Colors.black) : Colors.black45,
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }

  Widget _paymentGap() => widget.contractOnly
      ? const SizedBox(width: 8, height: 36, child: VerticalDivider(width: 8, thickness: 1, color: Color(0xFFDDE5E3)))
      : const SizedBox(width: 8);

  Widget _paymentColumnHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFF285B51), borderRadius: BorderRadius.zero),
      child: Row(children: [
        for (final label in ['공급가액', '부가세', '합계', '결제일']) ...[
          Expanded(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500))),
          const SizedBox(width: 8, height: 20, child: VerticalDivider(width: 8, thickness: 1, color: Color(0xFF829994))),
        ],
        const SizedBox(width: 74, child: Text('입금 확인', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 13))),
      ]),
    );
  }

  // 공급가/부가세/합계 3칸(스크린샷 스타일)
  Widget _money3({
    required TextEditingController supply,
    required TextEditingController vat,
    required TextEditingController sum,
    required VoidCallback onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: _moneyTf(supply, onChanged)),
        _paymentGap(),
        Expanded(child: _moneyTf(vat, onChanged, readOnlyIfAuto: true)),
        _paymentGap(),
        Expanded(child: _moneyTf(sum, onChanged, readOnlyIfAuto: true)),
        if (widget.contractOnly) ...[_paymentGap(), const Expanded(child: SizedBox()), _paymentGap(), const SizedBox(width: 74)],
      ],
    );
  }

  Widget _payRow({
    required TextEditingController supply,
    required TextEditingController vat,
    required TextEditingController sum,
    required GlobalKey dateKey,
    required DateTime? date,
    required ValueChanged<DateTime> onPickDate,
    required bool checked,
    required ValueChanged<bool> onChecked,
    required VoidCallback onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: _moneyTf(supply, onChanged)),
        _paymentGap(),
        Expanded(child: _moneyTf(vat, onChanged, readOnlyIfAuto: true)),
        _paymentGap(),
        Expanded(child: _moneyTf(sum, onChanged, readOnlyIfAuto: true)),
        _paymentGap(),
        Expanded(
          child: _dateFieldAnchor(
            anchorKey: dateKey,
            text: date == null ? '' : DateFormat('yyyy-MM-dd').format(date),
            hint: '날짜 선택',
            onTap: () => _openSingleDatePicker(
              anchorKey: dateKey,
              initial: date,
              onPicked: onPickDate,
            ),
          ),
        ),
        _paymentGap(),
        SizedBox(
          width: 74,
          child: Row(
            children: [
              Checkbox(value: checked, onChanged: (v) => onChecked(v ?? false)),
              const Text('확인'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _moneyTf(
      TextEditingController c,
      VoidCallback onChanged, {
        bool readOnlyIfAuto = false,
      }) {
    return TextField(
      controller: c,
      textAlign: widget.contractOnly ? TextAlign.right : TextAlign.start,
      style: widget.contractOnly ? TextStyle(fontSize: 14, color: const Color(0xFF202826), fontWeight: [ _totalSum, _depositSum, _startSum, _mid1Sum, _mid2Sum, _finalSum ].contains(c) ? FontWeight.w600 : FontWeight.w400) : null,
      readOnly: readOnlyIfAuto ? _autoCalc : false,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _decoration(),
      onChanged: (_) {
        _formatMoney(c);
        onChanged();
      },
    );
  }

  void _formatMoney(TextEditingController c) {
    final raw = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return;
    final n = int.tryParse(raw) ?? 0;
    final formatted = _nf.format(n);
    if (c.text != formatted) {
      c.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  int _moneyToInt(TextEditingController c) {
    final raw = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(raw) ?? 0;
  }

  void _setMoney(TextEditingController c, int v) {
    c.text = v <= 0 ? '' : _nf.format(v);
  }

  // 한 줄(공급가) 기준으로 vat/합계 자동계산
  void _recalcRow(TextEditingController supply, TextEditingController vat, TextEditingController sum) {
    final s = _moneyToInt(supply);
    final v = (s * 0.1).round();
    final t = s + v;
    _setMoney(vat, v);
    _setMoney(sum, t);
  }

  void _recalcAll() {
    if (!_autoCalc) return;
    _recalcTotalFromParts();
  }

  void _distributeTotal() {
    if (!_autoCalc) return;
    _recalcRow(_totalSupply, _totalVat, _totalSum);
    final total = _moneyToInt(_totalSum);
    _applyPaymentTotal(total);
  }

  // 분할금(계약금~막대금) 합계로 최초 결제금액 자동 반영(원하신 화면 느낌 유지)
  void _recalcTotalFromParts() {
    if (!_autoCalc) return;

    final supplySum =
        _moneyToInt(_depositSupply) +
            _moneyToInt(_startSupply) +
            _moneyToInt(_mid1Supply) +
            _moneyToInt(_mid2Supply) +
            _moneyToInt(_finalSupply);

    final vatSum =
        _moneyToInt(_depositVat) +
            _moneyToInt(_startVat) +
            _moneyToInt(_mid1Vat) +
            _moneyToInt(_mid2Vat) +
            _moneyToInt(_finalVat);

    final totalSum =
        _moneyToInt(_depositSum) +
            _moneyToInt(_startSum) +
            _moneyToInt(_mid1Sum) +
            _moneyToInt(_mid2Sum) +
            _moneyToInt(_finalSum);

    _setMoney(_totalSupply, supplySum);
    _setMoney(_totalVat, vatSum);
    _setMoney(_totalSum, totalSum);
  }

}
