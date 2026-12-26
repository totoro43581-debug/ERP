import 'dart:async';
import 'package:flutter/material.dart';
import 'widget/expense_accounting_style.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_expense_repository.dart';

class ProjectExpenseListScreen extends StatefulWidget {
  const ProjectExpenseListScreen({super.key});
  @override
  State<ProjectExpenseListScreen> createState() => _ProjectExpenseListScreenState();
}
class _ProjectExpenseListScreenState extends State<ProjectExpenseListScreen> {
  late Future<Map<String,dynamic>> _data = _query();
  String _search='',_dateKey='expense_date',_sort='expense_date';
  bool _ascending=false;
  Timer? _debounce;
  Future<Map<String,dynamic>> _query()=>ProjectExpenseRepository().page(filter:_filter,search:_search,dateKey:_dateKey,from:_period?.start,to:_period?.end,sort:_sort,ascending:_ascending,page:_page,size:_size);
  void _reload({bool reset=false}){
    if(reset)_page=0;
    _selected.clear();
    _data=_query();
  }
  @override
  void dispose(){_debounce?.cancel();super.dispose();}
  bool _changing = false;
  String _filter='결제내역';
  int _page=0,_size=25;
  DateTimeRange? _period;
  final Set<String> _selected={};
  static const _filters=['결제내역','결제지급','일용직','결제완료','전체','누락'];
  void _selectFilter(String value)=>setState((){_filter=value;_reload(reset:true);});
  Future<void> _pickPeriod() async {
    final value=await showDateRangePicker(context:context,firstDate:DateTime(2000),lastDate:DateTime(2100),initialDateRange:_period);
    if(value!=null&&mounted)setState((){_period=value;_reload(reset:true);});
  }
  Widget _filterButton(String value)=>Padding(padding:const EdgeInsets.only(right:4),child:InkWell(
    borderRadius:BorderRadius.circular(6),onTap:value=='누락'?null:()=>_selectFilter(value),
    child:Container(height:30,alignment:Alignment.center,padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(border:Border(bottom:BorderSide(color:_filter==value?const Color(0xFF285B51):Colors.transparent,width:2))),child:Text(value=='누락'?'누락 (준비 중)':value,style:TextStyle(fontSize:14,color:_filter==value?const Color(0xFF285B51):const Color(0xFF66736F),fontWeight:_filter==value?FontWeight.w600:FontWeight.normal))),
  ));
  int _sum(Iterable<Map<String,dynamic>> rows,{bool included=false})=>rows.fold<int>(0,(sum,r)=>sum+(included?ProjectExpenseRepository.includedAmount((r['supply'] as num).toInt()):(r['supply'] as num).toInt()));

