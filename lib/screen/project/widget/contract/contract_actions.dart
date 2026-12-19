part of '../contract_info_dialog.dart';

extension _ContractActions on _ContractInfoDialogState {
  Map<String, dynamic>? get _currentEstimate {
    if (widget.linkedEstimates.isEmpty) return null;
    if (_selectedEstId != null) {
      return widget.linkedEstimates.where((e) => e['id']?.toString() == _selectedEstId).firstOrNull ?? widget.linkedEstimates.firstOrNull;
    }
    return widget.linkedEstimates.firstOrNull;
  }

  String get _currentEstimateText {
    final est = _currentEstimate;
    if (est == null) return '연동된 견적서 없음';
    final vNum = est['version'] ?? est['revision'] ?? 1;
    final vStr = vNum is Map ? (vNum['value'] ?? '1') : vNum.toString();
    final cust = est['customerName']?.toString() ?? '';
    final tot = est['estimateTotal'] ?? est['payTotalSum'] ?? 0;
    final rawDate = est['createdAt'];
    String dStr = '';
    if (rawDate is String) {
      dStr = rawDate.split('T').first;
    } else if (rawDate is Map && rawDate['_hoho_date'] is String) {
      try {
        dStr = rawDate['_hoho_date'].toString().split('T').first;
      } catch (_) {}
    } else {
      dStr = DateTime.now().toLocal().toIso8601String().split('T').first;
    }
    return '[$cust / ${tot}원 / $dStr] ($vStr차)';
  }

  // ✅ 납부 체크 및 계약 정보 저장 기능 활성화
  Future<void> _saveContractData() async {
    _updateView(() => _saving = true);
    try {
      final est = _currentEstimate;
      final estId = est?['id']?.toString();
      if (estId == null || estId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이 현장과 연동된 견적서가 없습니다. 견적서를 먼저 생성해 주세요.')),
          );
        }
        _updateView(() => _saving = false);
        return;
      }

      final contractMap = {
        'contractDate': _contractDateController.text.trim(),
        'estimateId': estId,
        'siteEstimatePublic': _siteEstimatePublic,
        'sitePhotoPublic': _sitePhotoPublic,
        'autoCalc': _autoCalc,
        'milestones': [
          {'name': '최초 결제금액', 'supply': _minPaySupply.text, 'vat': _minPayVat.text, 'total': _minPayTotal.text},
          {'name': '계약금', 'supply': _contractSupply.text, 'vat': _contractVat.text, 'total': _contractTotal.text, 'date': _contractDate.text, 'confirm': _contractConfirm},
          {'name': '시작금', 'supply': _startSupply.text, 'vat': _startVat.text, 'total': _startTotal.text, 'date': _startDate.text, 'confirm': _startConfirm},
          {'name': '중도금1차', 'supply': _mid1Supply.text, 'vat': _mid1Vat.text, 'total': _mid1Total.text, 'date': _mid1Date.text, 'confirm': _mid1Confirm},
          {'name': '중도금2차', 'supply': _mid2Supply.text, 'vat': _mid2Vat.text, 'total': _mid2Total.text, 'date': _mid2Date.text, 'confirm': _mid2Confirm},
          {'name': '막대금', 'supply': _finalSupply.text, 'vat': _finalVat.text, 'total': _finalTotal.text, 'date': _finalDate.text, 'confirm': _finalConfirm},
          {'name': '추가금', 'supply': _extraSupply.text, 'vat': _extraVat.text, 'total': _extraTotal.text},
          {'name': '막대금+추가금', 'supply': _sumSupply.text, 'vat': _sumVat.text, 'total': _sumTotal.text},
          {'name': '최종합계', 'supply': _totalSumSupply.text, 'vat': _totalSumVat.text, 'total': _totalSumTotal.text},
        ],
        'updatedAt': ErpStore.serverTime,
      };

      final docRef = ErpStore.instance.collection('estimates').doc(estId);
      await docRef.update({
        'contractData': contractMap,
        'updatedAt': ErpStore.serverTime,
      });

      widget.projectData['contractData'] = contractMap;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('납부 확인 및 계약 정보가 성공적으로 저장되었습니다.')),
        );
        // ✅ 저장 후 팝업창 닫히지 않고 유지
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('저장 실패: $e')),
        );
      }
    } finally {
      if (mounted) _updateView(() => _saving = false);
    }
  }

}
