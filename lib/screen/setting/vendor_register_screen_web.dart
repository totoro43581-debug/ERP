// lib/screen/setting/vendor_register_screen_web.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/common/snack_utils.dart';

class VendorRegisterScreenWeb extends StatefulWidget {
  final VoidCallback onCancel;
  final String? editingVendorId;

  const VendorRegisterScreenWeb({
    super.key,
    required this.onCancel,
    this.editingVendorId,
  });

  @override
  State<VendorRegisterScreenWeb> createState() => _VendorRegisterScreenWebState();
}

class _PhoneAutoDashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String formatted;
    if (digits.length <= 3) {
      formatted = digits;
    } else if (digits.length <= 7) {
      formatted = '${digits.substring(0, 3)}-${digits.substring(3)}';
    } else if (digits.length <= 11) {
      formatted = '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    } else {
      final cut = digits.substring(0, 11);
      formatted = '${cut.substring(0, 3)}-${cut.substring(3, 7)}-${cut.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ResidentNoAutoDashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String formatted;
    if (digits.length <= 6) {
      formatted = digits;
    } else if (digits.length <= 13) {
      formatted = '${digits.substring(0, 6)}-${digits.substring(6)}';
    } else {
      final cut = digits.substring(0, 13);
      formatted = '${cut.substring(0, 6)}-${cut.substring(6)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _VendorRegisterScreenWebState extends State<VendorRegisterScreenWeb> {
  bool get _isEdit => widget.editingVendorId != null;

  String _selectedCategory = '철거';
  final List<String> _categories = [
    '철거', '목공', '목자재', '도배', '도배지', '바닥시공', '바닥재', '중문', '문/문틀', '문시공', '가구',
    '타일시공', '타일자재', '도기', '설비', '도장', '필름', '전기', '전기자재', '시스템에어컨', '샷시', '샷시시공',
    '보양', '동의서', '실리콘', '철물', '유리', '잡철', '방통', '가스', '줄눈', '파티션', '전체청소', '경량',
    '돔천정', '보일러', '도어락', '자동문', '관리사무소', '기타', '직원', '큐비클', '누수'
  ];

  final TextEditingController _vendorNameController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bankAccountController = TextEditingController();
  final TextEditingController _depositorController = TextEditingController();
  final TextEditingController _residentNoController = TextEditingController();
  final TextEditingController _bizNoController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _bankName = '국민은행';
  int _rating = 0;
  String _approvalStatus = '승인';
  String? _requestingManager;

  List<Map<String, dynamic>> _users = [];
  bool _loading = false;
  bool _loadingEdit = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    if (_isEdit) {
      _loadVendor();
    }
  }

  @override
  void dispose() {
    _vendorNameController.dispose();
    _nameController.dispose();
    _bankAccountController.dispose();
    _depositorController.dispose();
    _residentNoController.dispose();
    _bizNoController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final qs = await ErpStore.instance.collection('users').get();
      setState(() {
        _users = qs.docs.map((d) => {'id': d.id, ...d.data()}).toList();
      });
    } catch (_) {}
  }

  Future<void> _loadVendor() async {
    setState(() => _loadingEdit = true);
    try {
      final doc = await ErpStore.instance.collection('receptions').doc(widget.editingVendorId!).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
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
    if (mounted) setState(() => _loadingEdit = false);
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
      setState(() {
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

    setState(() => _loading = true);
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
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _sectionRow(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingEdit) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1000),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCEEFF)),
              boxShadow: const [
                BoxShadow(blurRadius: 12, offset: Offset(0, 4), color: Color(0x0A000000)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _isEdit ? '업체 수정' : '업체 등록',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: widget.onCancel,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('이전페이지'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(height: 1),
                const SizedBox(height: 20),

                // 카테고리 + 추가 버튼 + 삭제 기능
                _sectionRow(
                  '카테고리',
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ..._categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return InputChip(
                          label: Text(cat),
                          selected: selected,
                          selectedColor: const Color(0xFFDCEEFF),
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                          onDeleted: () {
                            setState(() {
                              _categories.remove(cat);
                              if (_selectedCategory == cat) {
                                _selectedCategory = _categories.isNotEmpty ? _categories.first : '';
                              }
                            });
                          },
                        );
                      }),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 16, color: Colors.blue),
                        label: const Text('카테고리 추가', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                        backgroundColor: const Color(0xFFF0F6FF),
                        onPressed: _showAddCategoryDialog,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // 업체명
                _sectionRow(
                  '업체명',
                  TextField(
                    controller: _vendorNameController,
                    decoration: const InputDecoration(
                      hintText: '업체명',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 이름
                _sectionRow(
                  '이름',
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      hintText: '이름',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 계좌정보
                _sectionRow(
                  '계좌정보',
                  Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: DropdownButtonFormField<String>(
                          value: _bankName,
                          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                          items: const [
                            DropdownMenuItem(value: '국민은행', child: Text('국민은행')),
                            DropdownMenuItem(value: '신한은행', child: Text('신한은행')),
                            DropdownMenuItem(value: '우리은행', child: Text('우리은행')),
                            DropdownMenuItem(value: '하나은행', child: Text('하나은행')),
                            DropdownMenuItem(value: '기업은행', child: Text('기업은행')),
                            DropdownMenuItem(value: '농협', child: Text('농협')),
                            DropdownMenuItem(value: '카카오뱅크', child: Text('카카오뱅크')),
                          ],
                          onChanged: (v) => setState(() => _bankName = v ?? '국민은행'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _bankAccountController,
                          decoration: const InputDecoration(
                            hintText: '계좌번호',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _depositorController,
                          decoration: const InputDecoration(
                            hintText: '예금주',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // 주민등록번호 (000000-0000000 형식)
                _sectionRow(
                  '주민등록번호',
                  TextField(
                    controller: _residentNoController,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _ResidentNoAutoDashFormatter(),
                    ],
                    decoration: const InputDecoration(
                      hintText: '000000-0000000',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 전화번호 (010-XXXX-XXXX 형식)
                _sectionRow(
                  '전화번호',
                  TextField(
                    controller: _phoneController,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _PhoneAutoDashFormatter(),
                    ],
                    decoration: const InputDecoration(
                      hintText: '010-0000-0000',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 비고
                _sectionRow(
                  '비고',
                  TextField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: '내용을 입력하세요.',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 사업자등록번호
                _sectionRow(
                  '사업자등록번호',
                  TextField(
                    controller: _bizNoController,
                    decoration: const InputDecoration(
                      hintText: '사업자등록번호',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const Divider(height: 1),

                // 평가
                _sectionRow(
                  '평가',
                  Row(
                    children: List.generate(6, (index) {
                      final score = 5 - index;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<int>(
                            value: score,
                            groupValue: _rating,
                            onChanged: (v) => setState(() => _rating = v ?? 0),
                          ),
                          Text('$score'),
                          const SizedBox(width: 8),
                        ],
                      );
                    }),
                  ),
                ),
                const Divider(height: 1),

                // 승인구분
                _sectionRow(
                  '승인구분',
                  Row(
                    children: ['승인', '보류', '중지'].map((st) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<String>(
                            value: st,
                            groupValue: _approvalStatus,
                            onChanged: (v) => setState(() => _approvalStatus = v ?? '승인'),
                          ),
                          Text(st),
                          const SizedBox(width: 16),
                        ],
                      );
                    }).toList(),
                  ),
                ),
                const Divider(height: 1),

                // 요청 매니저
                _sectionRow(
                  '요청 매니저',
                  SizedBox(
                    width: 250,
                    child: DropdownButtonFormField<String>(
                      value: _requestingManager,
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      hint: const Text('요청한 매니저 선택'),
                      items: _users.map((u) {
                        return DropdownMenuItem<String>(
                          value: u['id']?.toString(),
                          child: Text(u['name']?.toString() ?? ''),
                        );
                      }).toList(),
                      onChanged: (v) => setState(() => _requestingManager = v),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // 하단 버튼
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                      onPressed: _loading ? null : _save,
                      child: Text(_loading ? '저장 중...' : (_isEdit ? '업체 수정' : '업체 등록')),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                      onPressed: widget.onCancel,
                      child: const Text('이전페이지'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
