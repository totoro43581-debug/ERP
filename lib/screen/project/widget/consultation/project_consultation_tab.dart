import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'package:hoho/service/erp_store.dart';
import 'consultation_input_card.dart';
import 'consultation_records_card.dart';
import 'unresolved_items_card.dart';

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

  void _updateUnresolvedStatus(int index, String status) {
    setState(() {
      _unresolvedItems[index]['status'] = status;
      _saveRecords();
    });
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

        // Top Input Card
        ConsultationInputCard(
          contentController: _contentController,
          type: _type,
          selectedDate: _selectedDate,
          mainManagerName: widget.projectData['siteMainName'] ?? '담당자 지정',
          attachedImageUrl: _attachedImageUrl,
          onPickDate: _pickDate,
          onTypeChanged: (v) {
            if (v != null) setState(() => _type = v);
          },
          onPickImage: _pickAndUploadImage,
          onCancelImage: () => setState(() => _attachedImageUrl = null),
          onSubmitRecord: () => _addRecord(isUnresolved: false),
          onSubmitUnresolved: () => _addRecord(isUnresolved: true),
        ),
        const SizedBox(height: 16),

        // Bottom Dual Cards
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Card: Records
            Expanded(
              flex: 3,
              child: ConsultationRecordsCard(
                records: _records,
                onDeleteRecord: _deleteRecord,
                formatTime: _formatTime,
              ),
            ),
            const SizedBox(width: 16),
            // Right Card: Unresolved Items
            Expanded(
              flex: 2,
              child: UnresolvedItemsCard(
                unresolvedItems: _unresolvedItems,
                onAddUnresolved: _showAddUnresolvedDatasetDialog, // wait, _showAddUnresolvedDialog
                onUpdateStatus: _updateUnresolvedStatus,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showAddUnresolvedDatasetDialog() => _showAddUnresolvedDialog();
}
