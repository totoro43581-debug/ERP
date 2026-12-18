import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'package:hoho/service/erp_store.dart';

class ProjectConsultationTabContent extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const ProjectConsultationTabContent({
    super.key,
    required this.projectData,
  });

  @override
  State<ProjectConsultationTabContent> createState() => _ProjectConsultationTabContentState();
}

class _ProjectConsultationTabContentState extends State<ProjectConsultationTabContent> {
  final TextEditingController _contentController = TextEditingController();
  String _type = '통화';
  DateTime _selectedDate = DateTime.now();
  final List<Map<String, dynamic>> _records = [];
  final List<Map<String, dynamic>> _unresolvedItems = [];
  String? _attachedImageUrl;

  @override
  void initState() {
    super.initState();
    final existingRecords = widget.projectData['consultationRecords'] ?? widget.projectData['consultations'];
    if (existingRecords is List) {
      _records.addAll(existingRecords.map((e) => Map<String, dynamic>.from(e)));
    }

    final existingUnresolved = widget.projectData['unresolvedItems'];
    if (existingUnresolved is List) {
      _unresolvedItems.addAll(existingUnresolved.map((e) => Map<String, dynamic>.from(e)));
    }
  }

  Future<void> _saveRecords() async {
    widget.projectData['consultationRecords'] = _records;
    widget.projectData['unresolvedItems'] = _unresolvedItems;
    final docId = widget.projectData['id'] ?? widget.projectData['docId'];
    if (docId != null) {
      try {
        await ErpStore.instance.collection('receptions').doc(docId.toString()).update({
          'consultationRecords': _records,
          'unresolvedItems': _unresolvedItems,
          'updatedAt': ErpStore.serverTime,
        });
      } catch (_) {}
    }
  }

