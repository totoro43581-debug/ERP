import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';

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

      // 버전(차수) 순으로 정렬 (1차, 2차, ...)
      matched.sort((a, b) {
        final vA = int.tryParse((a['version'] ?? a['revision'] ?? 1).toString()) ?? 1;
        final vB = int.tryParse((b['version'] ?? b['revision'] ?? 1).toString()) ?? 1;
        return vA.compareTo(vB);
      });

      if (mounted) {
        setState(() {
          _linkedEstimates = matched;
          if (_linkedEstimates.isNotEmpty && (_selectedEstimateId == null || !_linkedEstimates.any((e) => e['id'] == _selectedEstimateId))) {
            _selectedEstimateId = _linkedEstimates.last['id']?.toString(); // 기본적으로 가장 최신 차수 선택
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createNewRevision(Map<String, dynamic> sourceEstimate) async {
    try {
      final existingVersions = _linkedEstimates.map((e) => int.tryParse((e['version'] ?? e['revision'] ?? 1).toString()) ?? 1).toList();
      final maxVersion = existingVersions.isNotEmpty ? existingVersions.reduce((a, b) => a > b ? a : b) : 1;
      final newVersion = maxVersion + 1;

      final newData = Map<String, dynamic>.from(sourceEstimate);
      newData.remove('id');
      newData['version'] = newVersion;
      newData['revision'] = newVersion;
      newData['title'] = '${newVersion}차 견적서';
      newData['createdAt'] = ErpStore.serverTime;
      newData['updatedAt'] = ErpStore.serverTime;

      final docRef = await ErpStore.instance.collection('estimates').add(newData);
      await docRef.update({'id': docRef.id});

      await _loadLinkedEstimates();
      setState(() {
        _selectedEstimateId = docRef.id;
      });

      if (widget.onOpenEstimateEdit != null) {
        widget.onOpenEstimateEdit!(docRef.id);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${newVersion}차 견적서(복사본)가 생성되었습니다. 수정 후 저장하세요.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('새 차수 생성 오류: $e')),
        );
      }
    }
  }

  String _s(dynamic v) => (v ?? '').toString();

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');
    final selectedEst = _linkedEstimates.firstWhere(
      (e) => e['id']?.toString() == _selectedEstimateId,
      orElse: () => _linkedEstimates.isNotEmpty ? _linkedEstimates.first : {},
    );

    final estId = selectedEst['id']?.toString() ?? '';
    final versionNum = selectedEst['version'] ?? selectedEst['revision'] ?? 1;
    final totalSum = int.tryParse((selectedEst['payTotalSum'] ?? selectedEst['totalSum'] ?? 0).toString()) ?? 0;
    final supplySum = int.tryParse((selectedEst['supplySum'] ?? selectedEst['supplyTotal'] ?? (totalSum / 1.1).round()).toString()) ?? 0;
    final vatSum = int.tryParse((selectedEst['vatSum'] ?? selectedEst['vatTotal'] ?? (totalSum - supplySum)).toString()) ?? 0;
    final dateStr = (selectedEst['createdAt'] ?? '').toString().split('T').first;
    final customerName = selectedEst['customerName'] ?? '고객명 미지정';
    final lines = (selectedEst['estimateLines'] ?? selectedEst['items'] ?? selectedEst['lines'] ?? []) as List;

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
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      onPressed: () => _createNewRevision(selectedEst),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('새 차수(복사) 견적 만들기', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onPressed: _loadLinkedEstimates,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('기존 견적서 불러오기', style: TextStyle(fontWeight: FontWeight.bold)),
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
                            Text('우측 상단의 [기존 견적서 불러오기]를 눌러 연동된 견적서를 불러오세요.', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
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
                                    final d = (est['createdAt'] ?? '').toString().split('T').first;
                                    return DropdownMenuItem(
                                      value: id,
                                      child: Text('$vNum차 견적서 ($d)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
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
                        // 선택된 차수의 견적서 네모 박스
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.description, size: 18, color: Color(0xFF2563EB)),
                                      const SizedBox(width: 8),
                                      Text('$versionNum차 견적서 (고객명: $customerName)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                                      const SizedBox(width: 16),
                                      Text('등록일: $dateStr', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(120, 32),
                                    ),
                                    onPressed: () => widget.onOpenEstimateEdit?.call(estId),
                                    icon: const Icon(Icons.edit, size: 14),
                                    label: Text('$versionNum차 수정하기', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              const Text('📋 견적 상세 내역', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: lines.isEmpty
                                    ? const Padding(
                                        padding: EdgeInsets.all(20),
                                        child: Center(child: Text('등록된 견적 상세 품목이 없습니다.', style: TextStyle(color: Colors.grey, fontSize: 12))),
                                      )
                                    : SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: DataTable(
                                          headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
                                          headingRowHeight: 36,
                                          dataRowMinHeight: 32,
                                          dataRowMaxHeight: 38,
                                          columns: const [
                                            DataColumn(label: Text('공종', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                            DataColumn(label: Text('품명 / 규격', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                            DataColumn(label: Text('수량', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                            DataColumn(label: Text('단가', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                            DataColumn(label: Text('공급가액', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                                          ],
                                          rows: lines.map((l) {
                                            final m = l is Map ? Map<String, dynamic>.from(l) : <String, dynamic>{};
                                            final cat = _s(m['category'] ?? m['subCategory']);
                                            final name = _s(m['name'] ?? m['itemName'] ?? m['title']);
                                            final qty = double.tryParse(_s(m['qty'] ?? m['quantity'])) ?? 1.0;
                                            final unitPrice = double.tryParse(_s(m['unitPrice'] ?? m['price'])) ?? 0.0;
                                            final supply = (qty * unitPrice).round();

                                            return DataRow(cells: [
                                              DataCell(Text(cat, style: const TextStyle(fontSize: 12))),
                                              DataCell(Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                                              DataCell(Text(qty.toStringAsFixed(qty.truncate() == qty ? 0 : 1), style: const TextStyle(fontSize: 12))),
                                              DataCell(Text(formatter.format(unitPrice), style: const TextStyle(fontSize: 12))),
                                              DataCell(Text(formatter.format(supply), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)))),
                                            ]);
                                          }).toList(),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFBFDBFE)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text('공급가액: ${formatter.format(supplySum)}원', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                    const SizedBox(width: 16),
                                    Text('부가세(VAT): ${formatter.format(vatSum)}원', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                    const SizedBox(width: 16),
                                    Text('총 견적금액: ${formatter.format(totalSum)}원', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
        ],
      ),
    );
  }
}
