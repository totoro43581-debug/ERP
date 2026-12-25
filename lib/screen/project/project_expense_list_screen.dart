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
  bool _changing = false;
  Future<void> _change(Map<String,dynamic> row,String field,dynamic value) async {
    if(_changing) return;
    setState(()=>_changing=true);
    try {
      await ProjectExpenseRepository().accounting(row,field,value);
    } catch (_) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('회계 저장 실패 · 권한 또는 다른 직원의 변경 여부를 확인하세요.')));
    } finally {
      if(mounted) setState(() { _changing=false; _data=ProjectExpenseRepository().load(); });
    }
  }
  Widget _amount(Map<String,dynamic> row) => Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    Row(mainAxisSize:MainAxisSize.min,children:[
      for(final entry in const {'black':Color(0xFF333333),'gray':Color(0xFFAAAAAA),'blue':Color(0xFF7795BD),'yellow':Color(0xFFE7C449)}.entries)
        InkWell(onTap:_changing || row['paid']==true ? null : ()=>_change(row,'accounting_color',entry.key),child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:Container(width:12,height:12,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:entry.value),color:(row['paid']==true?'yellow':row['accounting_color'])==entry.key ? entry.value : Colors.transparent)))),
    ]),
    Text(money(row['supply'])),
  ]);
  Future<void> _date(Map<String,dynamic> row) async {
    final now=DateTime.now();
    final date=await showDatePicker(context:context,initialDate:DateTime.tryParse(row['planned_date']?.toString()??'')??now,firstDate:DateTime(2000),lastDate:DateTime(2100));
    if(date!=null&&mounted)await _change(row,'planned_date',DateFormat('yyyy-MM-dd').format(date));
  }
  Future<void> _note(Map<String,dynamic> row) async {
    String value=row['accounting_note']?.toString()??'';
    final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(title:const Text('비고'),content:TextFormField(initialValue:value,onChanged:(v)=>value=v,maxLength:2000,maxLines:3),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('저장'))]));
    if(result!=null&&mounted)await _change(row,'accounting_note',result);
  }
  Future<void> _paid(Map<String,dynamic> row,bool value) async {
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(value?'출금 확인':'출금 해제'),content:Text(value?'실제 지급이 완료되었습니까?':'출금 상태를 해제하고 기존 지급 유형으로 복귀하시겠습니까?'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('확인'))]));
    if(ok==true&&mounted)await _change(row,'paid',value);
  }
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
          columns:[for(final h in ['고객번호','프로젝트','시공품목','업체/일용직','정리날짜','출금','신고','금액(별도)','금액(포함)','날짜','세부사항','비고']) DataColumn(label:Text(h))],
          rows:[for(final r in rows) DataRow(cells:[
            for(final k in ['contract_no','project_name','category','vendor_name']) DataCell(Text('${r[k]??''}')),
            DataCell(Text(r['planned_date']?.toString()??'날짜 선택'),onTap:_changing?null:()=>_date(r)),
            DataCell(Checkbox(value:r['paid']==true,onChanged:_changing?null:(v)=>_paid(r,v==true))),
            DataCell(Checkbox(value:r['reported']==true,onChanged:_changing?null:(v)=>_change(r,'reported',v==true))),
            DataCell(_amount(r)),
            DataCell(Text(money(ProjectExpenseRepository.includedAmount((r['supply'] as num).toInt())))),
            DataCell(Text('(매) ${r['expense_date']??''}\n(등) ${DateTime.tryParse(r['registered_at']?.toString()??'')?.toLocal().toIso8601String().split('T').first??''}',style:const TextStyle(fontSize:12))),DataCell(Text('${r['memo']??''}')),
            DataCell(Text(r['accounting_note']?.toString().isNotEmpty==true?r['accounting_note'].toString():'내용'),onTap:_changing?null:()=>_note(r)),
          ])],
        )));
      })),
    ]));
}
