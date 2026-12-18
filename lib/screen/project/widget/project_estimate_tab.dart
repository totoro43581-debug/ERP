import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_pdf_export.dart';

class ProjectEstimateTabContent extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const ProjectEstimateTabContent({
    super.key,
    required this.projectData,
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

  Future<void> _openPreview(String estimateId, bool customerMode) async {
    try {
      await openEstimatePdfWindow(estimateId: estimateId, customerMode: customerMode);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('견적서 미리보기 오류: $e')),
        );
      }
    }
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
                        final dateStr = (est['createdAt'] ?? '').toString().split('T').first;
                        final customerName = est['customerName'] ?? '고객명 미지정';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.description_outlined, size: 16, color: Color(0xFF2563EB)),
                                      const SizedBox(width: 8),
                                      Text('고객명: $customerName', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                                      const SizedBox(width: 12),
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
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF2563EB),
                                      side: const BorderSide(color: Color(0xFF2563EB)),
                                    ),
                                    onPressed: () => _openPreview(estId, true),
                                    child: const Text('견적서 보기'),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF16A34A),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('계약서 화면으로 연결됩니다.')),
                                      );
                                    },
                                    child: const Text('계약서 보기'),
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
    );
  }
}
