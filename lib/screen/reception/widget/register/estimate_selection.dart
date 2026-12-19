part of '../../reception_register_screen_web.dart';

extension _EstimateSelection on _ReceptionRegisterScreenWebState {
  Future<void> _loadEstimates() async {
    try {
      final snap = await ErpStore.instance.collection('estimates').get();
      final list = <({String id, String title, int total})>[];
      final currentName = _customerName.text.trim().toLowerCase();
      final currentPhone = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '');

      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['isDeleted'] == true) continue;
        final name = data['customerName']?.toString() ?? '고객미정';
        final phone = (data['phone']?.toString() ?? data['phone1']?.toString() ?? '').replaceAll(RegExp(r'[^0-9]'), '');
        final total = (data['estimateTotal'] as num?)?.toInt() ?? 0;

        bool matches = true;
        if (currentName.isNotEmpty || currentPhone.isNotEmpty) {
          bool nameMatch = currentName.isNotEmpty && name.toLowerCase().contains(currentName);
          bool phoneMatch = currentPhone.isNotEmpty && phone.contains(currentPhone);
          matches = nameMatch || phoneMatch;
        }

        if (matches) {
          final createdAt = WebListUtils.formatCreatedAt(data);
          final title = '[$name / ${_nf.format(total)}원 / $createdAt]';
          list.add((id: doc.id, title: title, total: total));
        }
      }
      if (mounted) {
        _updateView(() {
          _estimateOptions = list;
        });
      }
    } catch (_) {}
  }

  void _applyEstimateById(String? estId) {
    if (estId == null || estId.isEmpty) return;
    final match = _estimateOptions.where((e) => e.id == estId).firstOrNull;
    if (match != null && _autoCalc) {
      final total = match.total;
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
    }
  }
}
