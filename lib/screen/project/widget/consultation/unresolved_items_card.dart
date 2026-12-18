import 'package:flutter/material.dart';

class UnresolvedItemsCard extends StatelessWidget {
  final List<Map<String, dynamic>> unresolvedItems;
  final VoidCallback onAddUnresolved;
  final void Function(int index, String status) onUpdateStatus;

  const UnresolvedItemsCard({
    super.key,
    required this.unresolvedItems,
    required this.onAddUnresolved,
    required this.onUpdateStatus,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('안 정해진 것', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(60, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: onAddUnresolved,
                icon: const Icon(Icons.add, size: 14),
                label: const Text('한 줄', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          unresolvedItems.isEmpty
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
                  itemCount: unresolvedItems.length,
                  itemBuilder: (context, index) {
                    final item = unresolvedItems[index];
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
                        borderRadius: BorderRadius.circular(8),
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
                                  item['content'] ?? '',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCancelled ? Colors.grey : Colors.black87,
                                    fontWeight: FontWeight.w600,
                                    decoration: isCancelled || isCompleted ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text('${item['date'] ?? ''} (${item['author'] ?? ''})', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isCompleted)
                                InkWell(
                                  onTap: () => onUpdateStatus(index, 'completed'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(4)),
                                    child: const Text('완료', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              if (!isCompleted) const SizedBox(width: 4),
                              if (!isCancelled)
                                InkWell(
                                  onTap: () => onUpdateStatus(index, 'cancelled'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(4)),
                                    child: const Text('취소', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              if (isCompleted || isCancelled)
                                InkWell(
                                  onTap: () => onUpdateStatus(index, 'active'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: Colors.blue[400], borderRadius: BorderRadius.circular(4)),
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
    );
  }
}