  Future<void> _change(Map<String,dynamic> row,String field,dynamic value) async {
    if(_changing) return;
    setState(()=>_changing=true);
    try {
      await ProjectExpenseRepository().accounting(row,field,value);
    } catch (_) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('회계 저장 실패 · 권한 또는 다른 직원의 변경 여부를 확인하세요.')));
    } finally {
      if(mounted) setState(() { _changing=false; _reload(); });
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
        IconButton(tooltip:'새로고침',onPressed:()=>setState(()=>_reload()),icon:const Icon(Icons.refresh)),
      ]),
      const SizedBox(height:8),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        for(final f in _filters)_filterButton(f),
      ])),
      const Divider(height:12,color:Color(0xFFDDE5E3)),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        SizedBox(height:30,child:DropdownButton<int>(value:_size,isDense:true,underline:const SizedBox(),items:[for(final n in [25,50,100])DropdownMenuItem(value:n,child:Text('$n건',style:const TextStyle(fontSize:14)))],onChanged:(v)=>setState((){_size=v??25;_reload(reset:true);}))),
        const SizedBox(width:12),
        DropdownButton<String>(value:_dateKey,isDense:true,items:const [
          DropdownMenuItem(value:'expense_date',child:Text('매니저 입력일')),
          DropdownMenuItem(value:'planned_date',child:Text('정리날짜')),
          DropdownMenuItem(value:'registered_at',child:Text('등록일')),
        ],onChanged:(v)=>setState((){_dateKey=v!;_reload(reset:true);})),
        TextButton.icon(onPressed:_pickPeriod,icon:const Icon(Icons.date_range_outlined,size:16),label:Text(_period==null?'전체 기간':'${DateFormat('yy/MM/dd').format(_period!.start)} ~ ${DateFormat('yy/MM/dd').format(_period!.end)}')),
        if(_period!=null)IconButton(tooltip:'기간 초기화',onPressed:()=>setState((){_period=null;_reload(reset:true);}),icon:const Icon(Icons.close,size:16)),
        const SizedBox(width:12),
        DropdownButton<String>(value:_sort,isDense:true,items:const [
          DropdownMenuItem(value:'expense_date',child:Text('매니저 입력일순')),
          DropdownMenuItem(value:'planned_date',child:Text('정리날짜순')),
          DropdownMenuItem(value:'registered_at',child:Text('등록일순')),
          DropdownMenuItem(value:'supply',child:Text('금액순')),
        ],onChanged:(v)=>setState((){_sort=v!;_reload(reset:true);})),
        IconButton(tooltip:_ascending?'오름차순':'내림차순',onPressed:()=>setState((){_ascending=!_ascending;_reload(reset:true);}),icon:Icon(_ascending?Icons.arrow_upward:Icons.arrow_downward,size:16)),
        SizedBox(width:240,height:34,child:TextField(decoration:const InputDecoration(isDense:true,prefixIcon:Icon(Icons.search,size:18),hintText:'고객번호·프로젝트·업체·공종',border:OutlineInputBorder()),onChanged:(v){_debounce?.cancel();_debounce=Timer(const Duration(milliseconds:350),(){if(mounted)setState((){_search=v.trim();_reload(reset:true);});});})),
      ])),
      const SizedBox(height:8),
      Expanded(child: FutureBuilder<Map<String,dynamic>>(future:_data,builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done) return const Center(child:CircularProgressIndicator());
        if(snapshot.hasError) return const Center(child:Text('결제내역 조회 실패 · DB 연결 및 권한을 확인하세요.'));
        final result=snapshot.data!;
        final count=(result['count'] as num).toInt();
        final last=count==0?0:(count-1)~/_size;
        final page=(result['page'] as num).toInt();
        final rows=(result['rows'] as List).map((r)=>Map<String,dynamic>.from(r as Map)).toList();
        final chosen=rows.where((r)=>_selected.contains(r['id'].toString())).toList();
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),decoration:BoxDecoration(color:const Color(0xFFF5F8F7),borderRadius:BorderRadius.circular(6)),child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
            Text('전체 ${count}건 · 별도 ${money(result['supply'])}원 · 포함 ${money(result['included'])}원',style:const TextStyle(fontSize:13)),
            const SizedBox(width:24),
            Text('현재 페이지 선택 ${chosen.length}건 · 별도 ${money(_sum(chosen))}원 · 포함 ${money(_sum(chosen,included:true))}원',style:const TextStyle(fontSize:13,color:Color(0xFF285B51),fontWeight:FontWeight.w600)),
          ]))),
          const SizedBox(height:8),
          Expanded(child:rows.isEmpty?const Center(child:Text('해당 결제내역이 없습니다.')):Container(decoration:BoxDecoration(border:Border.all(color:const Color(0xFFDDE5E3)),borderRadius:BorderRadius.circular(6)),clipBehavior:Clip.antiAlias,child:LayoutBuilder(builder:(context, constraints)=>SingleChildScrollView(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:ConstrainedBox(constraints:BoxConstraints(minWidth:constraints.maxWidth),child:DataTable(
          headingRowColor: const WidgetStatePropertyAll(Color(0xFFF5F8F7)),
          headingRowHeight:34,columnSpacing:12,horizontalMargin:10,dividerThickness:0.6,
          dataTextStyle:const TextStyle(fontSize:13,color:Color(0xFF202826)),
          headingTextStyle: const TextStyle(color:Color(0xFF202826),fontSize:13,fontWeight:FontWeight.w600),
          dataRowMinHeight:44,dataRowMaxHeight:44,
          columns:[for(final h in ['번호','선택','고객번호','프로젝트','시공품목','업체/일용직','정리날짜','출금','신고','금액(별도)','금액(포함)','날짜','세부사항','비고']) DataColumn(label:h=='선택'?Tooltip(message:'현재 페이지 전체 선택 / 해제',child:Row(mainAxisSize:MainAxisSize.min,children:[
            Checkbox(tristate:true,value:chosen.isEmpty?false:chosen.length==rows.length?true:null,
              materialTapTargetSize:MaterialTapTargetSize.shrinkWrap,
              visualDensity:VisualDensity.compact,
              onChanged:_changing||rows.isEmpty?null:(_)=>setState((){
                if(chosen.length==rows.length){_selected.clear();}
                else{_selected.addAll(rows.map((r)=>r['id'].toString()));}
              })),
            const Text('선택'),
          ])):Text(h),columnWidth: const ['프로젝트','세부사항','비고'].contains(h)?const FlexColumnWidth():null)],
          rows:[for(final r in rows) DataRow(color:WidgetStatePropertyAll(ExpenseAccountingStyle.background(r)),cells:[
            DataCell(Text('${page*_size+rows.indexOf(r)+1}')),
            DataCell(Checkbox(value:_selected.contains(r['id'].toString()),onChanged:(v)=>setState((){if(v==true){_selected.add(r['id'].toString());}else{_selected.remove(r['id'].toString());}}))),
            for(final k in ['contract_no','project_name','category','vendor_name']) DataCell(Text('${r[k]??''}')),
            DataCell(Text(r['planned_date']?.toString()??'날짜 선택'),onTap:_changing?null:()=>_date(r)),
            DataCell(Checkbox(value:r['paid']==true,onChanged:_changing?null:(v)=>_paid(r,v==true))),
            DataCell(Checkbox(value:r['reported']==true,onChanged:_changing?null:(v)=>_change(r,'reported',v==true))),
            DataCell(_amount(r)),
            DataCell(Text(money(ProjectExpenseRepository.includedAmount((r['supply'] as num).toInt())))),
            DataCell(Text('(매) ${r['expense_date']??''}\n(등) ${DateTime.tryParse(r['registered_at']?.toString()??'')?.toLocal().toIso8601String().split('T').first??''}',style:const TextStyle(fontSize:12))),DataCell(Text('${r['memo']??''}')),
            DataCell(Text(r['accounting_note']?.toString().isNotEmpty==true?r['accounting_note'].toString():'내용'),onTap:_changing?null:()=>_note(r)),
          ])],
        ))))))),
        Row(mainAxisAlignment:MainAxisAlignment.end,children:[
          IconButton(onPressed:page>0?()=>setState((){_page=page-1;_reload();}):null,icon:const Icon(Icons.chevron_left,size:18)),
          Text('${page+1} / ${last+1}',style:const TextStyle(fontSize:13)),
          IconButton(onPressed:page<last?()=>setState((){_page=page+1;_reload();}):null,icon:const Icon(Icons.chevron_right,size:18)),
        ]),
        ]);
      })),
    ]));
}
