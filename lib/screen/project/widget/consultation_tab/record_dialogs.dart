part of '../project_consultation_tab.dart';

extension _RecordDialogs on _ProjectConsultationTabContentState {
  Future<void> _showAddUnresolvedDialog() async {
    if (_saving) return;
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: const Text('협의사항', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 360,
          child: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: '정해야 할 내용을 입력하세요...', border: OutlineInputBorder()),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF285B51), foregroundColor: Colors.white),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx);
                _saveRecords(() {
                  final nowIso = DateTime.now().toIso8601String();
                  final dateStr = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
                  _unresolvedItems.insert(0, {
                    'content': ctrl.text.trim(),
                    'date': dateStr,
                    'createdAt': nowIso,
                    'author': _actorName,
                    'authorUid': _actorUid,
                    'status': 'active',
                  });
                });
              }
            },
            child: const Text('등록'),
          ),
        ],
      ),
    );
  }

  void _deleteRecord(int index) {
    if (_saving) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('상담 기록 삭제', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('이 상담 기록을 삭제하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              if (_saving) return;
              Navigator.pop(ctx);
              final saved = await _saveRecords(() {
                _records.removeAt(index);
              });
              if (!saved || !mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('상담 기록이 삭제되었습니다.')),
              );
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  void _promptForCommentAndStatus(int index, String newStatus) {
    if (_saving) return;
    final ctrl = TextEditingController();
    final title = newStatus == 'completed'
        ? '완료 처리 및 내역 입력'
        : (newStatus == 'cancelled' ? '취소 사유 입력' : '복원 사유 입력');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: newStatus == 'completed'
                  ? '완료 내역 또는 코멘트를 입력하세요 (선택)'
                  : (newStatus == 'cancelled' ? '취소 사유를 입력하세요' : '복원 사유를 입력하세요'),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF285B51), foregroundColor: Colors.white),
            onPressed: () async {
              if (_saving) return;
              Navigator.pop(ctx);
              final saved = await _saveRecords(() {
                _unresolvedItems[index]['status'] = newStatus;
                _unresolvedItems[index]['processedBy'] = _actorName;
                _unresolvedItems[index]['processedByUid'] = _actorUid;
                _unresolvedItems[index]['processedAt'] = DateTime.now().toUtc().toIso8601String();
                final dateStr = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
                if (newStatus == 'completed') {
                  _unresolvedItems[index]['completionNote'] = ctrl.text.trim();
                  _unresolvedItems[index]['completedAt'] = dateStr;
                } else if (newStatus == 'cancelled') {
                  _unresolvedItems[index]['cancelReason'] = ctrl.text.trim();
                  _unresolvedItems[index]['cancelledAt'] = dateStr;
                } else if (newStatus == 'active') {
                  _unresolvedItems[index]['restoreReason'] = ctrl.text.trim();
                  _unresolvedItems[index]['restoredAt'] = dateStr;
                }
              });
              if (!saved || !mounted) return;
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  void _showFeedbackDialog(int index) {
    final item = _unresolvedItems[index];
    final List feedbacks = List.from(item['feedbacks'] ?? []);
    final ctrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          title: Row(
            children: [
              const Icon(Icons.comment, color: Color(0xFF285B51), size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('피드백 및 코멘트 (${item['content']})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
            ],
          ),
          content: SizedBox(
            width: 480,
            height: 380,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: feedbacks.isEmpty
                      ? const Center(child: Text('등록된 피드백 코멘트가 없습니다.\n아래에서 의견을 남겨보세요.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)))
                      : ListView.builder(
                          itemCount: feedbacks.length,
                          itemBuilder: (context, fIndex) {
                            final f = feedbacks[fIndex];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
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
                                      Text(f['author'] ?? '담당자', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
                                      Text(f['date'] ?? '', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(f['content'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(
                          hintText: '피드백이나 코멘트를 입력하세요...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF285B51), foregroundColor: Colors.white),
                      onPressed: () {
                        if (ctrl.text.trim().isNotEmpty) {
                          final dateStr = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
                          setDialogState(() {
                            feedbacks.add({
                              'author': _actorName,
                    'authorUid': _actorUid,
                              'content': ctrl.text.trim(),
                              'date': dateStr,
                            });
                            ctrl.clear();
                          });
                          _saveRecords(() {
                            _unresolvedItems[index]['feedbacks'] = List.of(feedbacks);
                          });
                        }
                      },
                      child: const Text('등록'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
          ],
        ),
      ),
    );
  }

}
