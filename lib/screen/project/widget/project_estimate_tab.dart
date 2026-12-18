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

      if (mounted) {
        setState(() {
          _linkedEstimates = matched;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _s(dynamic v) => (v ?? '').toString();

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
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _linkedEstimates.length,
                      itemBuilder: (context, index) {
                        final est = _linkedEstimates[index];
                        final estId = est['id']?.toString() ?? '';
                        final totalSum = int.tryParse((est['payTotalSum'] ?? est['totalSum'] ?? 0).toString()) ?? 0;
                        final supplySum = int.tryParse((est['supplySum'] ?? est['supplyTotal'] ?? (totalSum / 1.1).round()).toString()) ?? 0;
                        final vatSum = int.tryParse((est['vatSum'] ?? est['vatTotal'] ?? (totalSum - supplySum)).toString()) ?? 0;
                        final dateStr = (est['createdAt'] ?? '').toString().split('T').first;
                        final customerName = est['customerName'] ?? '고객명 미지정';
                        final lines = (est['estimateLines'] ?? est['items'] ?? est['lines'] ?? []) as List;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 견적서 헤더 정보
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.description, size: 18, color: Color(0xFF2563EB)),
                                      const SizedBox(width: 8),
                                      Text('고객명: $customerName', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                                      const SizedBox(width: 16),
                                      Text('등록일: $dateStr', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(100, 32),
                                    ),
                                    onPressed: () => widget.onOpenEstimateEdit?.call(estId),
                                    icon: const Icon(Icons.edit, size: 14),
                                    label: const Text('견적서 수정하기', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              // 네모 박스 안에 견적서 내역 테이블 직접 렌더링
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
                              // 합계 요약 영역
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
                        );
                      },
                    ),
        ],
      ),
    );
  }
}
