// lib/screen/project/project_list_screen_web.dart
import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_table_style.dart';
import 'package:hoho/widget/web_common_button.dart';

class ProjectListScreenWeb extends StatefulWidget {
  final void Function(String id)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ProjectListScreenWeb({
    super.key,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ProjectListScreenWeb> createState() => _ProjectListScreenWebState();
}

class _ProjectListScreenWebState extends State<ProjectListScreenWeb> {
  int _limit = 25;
  String _query = '';

  Set<String> get _selectedDocs => __selectedDocs ??= {};
  Set<String>? __selectedDocs;

  int _spaceGroupIndex = 0; // 전체, 주거, 상업
  int _areaGroupIndex = 0;  // 전체, 시지·경산, 월성, 수성못, 침산
  String _statusFilter = '전체'; // 상태선택
  int _datePresetIndex = 0; // 전체, 오늘, 7일, 30일, 이번달, 직접입력
  DateTime? _fromDate;
  DateTime? _toDate;

  static const stages = {'contract': '계약', 'construct': '시공중', 'done': '완료', 'new': '접수', 'consult': '상담'};

  String _s(dynamic v) => (v ?? '').toString();

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      selected ? _selectedDocs.add(docId) : _selectedDocs.remove(docId);
    });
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
        _s(data['branch']),
        _s(data['siteMainName']),
        _s(data['siteSubName']),
      ],
    );
  }

  String _dateOnly(dynamic value) {
    if (value == null) return '-';
    try {
      if (value is Timestamp) {
        return value.toDate().toLocal().toIso8601String().split('T').first;
      }
      final s = value.toString().trim();
      if (s.isEmpty) return '-';
      return s.split('T').first;
    } catch (_) {
      return '-';
    }
  }

  // [+] 상세 정보 팝업 다이얼로그
  void _showDetailPopup(BuildContext context, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Text(
            '프로젝트 상세 정보',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _popupRow('계약번호', _s(data['contractNo'] ?? data['id']?.substring(0, 8))),
                  _popupRow('지점', _s(data['branch'])),
                  _popupRow('프로젝트명', _s(data['project'] ?? data['projectName'])),
                  _popupRow('동/호수', _s(data['address2'] ?? data['addressDetail'])),
                  _popupRow('평형', _s(data['area'])),
                  _popupRow('고객명', _s(data['customerName'])),
                  _popupRow('연락처', _s(data['phone1'])),
                  _popupRow('현장(정)', _s(data['siteMainName'])),
                  _popupRow('현장(부)', _s(data['siteSubName'])),
                  _popupRow('진행상태', stages[_s(data['status'])] ?? '계약'),
                  _popupRow('계약일자', _dateOnly(data['contractDate'] ?? data['createdAt'])),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('닫기', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _popupRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
          ),
          Expanded(
            child: Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance.collection('receptions').snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('프로젝트 조회 실패'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs;
        final visible = raw.where((d) {
          final data = d.data() as Map<String, dynamic>;
          if (!_notDeleted(data)) return false;
          final status = _s(data['status']);
          // 프로젝트 탭에서는 계약, 시공중, 완료 상태만 표시
          if (status != 'contract' && status != 'construct' && status != 'done') return false;
          if (_statusFilter != '전체' && stages[status] != _statusFilter) return false;
          return _matchQuery(data);
        }).toList();

        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final rows = visible.take(_limit).toList();
        final total = visible.length;

        if (rows.isEmpty) {
          return const Center(child: Text('표시할 프로젝트가 없습니다.'));
        }

        Text _nw(String t, {TextAlign a = TextAlign.left}) => Text(
          t,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textAlign: a,
        );

        return DataTable(
          headingRowColor: WebTableStyle.headingRowColor(),
          columnSpacing: 16,
          horizontalMargin: 12,
          headingRowHeight: 44,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 44,
          columns: const [
            DataColumn(label: Text('')), // [+] 버튼
            DataColumn(label: Text('')), // 체크박스
            DataColumn(label: Text('계약번호')),
            DataColumn(label: Text('지점')),
            DataColumn(label: Text('프로젝트')),
            DataColumn(label: Text('동/호수')),
            DataColumn(label: Text('평형')),
            DataColumn(label: Text('고객명')),
            DataColumn(label: Text('연락처')),
            DataColumn(label: Text('현장(정)')),
            DataColumn(label: Text('현장(부)')),
            DataColumn(label: Text('상태')),
            DataColumn(label: Text('계약일자')),
            DataColumn(label: Text('관리')),
          ],
          rows: List.generate(rows.length, (index) {
            final doc = rows[index];
            final data = doc.data() as Map<String, dynamic>;
            final isSelected = _selectedDocs.contains(doc.id);
            final rowData = {...data, 'id': doc.id};

            final contractNo = _s(data['contractNo'] ?? doc.id.substring(0, 8));
            final branch = _s(data['branch']);
            final project = _s(data['project'] ?? data['projectName']);
            final address2 = _s(data['address2'] ?? data['addressDetail']);
            final area = _s(data['area']);
            final customerName = _s(data['customerName']);
            final phone = _s(data['phone1']);
            final siteMain = _s(data['siteMainName']);
            final siteSub = _s(data['siteSubName']);
            final statusLabel = stages[_s(data['status'])] ?? '계약';
            final contractDate = _dateOnly(data['contractDate'] ?? data['createdAt']);

            void goDetail() => widget.onDetailTap?.call(rowData);
            void goEdit() => widget.onEditTap?.call(doc.id);

            return DataRow(
              selected: isSelected,
              cells: [
                DataCell(
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, size: 18, color: Colors.black),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _showDetailPopup(context, data),
                  ),
                ),
                DataCell(
                  Checkbox(
                    value: isSelected,
                    onChanged: (v) => _toggleSelection(doc.id, v ?? false),
                  ),
                ),
                DataCell(_nw(contractNo), onTap: goDetail),
                DataCell(_nw(branch), onTap: goDetail),
                DataCell(_nw(project), onTap: goDetail),
                DataCell(_nw(address2), onTap: goDetail),
                DataCell(_nw(area, a: TextAlign.center), onTap: goDetail),
                DataCell(_nw(customerName), onTap: goDetail),
                DataCell(_nw(phone), onTap: goDetail),
                DataCell(_nw(siteMain), onTap: goDetail),
                DataCell(_nw(siteSub), onTap: goDetail),
                DataCell(_nw(statusLabel), onTap: goDetail),
                DataCell(_nw(contractDate), onTap: goDetail),
                DataCell(
                  WebCommonButton.pill(
                    text: '수정',
                    type: WebButtonType.edit,
                    minWidth: 52,
                    height: 28,
                    onPressed: goEdit,
                  ),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  Widget _buildFilters() {
    return Row(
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
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFDCEEFF), width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _statusFilter,
              dropdownColor: Colors.white,
              items: const [
                DropdownMenuItem(value: '전체', child: Text('상태선택')),
                DropdownMenuItem(value: '계약', child: Text('계약')),
                DropdownMenuItem(value: '시공중', child: Text('시공중')),
                DropdownMenuItem(value: '완료', child: Text('완료')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _statusFilter = v);
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      fitColumns: true,
      showDeleteButton: false,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      filters: _buildFilters(),
      childTable: _buildTable(),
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
    final isSelected = List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return ToggleButtons(
      isSelected: isSelected,
      onPressed: onChanged,
      borderRadius: BorderRadius.circular(6),
      constraints: const BoxConstraints(minHeight: 28),
      borderWidth: 1,
      borderColor: const Color(0xFFDCEEFF),
      selectedBorderColor: const Color(0xFF000000),
      fillColor: Colors.white,
      selectedColor: Colors.black,
      color: const Color(0xFF000000),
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
