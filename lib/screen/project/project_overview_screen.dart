import 'package:flutter/material.dart';
import 'widget/project_overview_table.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/service/project_overview_repository.dart';
import 'package:hoho/widget/list/responsive_grid.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ProjectOverviewScreen extends StatefulWidget {
  final bool payments;
  final void Function(String, ErpData) onOpen;
  const ProjectOverviewScreen({super.key, required this.payments, required this.onOpen});
  @override
  State<ProjectOverviewScreen> createState() => _ProjectOverviewScreenState();
}

class _ProjectOverviewScreenState extends State<ProjectOverviewScreen> {
  late final records = ProjectOverviewRepository().watch();
  int limit = 25;
  String query = '';
  String money(dynamic value) => NumberFormat('#,##0.###').format(
      value is num ? value : num.tryParse('${value ?? ''}') ?? 0);

  @override
  Widget build(BuildContext context) => WebListScaffold(
    fitColumns: true, compactToolbar: true, showDeleteButton: false,
    limit: limit, onLimitChanged: (n) => setState(() => limit = n),
    searchHint: '프로젝트 검색', onSearchChanged: (v) => setState(() => query = v),
    filters: Text(widget.payments ? '입금 관리 · 계약 계획 기준' : '프로젝트 현황'),
    childTable: StreamBuilder<QuerySnapshot<ErpData>>(
      stream: records,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('조회 실패'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final entries = <GridEntry>[];
        for (final doc in snapshot.data!.docs) {
          final d = doc.data();
          if (!ProjectOverviewRepository.isProject(d)) continue;
          final name = (d['project'] ?? d['projectName'] ?? '').toString();
          final customer = (d['customerName'] ?? '').toString();
          final no = (d['contractNo'] ?? '').toString();
          if (!'$name $customer $no'.toLowerCase().contains(query.toLowerCase())) continue;
          final data = {...d, 'id': doc.id};
          if (widget.payments) {
            for (final p in ProjectOverviewRepository.paymentLabels.entries) {
              final amount = d['pay${p.key}Sum'];
              if (amount == null || amount == 0 || amount == '0') continue;
              entries.add((id: '${doc.id}-${p.key}', data: data, values: {
                '계약번호': no, '프로젝트명': name, '고객명': customer,
                '구분': p.value, '예정금액': money(amount),
                '예정일': (d['pay${p.key}Date'] ?? '').toString().split('T').first,
                '입금상태': d['pay${p.key}Checked'] == true ? '확인' : '미확인',
              }));
            }
          } else {
            entries.add((id: doc.id, data: data, values: {
              '계약번호': no, '프로젝트명': name, '고객명': customer,
              '계약일자': (d['contractDate'] ?? '').toString().split('T').first,
              '결제계획금액': money(d['payTotalSum']),
              '상태': const {'contract':'계약','construct':'시공중','done':'완료'}[d['status']] ?? '',
            }));
          }
        }
        entries.sort((a,b) => (b.data['contractDate'] ?? '').toString().compareTo((a.data['contractDate'] ?? '').toString()));
        if (!widget.payments && entries.isNotEmpty) return ProjectOverviewTable(rows: entries.take(limit).map((e)=>e.data).toList(), onOpen: widget.onOpen);
        if (entries.isEmpty) return const Center(child: Text('표시할 내역이 없습니다.'));
        return ResponsiveGrid(entries: entries.take(limit).toList(),
          selectable: false, strongHeader: true, actionWidth: 0,
          selected: const {}, onSelect: (_, __) {},
          onDetail: (d) => widget.onOpen(d['id'].toString(), d),
          columnWidths: const {'계약번호':90,'프로젝트명':220,'고객명':100,
            '계약일자':110,'결제계획금액':140,'상태':90,'구분':100,
            '예정금액':140,'예정일':110,'입금상태':100},
          priority: const ['프로젝트명','고객명','결제계획금액','예정금액','입금상태']);
      },
    ),
  );
}
