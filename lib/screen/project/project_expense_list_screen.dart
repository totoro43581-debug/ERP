import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_expense_repository.dart';

class ProjectExpenseListScreen extends StatefulWidget {
  const ProjectExpenseListScreen({super.key});
  @override
  State<ProjectExpenseListScreen> createState() => _ProjectExpenseListScreenState();
}
class _ProjectExpenseListScreenState extends State<ProjectExpenseListScreen> {
  late Future<List<Map<String,dynamic>>> _data = ProjectExpenseRepository().load();
  String money(dynamic n) => NumberFormat('#,##0.#').format(num.tryParse(n.toString()) ?? 0);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(12), child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('결제내역', style: TextStyle(fontSize: 20,fontWeight: FontWeight.w600))),
        IconButton(tooltip:'새로고침',onPressed:()=>setState(()=>_data=ProjectExpenseRepository().load()),icon:const Icon(Icons.refresh)),
      ]),
      Expanded(child: FutureBuilder<List<Map<String,dynamic>>>(future:_data,builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
        if(snapshot.hasError) return const Center(child:Text('결제내역 조회 실패 · DB 연결 및 권한을 확인하세요.'));
        final rows=snapshot.data??[];
        if(rows.isEmpty) return const Center(child:Text('등록된 지출내역이 없습니다.'));
        return SingleChildScrollView(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
          headingRowColor: const WidgetStatePropertyAll(Color(0xFF285B51)),
          headingTextStyle: const TextStyle(color:Colors.white,fontSize:13,fontWeight:FontWeight.w600),
          dataRowMinHeight:38,dataRowMaxHeight:38,
          columns:[for(final h in ['계약번호','프로젝트','소분류','업체','금액(별도)','금액(포함)','날짜','세부사항']) DataColumn(label:Text(h))],
          rows:[for(final r in rows) DataRow(cells:[
            for(final k in ['contract_no','project_name','category','vendor_name']) DataCell(Text('${r[k]??''}')),
            DataCell(Text(money(r['supply']))),
            DataCell(Text(money(ProjectExpenseRepository.includedAmount((r['supply'] as num).toInt())))),
            DataCell(Text('${r['expense_date']??''}')),DataCell(Text('${r['memo']??''}')),
          ])],
        )));
      })),
    ]));
}
