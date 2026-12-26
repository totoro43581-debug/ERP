part of '../project_schedule_tab.dart';

extension _AssignmentDialogs on _ProjectScheduleTabContentState {
  Future<void> _showVendorAssignmentDialog(Map<String, dynamic> item, int index) async {
    List<Map<String, dynamic>> allVendors = [];
    try {
      final qs = await ErpStore.instance.collection('receptions').get();
      allVendors = qs.docs
          .map((d) => {'id': d.id, ...d.data()})
          .where((d) => d['isVendor'] == true && d['isDeleted'] != true)
          .toList();
    } catch (_) {}

    final category = item['category'] ?? '기타';
    final matchedVendors = allVendors.where((v) => (v['category'] ?? '').toString() == category).toList();

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Row(
          children: [
            const Icon(Icons.business, color: Color(0xFF285B51), size: 20),
            const SizedBox(width: 8),
            Text('$category 공정 업체 선택 및 관리', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 440,
          height: 340,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('현재 지정된 업체: ${item['vendorName'] ?? '(업체 미지정)'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
              const SizedBox(height: 12),
              const Text('해당 공정을 담당할 업체를 선택하세요', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Expanded(
                child: matchedVendors.isEmpty
                    ? const Center(
                        child: Text('등록된 협력 업체가 없습니다.\n[관리 > 업체 관리]에서 업체를 먼저 등록해주세요.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      )
                    : ListView.builder(
                        itemCount: matchedVendors.length,
                        itemBuilder: (context, vIndex) {
                          final v = matchedVendors[vIndex];
                          final isCurrent = v['vendorName'] == item['vendorName'];
                          return ListTile(
                            dense: true,
                            title: Text(v['vendorName'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: isCurrent ? const Color(0xFF285B51) : Colors.black87)),
                            subtitle: Text('담당자: ${v['name'] ?? ''} | 연락처: ${v['phone'] ?? ''}'),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isCurrent ? const Color(0xFF16A34A) : const Color(0xFF285B51),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(60, 28),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () async {
                                if (_scheduleBusy) return;
                                Navigator.pop(ctx);
                                _updateView(() {
                                  _scheduleList[index] = {
                                    ...item,
                                    'vendorName': v['vendorName'] ?? '',
                                    'name': v['name'] ?? '',
                                    'phone': v['phone'] ?? '',
                                  };
                                  
                                });
                                if (!await _saveAssignments() || !mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$category 공정 담당 업체가 [${v['vendorName']}]로 변경되었습니다.')),
                                );
                              },
                              child: Text(isCurrent ? '선택됨' : '선택', style: const TextStyle(fontSize: 12)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              if (_scheduleBusy) return;
              Navigator.pop(ctx);
              _updateView(() {
                _scheduleList.removeAt(index);
                
              });
              if (!await _saveAssignments() || !mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('일정이 삭제되었습니다.')),
              );
            },
            child: const Text('일정 삭제'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }

  Future<void> _showCategorySelectionDialog(DateTime day) async {
    final allCategories = [
      '철거', '목공', '목자재', '도배', '도배지', '바닥시공', '바닥재', '중문', '문/문틀', '문시공', '가구',
      '타일시공', '타일자재', '도기', '설비', '도장', '필름', '전기', '전기자재', '시스템에어컨', '샷시', '샷시시공',
      '보양', '동의서', '실리콘', '철물', '유리', '잡철', '방통', '가스', '줄눈', '파티션', '전체청소', '경량',
      '돔천정', '보일러', '도어락', '자동문', '관리사무소', '기타', '직원', '큐비클', '누수'
    ];

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Row(
          children: [
            const Icon(Icons.calendar_month, color: Color(0xFF285B51), size: 20),
            const SizedBox(width: 8),
            Text('${day.month}월 ${day.day}일 공정 선택', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('배정할 공정(카테고리)을 선택하세요', style: TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F8F7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFDDE5E3)),
                  ),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allCategories.map((cat) {
                          return InkWell(
                            onTap: () async {
                              if (_scheduleBusy) return;
                              Navigator.pop(ctx);
                              _updateView(() {
                                final startStr = '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                                _scheduleList.add({
                                  'category': cat,
                                  'vendorName': '',
                                  'name': '-',
                                  'phone': '-',
                                  'startDate': startStr,
                                  'endDate': startStr,
                                });
                                
                              });
                              if (!await _saveAssignments() || !mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${day.month}월 ${day.day}일 $cat 공정이 등록되었습니다.')),
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFDDE5E3)),
                              ),
                              child: Text(
                                cat,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
