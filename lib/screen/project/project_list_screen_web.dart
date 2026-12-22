import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/list/responsive_grid.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ProjectListScreenWeb extends StatefulWidget {
  final void Function(String docId, Map<String, dynamic> rowData)? onProjectTap;
  const ProjectListScreenWeb({super.key, this.onProjectTap});
  @override
  State<ProjectListScreenWeb> createState() => _ProjectListScreenWebState();
}

class _ProjectListScreenWebState extends State<ProjectListScreenWeb> {
  int limit = 25;
  String query = '';
  int _spaceGroupIndex = 0;
  int _areaGroupIndex = 0;
  int _datePresetIndex = 0;
  DateTime? _fromDate;
  DateTime? _toDate;

  static const stages = {'contract': '계약', 'construct': '시공중', 'done': '완료'};
  late final records = ErpStore.instance.collection('receptions').snapshots();

  String _s(dynamic v) => (v ?? '').toString();

  bool _matchFilters(Map<String, dynamic> data) {
    if (!WebListUtils.matchQuery(
        query: query,
        candidates: [
          _s(data['project']),
          _s(data['projectName']),
          _s(data['customerName']),
          _s(data['phone1']),
          _s(data['branch']),
          _s(data['contractNo']),
          _s(data['address2']),
          WebListUtils.assignedText(data),
          _s(data['siteMainName']),
          _s(data['designerName']),
        ])) {
      return false;
    }

    if (_spaceGroupIndex > 0) {
      final space = _s(data['spaceType'] ?? data['type'] ?? data['space']);
      if (_spaceGroupIndex == 1 && !space.contains('주거')) return false;
      if (_spaceGroupIndex == 2 && !space.contains('상업')) return false;
    }

    if (_areaGroupIndex > 0) {
      const branches = ['', '시지·경산', '월성', '수성못', '침산'];
      if (_areaGroupIndex < branches.length) {
        final target = branches[_areaGroupIndex];
        final docBranch = _s(data['branch']).trim();
        if (target == '시지·경산') {
          if (docBranch != '시지·경산' && !docBranch.contains('시지') && !docBranch.contains('경산')) {
            return false;
          }
        } else {
          if (docBranch != target) return false;
        }
      }
    }

    return true;
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    final init = initial ?? DateTime(now.year, now.month, now.day);
    return showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    final yy = (d.year % 100).toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yy-$mm-$dd';
  }

  Widget _filters() {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => setState(() => _spaceGroupIndex = i),
        ),
        const ListFilterDivider(),
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
          selectedIndex: _areaGroupIndex,
          onChanged: (i) => setState(() => _areaGroupIndex = i),
        ),
        const ListFilterDivider(),
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            setState(() {
              _datePresetIndex = i;
              if (i != 5) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_datePresetIndex == 5) ...[
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (mounted && d != null) setState(() => _fromDate = d);
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (d != null) setState(() => _toDate = d);
            },
          ),
          // 조회 버튼 등
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => WebListScaffold(
      fitColumns: true,
      compactToolbar: true,
      showDeleteButton: false,
      limit: limit,
      onLimitChanged: (n) => setState(() => limit = n),
      searchHint: '검색',
      onSearchChanged: (s) => setState(() => query = s),
      filters: _filters(),
      childTable: StreamBuilder(
          stream: records,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('프로젝트 조회 실패'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final entries = <GridEntry>[];
            for (final doc in snapshot.data!.docs) {
              final d = doc.data();
              final stage = stages[d['status']];
              if (stage == null || d['isDeleted'] == true) continue;
              if (!_matchFilters(d)) continue;

              String value(String key) => (d[key] ?? '').toString();
              final contractNo = value('contractNo').isNotEmpty
                  ? value('contractNo')
                  : doc.id.substring(0, math.min(doc.id.length, 6)).toUpperCase();

              final values = {
                '계약번호': contractNo,
                '지점': value('branch'),
                '프로젝트명': (d['project'] ?? d['projectName'] ?? '').toString(),
                '동호수': value('address2'),
                '평형': value('area'),
                '고객명': value('customerName'),
                '연락처': value('phone1'),
                '현장(정)': value('siteMainName'),
                '현장(부)': value('siteSubName'),
                '상태': stage,
                '계약일자': value('contractDate').split('T').first,
                '시공완료': value('constructEnd').split('T').first,
              };
              final dataWithId = {...d, 'id': doc.id};
              entries.add((id: doc.id, data: dataWithId, values: values));
            }
            if (entries.isEmpty) {
              return const Center(child: Text('표시할 프로젝트가 없습니다.'));
            }
            entries.sort((a, b) => WebListUtils.pickCreatedAt(b.data)
                .compareTo(WebListUtils.pickCreatedAt(a.data)));
            return ResponsiveGrid(
                entries: entries.take(limit).toList(),
                selectable: false,
                strongHeader: true,
                customCell: (key, entry) {
                  final value = entry.values[key] ?? '';
                  final color = key == '상태' ? (value == '계약' ? const Color(0xFF285B51) : value == '시공중' ? const Color(0xFF2563EB) : const Color(0xFF66736F)) : const Color(0xFF202826);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: color, fontWeight: key == '프로젝트명' || key == '상태' ? FontWeight.w500 : FontWeight.w400)),
                  );
                },
                actionWidth: 0,
                onDetail: (data) {
                  final id = data['id']?.toString() ?? '';
                  widget.onProjectTap?.call(id, data);
                },
                selected: const {},
                onSelect: (_, __) {},
                columnWidths: const {
                  '계약번호': 78,
                  '지점': 84,
                  '프로젝트명': 180,
                  '동호수': 90,
                  '평형': 64,
                  '고객명': 84,
                  '연락처': 120,
                  '현장(정)': 100,
                  '현장(부)': 100,
                  '상태': 80,
                  '계약일자': 100,
                  '시공완료': 100,
                },
                priority: const [
                  '계약번호',
                  '프로젝트명',
                  '고객명',
                  '상태',
                  '연락처',
                  '지점',
                  '동호수',
                  '평형',
                  '현장(정)',
                  '현장(부)',
                  '계약일자',
                  '시공완료'
                ]);
          }));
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
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFFDDE5E3), width: 1),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}
