// lib/screen/setting/vendor_register_screen_web.dart
import 'package:flutter/material.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'package:flutter/services.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/common/snack_utils.dart';

part 'widget/vendor/vendor_formatters.dart';
part 'widget/vendor/vendor_actions.dart';
part 'widget/vendor/vendor_fields.dart';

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

class _VendorRegisterScreenWebState extends State<VendorRegisterScreenWeb> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

  bool get _isEdit => widget.editingVendorId != null;

  String _selectedCategory = '철거';
  final List<String> _categories = TradeCatalog.vendorCategories;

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
    _loadTradeCategories();
    if (_isEdit) {
      _loadVendor();
    }
  }

  Future<void> _loadTradeCategories() async {
    try {
      await TradeCatalog.load();
      if (!mounted) return;
      setState(() {
        _categories..clear()..addAll(TradeCatalog.vendorCategories);
        if (_isEdit && !_categories.contains(_selectedCategory)) _categories.add(_selectedCategory);
        if (!_isEdit && !_categories.contains(_selectedCategory)) _selectedCategory = _categories.isEmpty ? '' : _categories.first;
      });
    } catch (_) {
      if (mounted) SnackUtils.show(context,'공종 목록 조회 실패. 기존 목록을 표시합니다.');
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
            child: FocusTraversalGroup(
              policy: WidgetOrderTraversalPolicy(),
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
      ),
    );
  }
}
