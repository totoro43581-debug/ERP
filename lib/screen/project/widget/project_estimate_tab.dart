import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_database.dart';
import 'package:hoho/screen/estimate/estimate_amount.dart';
import 'package:hoho/screen/estimate/estimate_content.dart';
import 'package:hoho/screen/estimate/estimate_header.dart';
import 'package:hoho/screen/estimate/estimate_summary.dart';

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

  Map<String, dynamic>? _activeEstimateData;
  EstimateDraft? _draft;
  EstimateManager? _manager;
  bool _saving = false;
  bool _dirty = false;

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

      // 버전(차수) 순으로 정렬
      matched.sort((a, b) {
        final vA = int.tryParse((a['version'] ?? a['revision'] ?? 1).toString()) ?? 1;
        final vB = int.tryParse((b['version'] ?? b['revision'] ?? 1).toString()) ?? 1;
        return vA.compareTo(vB);
      });

      if (mounted) {
        setState(() {
          _linkedEstimates = matched;
          if (_linkedEstimates.isNotEmpty) {
            _selectedEstimateId ??= _linkedEstimates.last['id']?.toString();
            _setActiveEstimate(_selectedEstimateId!);
          } else {
            _activeEstimateData = null;
            _draft = null;
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setActiveEstimate(String id) async {
    try {
      final data = await EstimateDatabase.read(id);
      final lines = data['estimateLines'] ?? const [];
      setState(() {
        _selectedEstimateId = id;
        _activeEstimateData = data;
        _draft = EstimateDraft(lines);
        _dirty = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('견적서 불러오기 실패: $e')),
        );
      }
    }
  }

  Future<void> _saveEstimate({bool asNewRevision = false}) async {
    if (_draft == null || _selectedEstimateId == null) return;
    if (_draft!.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_draft!.error!)));
      return;
    }

    setState(() => _saving = true);
    try {
      String targetId = _selectedEstimateId!;

      if (asNewRevision) {
        final existingVersions = _linkedEstimates.map((e) => int.tryParse((e['version'] ?? e['revision'] ?? 1).toString()) ?? 1).toList();
        final maxVersion = existingVersions.isNotEmpty ? existingVersions.reduce((a, b) => a > b ? a : b) : 1;
        final newVersion = maxVersion + 1;

        final newData = {
          ...Map<String, dynamic>.from(_activeEstimateData ?? {}),
          ..._draft!.toMap(),
          'version': newVersion,
          'revision': newVersion,
          'title': '$newVersion차 견적서',
          'createdAt': ErpStore.serverTime,
          'updatedAt': ErpStore.serverTime,
        };
        newData.remove('id');

        final docRef = await ErpStore.instance.collection('estimates').add(newData);
        await docRef.update({'id': docRef.id});
        targetId = docRef.id;
      } else {
        await EstimateDatabase.save(targetId, _draft!, manager: _manager);
      }

      await _loadLinkedEstimates();
      await _setActiveEstimate(targetId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(asNewRevision ? '새 차수(복사) 견적서로 저장되었습니다.' : '견적서가 저장되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('저장 실패: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
              Row(
                children: [
                  if (_linkedEstimates.isNotEmpty && _activeEstimateData != null)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onPressed: _saving ? null : () => _saveEstimate(asNewRevision: true),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('새 차수(복사)로 저장', style: TextStyle(fontWeight: FontWeight.bold)),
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
                                    if (v != null) _setActiveEstimate(v);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // 네모 박스 안에 실제 수정 가능한 견적서 폼(Header + Content + Summary) 임베드
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
                          ),
                          child: _activeEstimateData == null || _draft == null
                              ? const Center(child: CircularProgressIndicator())
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    EstimateHeader(
                                      data: _activeEstimateData!,
                                      manager: _manager,
                                      onManager: (m) => setState(() {
                                        _manager = m;
                                        _dirty = true;
                                      }),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      height: 480,
                                      child: EstimateContent(
                                        draft: _draft!,
                                        customerMode: false,
                                        changed: () => setState(() => _dirty = true),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    EstimateSummary(_draft!),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (_dirty)
                                          const Padding(
                                            padding: EdgeInsets.only(right: 12),
                                            child: Text('변경사항 미저장됨', style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                                          ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF2563EB),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                          ),
                                          onPressed: _saving ? null : () => _saveEstimate(asNewRevision: false),
                                          child: Text(_saving ? '저장 중...' : '견적서 저장 (덮어쓰기)', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                      ],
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
