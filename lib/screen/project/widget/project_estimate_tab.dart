import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_pdf_export.dart';

class ProjectEstimateTabContent extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final ValueChanged<String>? onOpenEstimateEdit;

  const ProjectEstimateTabContent({
    super.key,
    required this.projectData,
    this.onOpenEstimateEdit,
  });

  @override
  State<ProjectEstimateTabContent> createState() => _ProjectEstimateTabContentState();
}

class _ProjectEstimateTabContentState extends State<ProjectEstimateTabContent> {
  bool _loading = true;
  List<Map<String, dynamic>> _linkedEstimates = [];
  String? _selectedEstimateId;

  @override
  void initState() {
    super.initState();
    _loadLinkedEstimates();
  }

  String _parseDateStr(dynamic rawDate) {
    if (rawDate == null) return '';
    if (rawDate is String) return rawDate.split('T').first;
    if (rawDate is Timestamp) {
      try {
        return rawDate.toDate().toLocal().toIso8601String().split('T').first;
      } catch (_) {}
    }
    if (rawDate is Map) {
      final v = rawDate['_hoho_date'] ?? rawDate['value'];
      if (v is String) return v.split('T').first;
    }
    final s = rawDate.toString();
    if (s.startsWith('Instance of')) {
      return DateTime.now().toLocal().toIso8601String().split('T').first;
    }
    return s.split('T').first;
  }

