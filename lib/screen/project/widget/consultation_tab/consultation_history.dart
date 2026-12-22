part of '../project_consultation_tab.dart';

extension _ConsultationHistory on _ProjectConsultationTabContentState {
  List<Widget> _consultationHistory(BuildContext context) => [
        // Bottom Dual Cards (Compact Font Size & Clean Styling)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Card: Records (Compact Font Size + Delete Button + Date & Time)
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(16),
                constraints: const BoxConstraints(minHeight: 220),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFDDE5E3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('상담 기록', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 12),
                    _records.isEmpty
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
                            itemCount: _records.length,
                            itemBuilder: (context, index) {
                              final r = _records[index];
                              final timeStr = _formatTime(r['createdAt']);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F8F7),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFDDE5E3)),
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
                                              decoration: BoxDecoration(color: const Color(0xFF285B51).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                              child: Text(r['type'] ?? '통화', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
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
                                              onTap: () => _deleteRecord(index),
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
                                        onTap: () => _showLargeImageView(r['imageUrl']),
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
              ),
            ),
            const SizedBox(width: 16),
            // Right Card: 안 정해진 것 (with 완료 / 취소 buttons - not delete)
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(20),
                constraints: const BoxConstraints(minHeight: 220),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFDDE5E3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('협의사항', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ]
                    ),
                    const SizedBox(height: 12),
                    _unresolvedItems.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                '아직 정해지지 않은 메모나 약속이 이곳에 정리됩니다.\n[정해야 할 것] 버튼으로 등록해 보세요.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, color: Colors.grey[500], height: 1.4),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _unresolvedItems.length,
                            itemBuilder: (context, index) {
                              final item = _unresolvedItems[index];
                              final status = item['status'] ?? 'active';
                              final isCompleted = status == 'completed';
                              final isCancelled = status == 'cancelled';

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isCompleted
                                      ? Colors.green.withValues(alpha: 0.08)
                                      : (isCancelled ? Colors.grey.withValues(alpha: 0.1) : const Color(0xFFFEF3C7).withValues(alpha: 0.5)),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isCompleted
                                        ? Colors.green.withValues(alpha: 0.3)
                                        : (isCancelled ? Colors.grey.withValues(alpha: 0.3) : const Color(0xFFFDE68A)),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      isCompleted ? Icons.check_circle : (isCancelled ? Icons.cancel : Icons.star),
                                      size: 14,
                                      color: isCompleted ? Colors.green : (isCancelled ? Colors.grey : const Color(0xFFD97706)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isCancelled ? '- ${item['content'] ?? ''}' : (item['content'] ?? ''),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isCancelled ? Colors.grey : Colors.black87,
                                              fontWeight: FontWeight.w600,
                                              decoration: isCancelled || isCompleted ? TextDecoration.lineThrough : null,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text('${item['date'] ?? ''} (${item['author'] ?? ''})', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                          if (isCompleted && (item['completionNote'] ?? '').toString().isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text('• 완료내역: ${item['completionNote']}', style: const TextStyle(fontSize: 11, color: Colors.green)),
                                          ],
                                          if (isCancelled && (item['cancelReason'] ?? '').toString().isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text('• 취소사유: ${item['cancelReason']}', style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
                                          ],
                                          if (!isCompleted && !isCancelled && (item['restoreReason'] ?? '').toString().isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text('• 복원사유: ${item['restoreReason']}', style: const TextStyle(fontSize: 11, color: Color(0xFF285B51))),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // 완료 / 취소 buttons (취소는 삭제가 아님)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!isCompleted)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'completed'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(4)),
                                              child: const Text('완료', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
                                          ),
                                        if (!isCompleted) const SizedBox(width: 4),
                                        if (!isCancelled)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'cancelled'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(4)),
                                              child: const Text('취소', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
                                          ),
                                        if (isCompleted || isCancelled)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'active'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: const Color(0xFF829994), borderRadius: BorderRadius.circular(4)),
                                              child: const Text('복원', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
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
              ),
            ),
          ],
        ),
      ];
}
