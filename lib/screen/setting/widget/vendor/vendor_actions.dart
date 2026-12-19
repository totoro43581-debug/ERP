part of '../../vendor_register_screen_web.dart';

extension _VendorActions on _VendorRegisterScreenWebState {
  Future<void> _loadUsers() async {
    try {
      final qs = await ErpStore.instance.collection('users').get();
      _updateView(() {
        _users = qs.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      });
    } catch (_) {}
  }

  Future<void> _loadVendor() async {
    _updateView(() => _loadingEdit = true);
    try {
      final doc = await ErpStore.instance.collection('receptions').doc(widget.editingVendorId!).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _updateView(() {
          _selectedCategory = (data['category'] ?? '철거').toString();
          if (!_categories.contains(_selectedCategory)) {
            _categories.add(_selectedCategory);
          }
          _vendorNameController.text = (data['vendorName'] ?? '').toString();
          _nameController.text = (data['name'] ?? '').toString();
          _bankName = (data['bankName'] ?? '국민은행').toString();
          _bankAccountController.text = (data['bankAccount'] ?? '').toString();
          _depositorController.text = (data['depositor'] ?? '').toString();
          _residentNoController.text = (data['residentNo'] ?? '').toString();
          _bizNoController.text = (data['bizNo'] ?? '').toString();
          _phoneController.text = (data['phone'] ?? '').toString();
          _noteController.text = (data['note'] ?? '').toString();
          _rating = (data['rating'] as num?)?.toInt() ?? 0;
          _approvalStatus = (data['status'] ?? '승인').toString();
          _requestingManager = data['managerUid']?.toString();
        });
      }
    } catch (_) {}
    if (mounted) _updateView(() => _loadingEdit = false);
  }

  Future<void> _showAddCategoryDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('새 카테고리 추가'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: '카테고리 이름', border: OutlineInputBorder()),
          autofocus: true,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('추가')),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      _updateView(() {
        if (!_categories.contains(name)) {
          _categories.add(name);
        }
        _selectedCategory = name;
      });
    }
  }

  Future<void> _save() async {
    if (_vendorNameController.text.trim().isEmpty) {
      SnackUtils.show(context, '업체명을 입력해주세요.');
      return;
    }

    _updateView(() => _loading = true);
    try {
      final selectedUser = _users.firstWhere(
        (u) => u['id']?.toString() == _requestingManager,
        orElse: () => {},
      );
      final managerName = (selectedUser['name'] ?? '').toString();

      final data = {
        'category': _selectedCategory,
        'vendorName': _vendorNameController.text.trim(),
        'name': _nameController.text.trim(),
        'bankName': _bankName,
        'bankAccount': _bankAccountController.text.trim(),
        'depositor': _depositorController.text.trim(),
        'residentNo': _residentNoController.text.trim(),
        'bizNo': _bizNoController.text.trim(),
        'phone': _phoneController.text.trim(),
        'note': _noteController.text.trim(),
        'rating': _rating,
        'status': _approvalStatus,
        'managerUid': _requestingManager,
        'managerName': managerName,
        'isVendor': true,
        'updatedAt': ErpStore.serverTime,
      };

      if (_isEdit) {
        await ErpStore.instance.collection('receptions').doc(widget.editingVendorId!).update(data);
      } else {
        final docRef = await ErpStore.instance.collection('receptions').add({
          ...data,
          'createdAt': ErpStore.serverTime,
          'isDeleted': false,
        });
        await docRef.update({'id': docRef.id});
      }

      if (!mounted) return;
      SnackUtils.show(context, _isEdit ? '업체 정보가 수정되었습니다.' : '업체가 등록되었습니다.');
      widget.onCancel();
    } catch (e) {
      if (mounted) SnackUtils.show(context, '저장 실패: $e');
    } finally {
      if (mounted) _updateView(() => _loading = false);
    }
  }

}
