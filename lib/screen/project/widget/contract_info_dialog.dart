import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';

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

  Future<void> _saveContractData() async {
    setState(() => _saving = true);
    try {
      final est = _currentEstimate;
      final estId = est?['id']?.toString();
      if (estId == null || estId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('이 현장과 연동된 견적서가 없습니다. 견적서를 먼저 생성해 주세요.')),
          );
        }
        setState(() => _saving = false);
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
      final currentDoc = await docRef.get();
      final Map<String, dynamic> currentData = currentDoc.exists && currentDoc.data() != null
          ? Map<String, dynamic>.from(currentDoc.data()!)
          : {};

      await docRef.set({
        ...currentData,
        'contractData': contractMap,
        'updatedAt': ErpStore.serverTime,
      }, SetOptions(merge: true));

      widget.projectData['contractData'] = contractMap;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('납부 확인 및 계약 정보가 성공적으로 저장되었습니다.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildRow(String label, TextEditingController sCtrl, TextEditingController vCtrl, TextEditingController tCtrl, {TextEditingController? dCtrl, bool? confirmVal, ValueChanged<bool?>? onConfirm, bool readOnly = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 85, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Color(0xFF334155)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: sCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: vCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: tCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 6),
          if (dCtrl != null) ...[
            SizedBox(
              width: 145,
              child: TextField(
                controller: dCtrl,
                readOnly: true,
                onTap: () => _pickDate(dCtrl),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  hintText: '날짜선택',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today, size: 11),
                    onPressed: () => _pickDate(dCtrl),
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 149),
          ],
          const SizedBox(width: 6),
          if (confirmVal != null && onConfirm != null) ...[
            SizedBox(
              width: 52,
              child: Center(
                child: Checkbox(value: confirmVal, onChanged: onConfirm, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
              ),
            ),
          ] else ...[
            const SizedBox(width: 52),
          ]
        ],
      ),
    );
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
