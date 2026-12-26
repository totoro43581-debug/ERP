part of '../project_consultation_tab.dart';

extension _RecordActions on _ProjectConsultationTabContentState {
  Future<bool> _saveRecords(VoidCallback change) async {
    if (_saving || !mounted) return false;
    if (_actorUid == null || _actorName == null || Supabase.instance.client.auth.currentUser?.id != _actorUid) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('로그인 직원 정보를 확인한 후 다시 시도하세요.')));
      return false;
    }
    final oldRecords = _records.map((r) => Map<String,dynamic>.from(r)).toList();
    final oldItems = _unresolvedItems.map((r) => Map<String,dynamic>.from(r)).toList();
    _updateView(() { _saving = true; });
    try {
      change();
      final docId = widget.projectData['id'] ?? widget.projectData['docId'];
      if (docId == null) throw StateError('Missing project ID');
      final records = _records.map((r) => Map<String,dynamic>.from(r)).toList();
      final items = _unresolvedItems.map((r) => Map<String,dynamic>.from(r)).toList();
      await ErpStore.instance.collection('receptions').doc(docId.toString()).update({
        'consultationRecords': records,
        'unresolvedItems': items,
        'updatedAt': ErpStore.serverTime,
      });
      widget.projectData['consultationRecords'] = records;
      widget.projectData['unresolvedItems'] = items;
      return true;
    } catch (_) {
      _records..clear()..addAll(oldRecords);
      _unresolvedItems..clear()..addAll(oldItems);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('상담 저장 실패. 다시 시도하세요.')));
      return false;
    } finally {
      _saving = false;
      if (mounted) _updateView(() {});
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
          if (imageUrl != null && mounted && !_saving) {
            _updateView(() {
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
    if (picked != null && mounted && !_saving) {
      _updateView(() => _selectedDate = picked);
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

  Future<void> _addRecord({bool isUnresolved = false}) async {
    if (_saving) return;
    final text = _contentController.text.trim();
    if (text.isEmpty && _attachedImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상담 내용이나 사진을 입력해주세요.')),
      );
      return;
    }

    final nowIso = DateTime.now().toIso8601String();
    final dateStr = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

    final saved = await _saveRecords(() {
      final item = {
        'content': text,
        'type': _type,
        'date': dateStr,
        'createdAt': nowIso,
        'author': _actorName,
        'authorUid': _actorUid,
        'imageUrl': _attachedImageUrl,
        if (isUnresolved) 'status': 'active',
      };

      if (isUnresolved) {
        _unresolvedItems.insert(0, item);
      } else {
        _records.insert(0, item);
      }

    });
    if (!saved || !mounted) return;
    _updateView(() { _contentController.clear(); _attachedImageUrl = null; });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isUnresolved ? '[협의사항]에 등록되었습니다.' : '통화·상담 기록이 등록되었습니다.')),
    );
  }

}
