import 'package:flutter/material.dart';
import 'image_preview_dialog.dart';

class ConsultationRecordsCard extends StatelessWidget {
  final List<Map<String, dynamic>> records;
  final ValueChanged<int> onDeleteRecord;
  final String Function(String?) formatTime;

  const ConsultationRecordsCard({
    super.key,
    required this.records,
    required this.onDeleteRecord,
    required this.formatTime,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      constraints: const BoxConstraints(minHeight: 220),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('상담 기록', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 12),
          records.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      '아직 상담 기록이 없습니다. 위에 내용을 입력하고 [등록]해 보세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500], height: 1.5),
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final r = records[index];
                    final timeStr = formatTime(r['createdAt']);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFF2563EB).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                    child: Text(r['type'] ?? '통화', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${r['date'] ?? ''} $timeStr', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(r['author'] ?? '담당자', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey[700])),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => onDeleteRecord(index),
                                    child: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(r['content'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.4)),
                          if (r['imageUrl'] != null) ...[
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () => ImagePreviewDialog.show(context, r['imageUrl']),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(r['imageUrl'], width: 120, height: 90, fit: BoxFit.cover),
                              ),
                            ),
                          ],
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
