import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_form_screen_web.dart';
import 'package:hoho/screen/project/widget/contract_info_dialog.dart';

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
            _selectedEstimateId = _linkedEstimates.last['id']?.toString();
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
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
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: _openContractDialog,
                icon: const Icon(Icons.assignment_outlined, size: 16),
                label: const Text('계약서 보기', style: TextStyle(fontWeight: FontWeight.bold)),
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
                        // ✅ 수정견적서 폼(EstimateFormScreenWeb)을 탭 내부에 직접 인라인으로 렌더링!
                        Container(
                          height: 720,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: EstimateFormScreenWeb(
                              key: ValueKey(_selectedEstimateId),
                              estimateId: _selectedEstimateId!,
                              onBack: _loadLinkedEstimates,
                            ),
                          ),
                        ),
                      ],
                    ),
        ],
      ),
    );
  }
}
