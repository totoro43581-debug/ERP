// lib/screen/reception/reception_list_screen_web.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';
import 'package:hoho/widget/list/web_list_utils.dart';

class ReceptionListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String receptionId)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ReceptionListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ReceptionListScreenWeb> createState() => _ReceptionListScreenWebState();
}

class _ReceptionListScreenWebState extends State<ReceptionListScreenWeb> {
  final Set<String> _selectedDocs = {};
  Set<String>? __expandedDocs;
  Set<String> get _expandedDocs => __expandedDocs ??= {};

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _areaGroupIndex = 0;
  int _datePresetIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();
  bool get _isDirectInput => _datePresetIndex == 5;

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      selected ? _selectedDocs.add(docId) : _selectedDocs.remove(docId);
    });
  }

  void _toggleExpand(String docId) {
    setState(() {
      if (_expandedDocs.contains(docId)) {
        _expandedDocs.remove(docId);
      } else {
        _expandedDocs.add(docId);
      }
    });
  }

  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: 'receptions', docId: docId);
    }
    if (!mounted) return;
    setState(() => _selectedDocs.clear());
  }

  bool _notDeleted(Map<String, dynamic> data) => data['isDeleted'] != true;

  bool _matchQuery(Map<String, dynamic> data) {
    return WebListUtils.matchQuery(
      query: _query,
      candidates: <String>[
        _s(data['project']),
        _s(data['projectName']),
        _s(data['customerName']),
        _s(data['phone1']),
        _s(data['address1']),
        _s(data['address2']),
        _s(data['addressDetail']),
        _s(data['branch']),
        WebListUtils.assignedText(data),
      ],
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    return '${d.year % 100}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Widget _buildTable() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('receptions')
          .stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('오류 발생: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!;
        final visible = raw
            .where((data) => _notDeleted(data))
            .toList();

        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a);
          final B = WebListUtils.pickCreatedAt(b);
          return B.compareTo(A);
        });

        final filteredAll =
        visible.where((data) => _matchQuery(data)).toList();
        final rows = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (rows.isEmpty) {
          return const Center(child: Text('표시할 접수 데이터가 없습니다.'));
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final double maxWidth = constraints.maxWidth;
            final bool isNarrow = maxWidth < 900;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 44,
                  color: const Color(0xFFF8FAFC),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const SizedBox(width: 36, child: Text('')),
                      if (isNarrow) const SizedBox(width: 36, child: Text('+')),
                      const SizedBox(width: 50, child: Text('번호', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      const SizedBox(width: 80, child: Text('지점', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      const Expanded(
                        flex: 2,
                        child: Text('프로젝트명', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      const SizedBox(width: 90, child: Text('고객명', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      const SizedBox(width: 110, child: Text('연락처', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      if (!isNarrow) ...[
                        const SizedBox(width: 80, child: Text('공실여부', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        const SizedBox(width: 120, child: Text('상담예약일', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        const SizedBox(width: 80, child: Text('상담방법', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        const SizedBox(width: 120, child: Text('접수일자', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        const SizedBox(width: 80, child: Text('접수유형', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      ],
                      const SizedBox(width: 80, child: Text('관리', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final data = rows[index];
                    final docId = data['id']?.toString() ?? '';
                    final isSelected = _selectedDocs.contains(docId);
                    final isExpanded = _expandedDocs.contains(docId);

                    final rowData = {...data, 'id': docId};
                    void goDetail() => widget.onDetailTap?.call(rowData);

                    return Column(
                      children: [
                        InkWell(
                          onTap: goDetail,
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF1F5F9) : Colors.white,
                              border: const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 36,
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (v) => _toggleSelection(docId, v ?? false),
                                  ),
                                ),
                                if (isNarrow)
                                  SizedBox(
                                    width: 36,
                                    child: IconButton(
                                      icon: Icon(
                                        isExpanded ? Icons.remove_circle_outline : Icons.add_circle_outline,
                                        size: 18,
                                        color: const Color(0xFF3F3F46),
                                      ),
                                      onPressed: () => _toggleExpand(docId),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ),
                                SizedBox(
                                  width: 50,
                                  child: Text('${total - index}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                                ),
                                SizedBox(
                                  width: 80,
                                  child: Text(_s(data['branch']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    _s(data['project'] ?? data['projectName']),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: Text(_s(data['customerName']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                ),
                                SizedBox(
                                  width: 110,
                                  child: Text(_s(data['phone1']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                ),
                                if (!isNarrow) ...[
                                  SizedBox(
                                    width: 80,
                                    child: Text(_s(data['emptyStatus']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime']),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: Text(_s(data['consultMethod']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: Text(
                                      WebListUtils.formatCreatedAt(data),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: Text(_s(data['receptionSource'] ?? data['receptionType']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                  ),
                                ],
                                SizedBox(
                                  width: 80,
                                  child: Center(
                                    child: WebCommonButton.pill(
                                      text: '수정',
                                      type: WebButtonType.edit,
                                      minWidth: 56,
                                      height: 28,
                                      onPressed: () => widget.onEditTap?.call(docId),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isNarrow && isExpanded)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            color: const Color(0xFFF8FAFC),
                            child: Wrap(
                              spacing: 16,
                              runSpacing: 8,
                              children: [
                                _detailItem('공실여부', _s(data['emptyStatus'])),
                                _detailItem('상담예약일', WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime'])),
                                _detailItem('상담방법', _s(data['consultMethod'])),
                                _detailItem('접수일자', WebListUtils.formatCreatedAt(data)),
                                _detailItem('접수유형', _s(data['receptionSource'] ?? data['receptionType'])),
                                _detailItem('동/호수', _s(data['address2'] ?? data['addressDetail'])),
                                _detailItem('평수', _s(data['area'])),
                                _detailItem('상담/계약', WebListUtils.assignedText(data)),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _detailItem(String label, String value) {
    return SizedBox(
      width: 150,
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      allowHorizontalScroll: false,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: true,
      onRegisterTap: widget.onRegisterTap,
      filters: _buildFilters(),
      childTable: _buildTable(),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniToggleGroup(
            labels: const ['전체', '주거', '상업'],
            selectedIndex: _spaceGroupIndex,
            onChanged: (i) => setState(() => _spaceGroupIndex = i),
          ),
          const SizedBox(width: 10),
          _MiniToggleGroup(
            labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
            selectedIndex: _areaGroupIndex,
            onChanged: (i) => setState(() => _areaGroupIndex = i),
          ),
          const SizedBox(width: 10),
          _MiniToggleGroup(
            labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
            selectedIndex: _datePresetIndex,
            onChanged: (i) {
              setState(() {
                _datePresetIndex = i;
                if (!_isDirectInput) {
                  _fromDate = null;
                  _toDate = null;
                }
              });
            },
          ),
          if (_isDirectInput) ...[
            const SizedBox(width: 10),
            _MiniBoxButton(
              text: _fmtDate(_fromDate),
              enabled: true,
              onTap: () async {
                final d = await _pickDate(context, _fromDate);
                if (d != null) setState(() => _fromDate = d);
              },
            ),
            const SizedBox(width: 8),
            _MiniBoxButton(
              text: _fmtDate(_toDate),
              enabled: true,
              onTap: () async {
                final d = await _pickDate(context, _toDate);
                if (d != null) setState(() => _toDate = d);
              },
            ),
            const SizedBox(width: 8),
            WebCommonButton.pill(
              text: '조회',
              onPressed: () {},
              type: WebButtonType.neutral,
              minWidth: 56,
              height: 28,
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniToggleGroup extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _MiniToggleGroup({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ToggleButtons(
      isSelected: List<bool>.generate(labels.length, (i) => i == selectedIndex),
      onPressed: onChanged,
      borderRadius: BorderRadius.circular(6),
      constraints: const BoxConstraints(minHeight: 28),
      borderWidth: 1,
      borderColor: const Color(0xFFCBD5E1),
      selectedBorderColor: const Color(0xFF111827),
      fillColor: Colors.white,
      selectedColor: Colors.black,
      color: const Color(0xFF111827),
      children: labels
          .map(
            (t) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            t,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      )
          .toList(),
    );
  }
}

class _MiniBoxButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final VoidCallback onTap;

  const _MiniBoxButton({
    required this.text,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
        ),
        alignment: Alignment.center,
        child: Text(text, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
