import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/list/responsive_grid.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ProjectListScreenWeb extends StatefulWidget {
  const ProjectListScreenWeb({super.key});
  @override
  State<ProjectListScreenWeb> createState() => _ProjectListScreenWebState();
}

class _ProjectListScreenWebState extends State<ProjectListScreenWeb> {
  int limit = 25;
  String query = '';
  static const stages = {'contract': '계약', 'construct': '시공중', 'done': '완료'};
  late final records = ErpStore.instance.collection('receptions').snapshots();
  @override
  Widget build(BuildContext context) => WebListScaffold(
      fitColumns: true,
      showDeleteButton: false,
      limit: limit,
      onLimitChanged: (n) => setState(() => limit = n),
      searchHint: '검색',
      onSearchChanged: (s) => setState(() => query = s),
      childTable: StreamBuilder(
          stream: records,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const Center(child: Text('프로젝트 조회 실패'));
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final entries = <GridEntry>[];
            for (final doc in snapshot.data!.docs) {
              final d = doc.data();
              final stage = stages[d['status']];
              if (stage == null || d['isDeleted'] == true) continue;
              String value(String key) => (d[key] ?? '').toString();
              final values = {
                '프로젝트명': (d['project'] ?? d['projectName'] ?? '').toString(),
                '진행상태': stage,
                '지점': value('branch'),
                '고객명': value('customerName'),
                '연락처': value('phone1'),
                '상담/계약': WebListUtils.assignedText(d),
                '현장 정담당자': value('siteMainName'),
                '현장 부담당자': value('siteSubName'),
                '디자이너': value('designerName'),
                '시공시작일': value('constructStart').split('T').first,
                '시공종료일': value('constructEnd').split('T').first,
                '입주예정일': value('moveInDate').split('T').first
              };
              if (WebListUtils.matchQuery(
                  query: query, candidates: values.values.toList()))
                entries.add((id: doc.id, data: d, values: values));
            }
            if (entries.isEmpty)
              return const Center(child: Text('표시할 프로젝트가 없습니다.'));
            entries.sort((a, b) => WebListUtils.pickCreatedAt(b.data)
                .compareTo(WebListUtils.pickCreatedAt(a.data)));
            return ResponsiveGrid(
                entries: entries.take(limit).toList(),
                selectable: false,
                actionWidth: 0,
                selected: const {},
                onSelect: (_, __) {},
                columnWidths: const {
                  '프로젝트명': 178,
                  '진행상태': 90,
                  '지점': 84,
                  '고객명': 84,
                  '연락처': 132,
                  '상담/계약': 100,
                  '현장 정담당자': 110,
                  '현장 부담당자': 110,
                  '디자이너': 90,
                  '시공시작일': 112,
                  '시공종료일': 112,
                  '입주예정일': 112
                },
                priority: const [
                  '프로젝트명',
                  '진행상태',
                  '고객명',
                  '연락처',
                  '상담/계약',
                  '현장 정담당자',
                  '시공시작일',
                  '시공종료일',
                  '지점',
                  '디자이너',
                  '현장 부담당자',
                  '입주예정일'
                ]);
          }));
}