  Future<void> _loadLinkedEstimates() async {
    setState(() => _loading = true);
    try {
      final projectId = widget.projectData['id']?.toString();
      final customerName = (widget.projectData['customerName'] ?? '').toString().trim();
      final address = (widget.projectData['address1'] ?? widget.projectData['address'] ?? '').toString().trim();

      final qs = await ErpStore.instance.collection('estimates').get();
      final matched = <Map<String, dynamic>>[];

      for (final doc in qs.docs) {
        final d = doc.data();
        if (d['isDeleted'] == true) continue;
        final estReceptionId = (d['receptionId'] ?? '').toString();
        final estCustomer = (d['customerName'] ?? '').toString().trim();
        final estAddress = (d['address'] ?? '').toString().trim();

        bool isMatch = false;
        if (projectId != null && projectId.isNotEmpty && estReceptionId == projectId) {
          isMatch = true;
        } else if (customerName.isNotEmpty && estCustomer == customerName) {
          if (address.isEmpty || estAddress.isEmpty || estAddress.contains(address) || address.contains(estAddress)) {
            isMatch = true;
          }
        }

        if (isMatch) {
          matched.add({'id': doc.id, ...d});
        }
      }

      // 버전(차수) 순으로 정렬
      matched.sort((a, b) {
        final vA = int.tryParse((a['version'] ?? a['revision'] ?? 1).toString()) ?? 1;
        final vB = int.tryParse((b['version'] ?? b['revision'] ?? 1).toString()) ?? 1;
        return vA.compareTo(vB);
      });

      if (mounted) {
        setState(() {
          _linkedEstimates = matched;
          if (_linkedEstimates.isNotEmpty && (_selectedEstimateId == null || !_linkedEstimates.any((e) => e['id'] == _selectedEstimateId))) {
            _selectedEstimateId = _linkedEstimates.first['id']?.toString();
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPreview(String estimateId) async {
    try {
      await openEstimatePdfWindow(estimateId: estimateId, customerMode: false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('견적서 미리보기 오류: $e')),
        );
      }
    }
  }

  void _openContractDialog() {
    showDialog(
      context: context,
      builder: (ctx) => ContractInfoDialog(
        linkedEstimates: _linkedEstimates,
        selectedEstimateId: _selectedEstimateId,
        projectData: widget.projectData,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('견적 및 계약 관리', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
              Row(
                children: [
                  if (_linkedEstimates.isNotEmpty)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        if (_selectedEstimateId != null) {
                          _openPreview(_selectedEstimateId!);
                        }
                      },
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text('견적서보기', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _openContractDialog,
                    icon: const Icon(Icons.description, size: 16),
                    label: const Text('계약정보 불러오기', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _loading
              ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
              : _linkedEstimates.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            const Icon(Icons.request_quote_outlined, size: 48, color: Colors.grey),
                            const SizedBox(height: 12),
                            const Text('이 현장과 연동된 기존 견적서가 없습니다.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
                            const SizedBox(height: 4),
                            Text('우측 상단의 [계약정보 불러오기]를 눌러 연동된 견적서를 불러오세요.', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 차수 선택 박스 (Dropdown)
                        Row(
                          children: [
                            const Text('견적 차수 선택: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedEstimateId,
                                  isDense: true,
                                  items: _linkedEstimates.map((est) {
                                    final id = est['id']?.toString() ?? '';
                                    final vNum = est['version'] ?? est['revision'] ?? 1;
                                    final vStr = vNum is Map ? (vNum['value'] ?? '1') : vNum.toString();
                                    final d = _parseDateStr(est['createdAt']);
                                    return DropdownMenuItem(
                                      value: id,
                                      child: Text('$vStr차 견적서 ($d)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                                    );
                                  }).toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _selectedEstimateId = v);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // ✅ 견적서 카드 뷰 (견적서보기 / 계약정보 불러오기 버튼 포함)
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _linkedEstimates.where((e) => e['id']?.toString() == _selectedEstimateId).length,
                          itemBuilder: (context, index) {
                            final est = _linkedEstimates.firstWhere((e) => e['id']?.toString() == _selectedEstimateId, orElse: () => _linkedEstimates.last);
                            final estId = est['id']?.toString() ?? '';
                            final vNum = est['version'] ?? est['revision'] ?? 1;
                            final totalSum = int.tryParse((est['estimateTotal'] ?? est['payTotalSum'] ?? est['totalSum'] ?? 0).toString()) ?? 0;
                            final dateStr = _parseDateStr(est['createdAt']);
                            final customerName = est['customerName'] ?? '고객명 미지정';

                            return Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.description_outlined, size: 18, color: Color(0xFF2563EB)),
                                          const SizedBox(width: 8),
                                          Text('$vNum차 견적서 (고객명: $customerName)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                                          const SizedBox(width: 16),
                                          Text('등록일: $dateStr', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text('총 견적금액: ${formatter.format(totalSum)}원 (부가세 포함)', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A))),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF2563EB),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        ),
                                        onPressed: () {
                                          if (widget.onOpenEstimateEdit != null) {
                                            widget.onOpenEstimateEdit!(estId);
                                          } else {
                                            _openPreview(estId);
                                          }
                                        },
                                        child: const Text('견적서 보기', style: TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 10),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF16A34A),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        ),
                                        onPressed: _openContractDialog,
                                        child: const Text('계약서 보기', style: TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
        ],
      ),
    );
  }
}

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
  // ✅ 최초견적서(1차)로 픽스
  late final String? _selectedEstId = widget.linkedEstimates.firstOrNull?['id']?.toString();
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
    return widget.linkedEstimates.firstOrNull; // 최초(1차) 견적서 픽스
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
      final estId = _currentEstimate?['id']?.toString();
      if (estId == null || estId.isEmpty) {
        throw StateError('최초 견적서 ID를 찾을 수 없습니다.');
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('계약 정보가 성공적으로 저장되었습니다.')));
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
          SizedBox(width: 100, child: TextField(controller: sCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 100, child: TextField(controller: vCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 100, child: TextField(controller: tCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 8),
          if (dCtrl != null) ...[
            SizedBox(width: 155, child: TextField(controller: dCtrl, decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 6), hintText: '날짜', suffixIcon: Icon(Icons.calendar_today, size: 11)))),
          ] else ...[
            const SizedBox(width: 159),
          ],
          const SizedBox(width: 8),
          if (confirmVal != null && onConfirm != null) ...[
            SizedBox(
              width: 32,
              child: Center(
                child: Checkbox(value: confirmVal, onChanged: onConfirm, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
              ),
            ),
          ] else ...[
            const SizedBox(width: 45),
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
        width: 760, // ✅ 가로 크기 축소
        height: 760,
        padding: const EdgeInsets.all(24),
        child: Column(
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
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 계약일자 & 계약 견적서 (최초 1차 견적서 고정)
                    Row(
                      children: [
                        const SizedBox(width: 130, child: Text('계약일자', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                        Expanded(
                          child: TextField(
                            controller: _contractDateController,
                            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8), suffixIcon: Icon(Icons.calendar_today, size: 13)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 12),
                    // 사이트 최종견적서 공개여부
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
                    // 사이트 사진 공개여부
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
                    // 자동계산
                    Row(
                      children: [
                        const SizedBox(width: 130, child: Text('자동계산', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                        Checkbox(value: _autoCalc, onChanged: (v) => setState(() => _autoCalc = v ?? true), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        const Text('자동계산', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 컴팩트하고 세련된 테이블 컨테이너 (수평 스크롤 지원으로 짤림 방지)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Container(
                        width: 700,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Column(
                          children: [
                            // 테이블 헤더
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(width: 85, child: Text('구분', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey))),
                                  const SizedBox(width: 4),
                                  SizedBox(width: 100, child: Text('공급가액', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                                  const SizedBox(width: 4),
                                  SizedBox(width: 100, child: Text('부가세', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                                  const SizedBox(width: 4),
                                  SizedBox(width: 100, child: Text('합계', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                                  const SizedBox(width: 8),
                                  SizedBox(width: 145, child: Text('납부예정일', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                                  const SizedBox(width: 8),
                                  SizedBox(width: 32, child: Text('수납확인', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Colors.grey), textAlign: TextAlign.center)),
                                ],
                              ),
                            ),
                            const Divider(height: 8),
                            _buildRow('최초 결제금액', _minPaySupply, _minPayVat, _minPayTotal, readOnly: true),
                            _buildRow('계약금', _contractSupply, _contractVat, _contractTotal, dCtrl: _contractDate, confirmVal: _contractConfirm, onConfirm: (v) => setState(() => _contractConfirm = v!)),
                            _buildRow('시작금', _startSupply, _startVat, _startTotal, dCtrl: _startDate, confirmVal: _startConfirm, onConfirm: (v) => setState(() => _startConfirm = v!)),
                            _buildRow('중도금1차', _mid1Supply, _mid1Vat, _mid1Total, dCtrl: _mid1Date, confirmVal: _mid1Confirm, onConfirm: (v) => setState(() => _mid1Confirm = v!)),
                            _buildRow('중도금2차', _mid2Supply, _mid2Vat, _mid2Total, dCtrl: _mid2Date, confirmVal: _mid2Confirm, onConfirm: (v) => setState(() => _mid2Confirm = v!)),
                            _buildRow('막대금', _finalSupply, _finalVat, _finalTotal, dCtrl: _finalDate, confirmVal: _finalConfirm, onConfirm: (v) => setState(() => _finalConfirm = v!)),
                            _buildRow('추가금', _extraSupply, _extraVat, _extraTotal),
                            _buildRow('막대금+추가금', _sumSupply, _sumVat, _sumTotal, readOnly: true),
                            _buildRow('최종합계', _totalSumSupply, _totalSumVat, _totalSumTotal, readOnly: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
