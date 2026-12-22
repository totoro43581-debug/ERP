part of '../../reception_register_screen_web.dart';

extension _EstimateSelection on _ReceptionRegisterScreenWebState {
  Future<void> _loadEstimates() async {
    try {
      final revision = _lookupVersion;
      final name = _customerName.text.trim(), phone = digits(_phone1.text);
      if (name.isEmpty && phone.isEmpty && _contractEstimate == null) return;
      final matches = await _queries.lookup(phone, name: name, estimates: true, selected: _contractEstimate);
      if (!mounted || revision != _lookupVersion) return;
      _updateView(() => _estimateOptions = [
            for (final d in matches)
              (
                id: d['id'].toString(),
                title:
                    '[${d['customerName'] ?? '고객미정'} / ${_nf.format(d['estimateTotal'] ?? 0)}원 / ${WebListUtils.formatCreatedAt(d)}]',
                total: (d['estimateTotal'] as num?)?.toInt() ?? 0
              )
          ]);
    } catch (_) {}
  }

  void _applyEstimateById(String? estId) {
    if (estId == null || estId.isEmpty) return;
    final match = _estimateOptions.where((e) => e.id == estId).firstOrNull;
    if (match != null && _autoCalc) {
      _applyPaymentTotal(match.total);
    }
  }

  void _applyPaymentTotal(int total) {
      final supply = (total / 1.1).round();
      final vat = total - supply;
      _setMoney(_totalSupply, supply);
      _setMoney(_totalVat, vat);
      _setMoney(_totalSum, total);

      final deposit = (total * 0.10).round();
      final start = (total * 0.30).round();
      final mid1 = (total * 0.40).round();
      const mid2 = 0;
      final finalPay = total - (deposit + start + mid1 + mid2);

      _setMoney(_depositSupply, (deposit / 1.1).round());
      _setMoney(_depositVat, deposit - (deposit / 1.1).round());
      _setMoney(_depositSum, deposit);

      _setMoney(_startSupply, (start / 1.1).round());
      _setMoney(_startVat, start - (start / 1.1).round());
      _setMoney(_startSum, start);

      _setMoney(_mid1Supply, (mid1 / 1.1).round());
      _setMoney(_mid1Vat, mid1 - (mid1 / 1.1).round());
      _setMoney(_mid1Sum, mid1);

      _setMoney(_mid2Supply, 0);
      _setMoney(_mid2Vat, 0);
      _setMoney(_mid2Sum, 0);

      _setMoney(_finalSupply, (finalPay / 1.1).round());
      _setMoney(_finalVat, finalPay - (finalPay / 1.1).round());
      _setMoney(_finalSum, finalPay);
      _recalcTotalFromParts();
  }
}