  Future<void> _pickAndUploadImage() async {
    final uploadInput = html.FileUploadInputElement();
    uploadInput.accept = 'image/*';
    uploadInput.click();

    uploadInput.onChange.listen((e) {
      final files = uploadInput.files;
      if (files != null && files.isNotEmpty) {
        final file = files[0];
        final reader = html.FileReader();
        reader.readAsDataUrl(file);
        reader.onLoadEnd.listen((e) {
          final imageUrl = reader.result as String?;
          if (imageUrl != null && mounted) {
            setState(() {
              _attachedImageUrl = imageUrl;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('사진이 첨부되었습니다.')),
            );
          }
        });
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _formatTime(String? isoString) {
    if (isoString == null) {
      final now = DateTime.now();
      return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    }
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      final now = DateTime.now();
      return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showLargeImageView(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(16),
          width: 700,
          height: 600,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('이미지 크게 보기', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: InteractiveViewer(
                    child: Image.network(imageUrl, fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addRecord({bool isUnresolved = false}) {
    final text = _contentController.text.trim();
    if (text.isEmpty && _attachedImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상담 내용이나 사진을 입력해주세요.')),
      );
      return;
    }

    final nowIso = DateTime.now().toIso8601String();
    final dateStr = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    setState(() {
      final item = {
        'content': text,
        'type': _type,
        'date': dateStr,
        'createdAt': nowIso,
        'author': widget.projectData['siteMainName'] ?? '담당자',
        'imageUrl': _attachedImageUrl,
        if (isUnresolved) 'status': 'active',
      };

      if (isUnresolved) {
        _unresolvedItems.insert(0, item);
      } else {
        _records.insert(0, item);
      }

      _contentController.clear();
      _attachedImageUrl = null;
      _saveRecords();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isUnresolved ? '[정해야 할 것]에 등록되었습니다.' : '통화·상담 기록이 등록되었습니다.')),
    );
  }

  Future<void> _showAddUnresolvedDialog() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('정해야 할 것 추가', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx);
                setState(() {
                  final nowIso = DateTime.now().toIso8601String();
                  final dateStr = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
                  _unresolvedItems.insert(0, {
                    'content': ctrl.text.trim(),
                    'date': dateStr,
                    'createdAt': nowIso,
                    'author': widget.projectData['siteMainName'] ?? '담당자',
                    'status': 'active',
                  });
                  _saveRecords();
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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('상담 기록 삭제', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('이 상담 기록을 삭제하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _records.removeAt(index);
                _saveRecords();
              });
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
    final ctrl = TextEditingController();
    final title = newStatus == 'completed'
        ? '완료 처리 및 내역 입력'
        : (newStatus == 'cancelled' ? '취소 사유 입력' : '복원 사유 입력');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _unresolvedItems[index]['status'] = newStatus;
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
                _saveRecords();
              });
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.comment, color: Color(0xFF2563EB), size: 20),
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
                                      Text(f['author'] ?? '담당자', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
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
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
                      onPressed: () {
                        if (ctrl.text.trim().isNotEmpty) {
                          final dateStr = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';
                          setDialogState(() {
                            feedbacks.add({
                              'author': widget.projectData['siteMainName'] ?? '담당자',
                              'content': ctrl.text.trim(),
                              'date': dateStr,
                            });
                            ctrl.clear();
                          });
                          setState(() {
                            _unresolvedItems[index]['feedbacks'] = feedbacks;
                            _saveRecords();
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Custom HOHO ERP Style Header Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xffdceeff)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: const Text('C', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  const Text('상담 기록 관리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                ],
              ),
              const Text('통화 및 현장 미팅 내용을 기록하고 체계적으로 관리하세요.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Top Input Card: 통화·상담 기록 남기기
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xffdceeff)),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('통화·상담 기록 남기기', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                  Text('💡 요약·정리는 AI 요약 기능을 활용하세요', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contentController,
                maxLines: 4,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: '통화·문자 내용을 입력하거나 붙여넣고 [등록] 또는 [정해야 할 것]을 누르세요...',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                ),
              ),
              if (_attachedImageUrl != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    InkWell(
                      onTap: () => _showLargeImageView(_attachedImageUrl!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(_attachedImageUrl!, width: 60, height: 60, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => setState(() => _attachedImageUrl = null),
                      child: const Text('사진 취소', style: TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.grey[50],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('날짜 ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text('${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 6),
                              const Icon(Icons.calendar_today, size: 14, color: Color(0xFF2563EB)),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(6),
                          color: Colors.grey[50],
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _type,
                            isDense: true,
                            items: const [
                              DropdownMenuItem(value: '통화', child: Text('통화', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '문자', child: Text('문자', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '미팅', child: Text('미팅', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '기타', child: Text('기타', style: TextStyle(fontSize: 12))),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _type = v);
                            },
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(6),
                          color: Colors.grey[50],
                        ),
                        child: Text(widget.projectData['siteMainName'] ?? '담당자 지정', style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickAndUploadImage,
                        icon: const Icon(Icons.image_outlined, size: 14),
                        label: const Text('사진 업로드', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black87,
                          side: BorderSide(color: Colors.grey[300]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: const BorderSide(color: Color(0xFF2563EB)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => _addRecord(isUnresolved: true),
                        child: const Text('정해야 할 것', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => _addRecord(isUnresolved: false),
                        child: const Text('등록', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bottom Dual Cards (Compact Font Size & Clean Styling)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Card: Records (Compact Font Size + Delete Button + Date & Time)
            Expanded(
              flex: 3,
              child: Container(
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
                          onPressed: _showAddUnresolvedDialog,
                          icon: const Icon(Icons.add, size: 14),
                          label: const Text('한 줄', style: TextStyle(fontSize: 12)),
                        ),
                      ],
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
                                            Text('• 복원사유: ${item['restoreReason']}', style: const TextStyle(fontSize: 11, color: Colors.blue)),
                                          ],
                                          if ((item['feedbacks'] as List?)?.isNotEmpty == true) ...[
                                            const SizedBox(height: 2),
                                            Text('• 코멘트 ${(item['feedbacks'] as List).length}개', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // 완료 / 취소 / 피드백 buttons
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!isCompleted)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'completed'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(4)),
                                              child: const Text('완료', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
                                          ),
                                        if (!isCompleted) const SizedBox(width: 3),
                                        if (!isCancelled)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'cancelled'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(4)),
                                              child: const Text('취소', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
                                          ),
                                        if (isCompleted || isCancelled)
                                          InkWell(
                                            onTap: () => _promptForCommentAndStatus(index, 'active'),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.blue[400], borderRadius: BorderRadius.circular(4)),
                                              child: const Text('복원', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                            ),
                                          ),
                                        const SizedBox(width: 3),
                                        InkWell(
                                          onTap: () => _showFeedbackDialog(index),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(4)),
                                            child: const Text('피드백', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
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
      ],
    );
  }
}
