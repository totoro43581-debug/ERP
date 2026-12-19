import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';

part 'contract/contract_actions.dart';
part 'contract/payment_row.dart';

class ContractInfoDialog extends StatefulWidget {
  final List<Map<String, dynamic>> linkedEstimates;
  final String? selectedEstimateId;
  final Map<String, dynamic> projectData;

  const ContractInfoDialog({
    super.key,
    required this.linkedEstimates,
    required this.selectedEstimateId,
    required this.projectData,
  });

  @override
  State<ContractInfoDialog> createState() => _ContractInfoDialogState();
}

class _ContractInfoDialogState extends State<ContractInfoDialog> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

  // ✅ 선택된 견적서 또는 최초 1차 견적서 연동
  late final String? _selectedEstId = widget.selectedEstimateId ?? widget.linkedEstimates.firstOrNull?['id']?.toString();
  bool _autoCalc = true;
  String _siteEstimatePublic = '불가능';
  String _sitePhotoPublic = '불가능';
  bool _saving = false;

  final _contractDateController = TextEditingController(text: DateTime.now().toLocal().toIso8601String().split('T').first);

  final _minPaySupply = TextEditingController(text: '1,095,910');
  final _minPayVat = TextEditingController(text: '109,590');
  final _minPayTotal = TextEditingController(text: '1,205,500');

  final _contractSupply = TextEditingController(text: '109,591');
  final _contractVat = TextEditingController(text: '10,959');
  final _contractTotal = TextEditingController(text: '120,550');
  final _contractDate = TextEditingController(text: '2026-12-01');
  bool _contractConfirm = false;

  final _startSupply = TextEditingController(text: '328,773');
  final _startVat = TextEditingController(text: '32,877');
  final _startTotal = TextEditingController(text: '361,650');
  final _startDate = TextEditingController(text: '2026-12-10');
  bool _startConfirm = false;

  final _mid1Supply = TextEditingController(text: '438,364');
  final _mid1Vat = TextEditingController(text: '43,836');
  final _mid1Total = TextEditingController(text: '482,200');
  final _mid1Date = TextEditingController(text: '2026-12-20');
  bool _mid1Confirm = false;

  final _mid2Supply = TextEditingController(text: '');
  final _mid2Vat = TextEditingController(text: '');
  final _mid2Total = TextEditingController(text: '');
  final _mid2Date = TextEditingController(text: '');
  bool _mid2Confirm = false;

  final _finalSupply = TextEditingController(text: '219,182');
  final _finalVat = TextEditingController(text: '21,918');
  final _finalTotal = TextEditingController(text: '241,100');
  final _finalDate = TextEditingController(text: '2026-12-31');
  bool _finalConfirm = false;

  final _extraSupply = TextEditingController(text: '0');
  final _extraVat = TextEditingController(text: '0');
  final _extraTotal = TextEditingController(text: '0');

  final _sumSupply = TextEditingController(text: '29,849,818');
  final _sumVat = TextEditingController(text: '2,984,981');
  final _sumTotal = TextEditingController(text: '32,834,799');

  final _totalSumSupply = TextEditingController(text: '42,577,093');
  final _totalSumVat = TextEditingController(text: '4,257,707');
  final _totalSumTotal = TextEditingController(text: '46,834,800');

  @override
  void initState() {
    super.initState();
    _calculateExtraFromEstimate();

    final est = _currentEstimate;
    if (est != null && est['contractData'] is Map) {
      final contract = est['contractData'] as Map;
      _contractDateController.text = (contract['contractDate'] ?? _contractDateController.text).toString();
      _siteEstimatePublic = (contract['siteEstimatePublic'] ?? _siteEstimatePublic).toString();
      _sitePhotoPublic = (contract['sitePhotoPublic'] ?? _sitePhotoPublic).toString();
      _autoCalc = contract['autoCalc'] == true;

      // 저장된 마일스톤(체크박스, 날짜 등) 복원
      if (contract['milestones'] is List) {
        final ms = contract['milestones'] as List;
        for (final m in ms) {
          if (m is Map) {
            final name = m['name']?.toString();
            if (name == '계약금') {
              _contractDate.text = (m['date'] ?? _contractDate.text).toString();
              _contractConfirm = m['confirm'] == true;
            } else if (name == '시작금') {
              _startDate.text = (m['date'] ?? _startDate.text).toString();
              _startConfirm = m['confirm'] == true;
            } else if (name == '중도금1차') {
              _mid1Date.text = (m['date'] ?? _mid1Date.text).toString();
              _mid1Confirm = m['confirm'] == true;
            } else if (name == '중도금2차') {
              _mid2Date.text = (m['date'] ?? _mid2Date.text).toString();
              _mid2Confirm = m['confirm'] == true;
            } else if (name == '막대금') {
              _finalDate.text = (m['date'] ?? _finalDate.text).toString();
              _finalConfirm = m['confirm'] == true;
            }
          }
        }
      }
    } else {
      final contract = widget.projectData['contractData'];
      if (contract is Map) {
        _contractDateController.text = (contract['contractDate'] ?? _contractDateController.text).toString();
        _siteEstimatePublic = (contract['siteEstimatePublic'] ?? _siteEstimatePublic).toString();
        _sitePhotoPublic = (contract['sitePhotoPublic'] ?? _sitePhotoPublic).toString();
        _autoCalc = contract['autoCalc'] == true;
      }
    }
  }

  void _calculateExtraFromEstimate() {
    final est = _currentEstimate;
    if (est == null) return;
    int extraSup = 0;
    int extraV = 0;
    final groups = est['groups'];
    if (groups is Map) {
      for (final groupEntry in groups.entries) {
        final rows = groupEntry.value;
        if (rows is List) {
          for (final r in rows) {
            if (r is Map && r['isAdditional'] == true) {
              final isExcluded = r['isExcluded'] == true;
              if (!isExcluded) {
                final sup = int.tryParse((r['supply'] ?? r['amount'] ?? 0).toString()) ?? 0;
                final v = int.tryParse((r['vat'] ?? 0).toString()) ?? 0;
                extraSup += sup;
                extraV += v;
              }
            }
          }
        }
      }
    }
    final formatter = NumberFormat('#,###');
    _extraSupply.text = formatter.format(extraSup);
    _extraVat.text = formatter.format(extraV);
    _extraTotal.text = formatter.format(extraSup + extraV);

    final finalSup = int.tryParse(_finalSupply.text.replaceAll(',', '')) ?? 0;
    final finalV = int.tryParse(_finalVat.text.replaceAll(',', '')) ?? 0;
    final sumSup = finalSup + extraSup;
    final sumV = finalV + extraV;
    _sumSupply.text = formatter.format(sumSup);
    _sumVat.text = formatter.format(sumV);
    _sumTotal.text = formatter.format(sumSup + sumV);
  }

  Future<void> _pickDate(TextEditingController controller) async {
    DateTime initialDate = DateTime.tryParse(controller.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        controller.text = picked.toLocal().toIso8601String().split('T').first;
      });
    }
  }

  @override
  void dispose() {
    _contractDateController.dispose();
    _minPaySupply.dispose();
    _minPayVat.dispose();
    _minPayTotal.dispose();
    _contractSupply.dispose();
    _contractVat.dispose();
    _contractTotal.dispose();
    _contractDate.dispose();
    _startSupply.dispose();
    _startVat.dispose();
    _startTotal.dispose();
    _startDate.dispose();
    _mid1Supply.dispose();
    _mid1Vat.dispose();
    _mid1Total.dispose();
    _mid1Date.dispose();
    _mid2Supply.dispose();
    _mid2Vat.dispose();
    _mid2Total.dispose();
    _mid2Date.dispose();
    _finalSupply.dispose();
    _finalVat.dispose();
    _finalTotal.dispose();
    _finalDate.dispose();
    _extraSupply.dispose();
    _extraVat.dispose();
    _extraTotal.dispose();
    _sumSupply.dispose();
    _sumVat.dispose();
    _sumTotal.dispose();
    _totalSumSupply.dispose();
    _totalSumVat.dispose();
    _totalSumTotal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 760,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('계약 상세 정보 불러오기', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                IconButton(icon: const Icon(Icons.close, size: 20), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 130, child: Text('계약일자', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    Expanded(
                      child: TextField(
                        controller: _contractDateController,
                        readOnly: true,
                        onTap: () => _pickDate(_contractDateController),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today, size: 13),
                            onPressed: () => _pickDate(_contractDateController),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SizedBox(width: 130, child: Text('계약 견적서 (최초)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    Expanded(
                      child: TextField(
                        controller: TextEditingController(text: _currentEstimateText),
                        readOnly: true,
                        decoration: const InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: Color(0xFFF1F5F9),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const SizedBox(width: 180, child: Text('사이트 최종견적서 공개여부', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    Radio<String>(value: '공개가능', groupValue: _siteEstimatePublic, onChanged: (v) => setState(() => _siteEstimatePublic = v!), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    const Text('공개가능', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 16),
                    Radio<String>(value: '불가능', groupValue: _siteEstimatePublic, onChanged: (v) => setState(() => _siteEstimatePublic = v!), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    const Text('불가능', style: TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const SizedBox(width: 180, child: Text('사이트 사진 공개여부', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    Radio<String>(value: '공개가능', groupValue: _sitePhotoPublic, onChanged: (v) => setState(() => _sitePhotoPublic = v!), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    const Text('공개가능', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 16),
                    Radio<String>(value: '불가능', groupValue: _sitePhotoPublic, onChanged: (v) => setState(() => _sitePhotoPublic = v!), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    const Text('불가능', style: TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const SizedBox(width: 130, child: Text('자동계산', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                    Checkbox(value: _autoCalc, onChanged: (v) => setState(() => _autoCalc = v ?? true), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    const Text('자동계산', style: TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: 720,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(width: 85, child: Text('구분', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey))),
                            const SizedBox(width: 4),
                            SizedBox(width: 115, child: Text('공급가액', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                            const SizedBox(width: 4),
                            SizedBox(width: 115, child: Text('부가세', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                            const SizedBox(width: 4),
                            SizedBox(width: 115, child: Text('합계', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                            const SizedBox(width: 6),
                            SizedBox(width: 145, child: Text('납부예정일', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                            const SizedBox(width: 6),
                            SizedBox(width: 52, child: Text('수납확인', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                          ],
                        ),
                      ),
                      const Divider(height: 6),
                      _buildRow('최초 결제금액', _minPaySupply, _minPayVat, _minPayTotal, readOnly: true),
                      _buildRow('계약금', _contractSupply, _contractVat, _contractTotal, dCtrl: _contractDate, confirmVal: _contractConfirm, onConfirm: (v) => setState(() => _contractConfirm = v!)),
                      _buildRow('시작금', _startSupply, _startVat, _startTotal, dCtrl: _startDate, confirmVal: _startConfirm, onConfirm: (v) => setState(() => _startConfirm = v!)),
                      _buildRow('중도금1차', _mid1Supply, _mid1Vat, _mid1Total, dCtrl: _mid1Date, confirmVal: _mid1Confirm, onConfirm: (v) => setState(() => _mid1Confirm = v!)),
                      _buildRow('중도금2차', _mid2Supply, _mid2Vat, _mid2Total, dCtrl: _mid2Date, confirmVal: _mid2Confirm, onConfirm: (v) => setState(() => _mid2Confirm = v!)),
                      _buildRow('막대금', _finalSupply, _finalVat, _finalTotal, dCtrl: _finalDate, confirmVal: _finalConfirm, onConfirm: (v) => setState(() => _finalConfirm = v!)),
                      _buildRow('추가금', _extraSupply, _extraVat, _extraTotal, readOnly: true),
                      _buildRow('막대금+추가금', _sumSupply, _sumVat, _sumTotal, readOnly: true),
                      _buildRow('최종합계', _totalSumSupply, _totalSumVat, _totalSumTotal, readOnly: true),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _saving ? null : _saveContractData,
                  child: Text(_saving ? '저장중...' : '저장', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
