import 'package:flutter/material.dart';
import 'expense_input_row.dart';
import 'expense_accounting_style.dart';
import 'project_expense_reference.dart';
import 'package:hoho/service/project_expense_repository.dart';
import 'package:intl/intl.dart';


class ProjectExpenseTabContent extends StatefulWidget {
  final String projectId;
  const ProjectExpenseTabContent({super.key, required this.projectId});

  @override
  State<ProjectExpenseTabContent> createState() => _ProjectExpenseTabContentState();
}

class _ProjectExpenseTabContentState extends State<ProjectExpenseTabContent> {
  final _rows = <ExpenseDraft>[ExpenseDraft()];
  final _repo = ProjectExpenseRepository();
  final _pendingDates = <String, DateTime>{};
  List<Map<String,dynamic>> _saved = [];
  bool _loadingSaved = true, _saving = false, _savedError = false;
  Future<void> _loadSaved() async {
    if (!mounted) return;
    setState(()=>_loadingSaved=true);
    try {
      final rows = await _repo.load(widget.projectId);
      if (mounted) setState(() { _saved=rows; _rows.removeWhere((draft)=>rows.any((r)=>r['id'].toString()==draft.id)); if(_rows.isEmpty) _rows.add(ExpenseDraft()); _pendingDates.removeWhere((id, date) => !rows.any((r) => r['id'].toString()==id && r['expense_date']==null)); _loadingSaved=false; _savedError=false; });
    } catch (_) {
      if (mounted) setState(() { _loadingSaved=false; _savedError=true; });
    }
  }
  Future<void> _save() async {
    if (_saving || _loadingSaved || _savedError || _testProject) return;
    final rows = _rows.where((r)=>!r.isEmpty).toList();
    if(rows.isNotEmpty&&(_vendorLoading||_vendorError||_catalogRevision==null))return;
    if(rows.isEmpty && _pendingDates.isEmpty) return;
    String? error;
    final entries = <Map<String,dynamic>>[];
    for(final r in rows) {
      final amount=int.tryParse(r.supply);
      if(r.vendorId.isEmpty || r.category.isEmpty || amount==null || amount<=0 || amount>900000000000000 || (r.dateInput.isNotEmpty && r.date==null)) {
        error='업체, 품목, 0원 초과 별도금액을 확인하세요. 날짜는 비워두거나 올바른 월일을 입력하세요.'; break;
      }
      entries.add({'id':r.id,'vendorId':r.vendorId,'category':r.category,'orderId':r.orderId,'supply':amount,'memo':r.memo,'date':r.date?.toIso8601String().split('T').first});
    }
    if(error!=null) {
      await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('입력 확인'),content:Text(error!),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
      return;
    }
    final dates = Map<String, DateTime>.of(_pendingDates);
    final datedEntries = entries.where((e) => e['date'] != null).toList();
    final count = datedEntries.length + dates.length;
    final supply = datedEntries.fold<int>(0, (sum, e) => sum + (e['supply'] as int)) +
        _saved.where((e) => dates.containsKey(e['id'].toString())).fold<int>(0, (sum, e) => sum + (e['supply'] as num).toInt());
    setState(()=>_saving=true);
    try {
      if (count > 0) {
        final money = NumberFormat('#,##0');
        final included = money.format(datedEntries.fold<int>(0,(sum,e)=>sum+ProjectExpenseRepository.includedAmount(e['supply'] as int)) +
          _saved.where((e)=>dates.containsKey(e['id'].toString())).fold<int>(0,(sum,e)=>sum+ProjectExpenseRepository.includedAmount((e['supply'] as num).toInt())));
        final ok = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
          title:const Text('지출 저장 확인'),
          content:Text('날짜가 입력된 지출은 통합 결제내역에 반영됩니다.\n\n반영 건수: $count건\n금액(별도): ${money.format(supply)}원\n금액(포함): ${included}원\n\n날짜와 금액을 다시 확인해 주세요.'),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('확인 및 저장'))],
        ));
        if (!mounted || ok != true) return;
      }
      await _repo.saveBatch(widget.projectId,entries,dates,catalogRevision:_catalogRevision);
      if (!mounted) return;
      setState(() {
        _rows.clear(); _rows.add(ExpenseDraft());
        _pendingDates.clear(); _loadingSaved=true;
      });
      await _refreshAll();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('지출 저장 완료')));
    } catch (e) {
      final message=e.toString().contains('catalog revision conflict')?'항목관리 정보가 변경되었습니다. 입력을 유지하고 업체 목록을 갱신합니다.':e.toString().contains('invalid vendor')||e.toString().contains('invalid order link')?'업체 분류 또는 발주 연결을 다시 확인하세요. 입력은 유지됩니다.':'저장 결과를 확인하지 못했습니다. 입력을 유지하고 저장된 내역을 다시 조회합니다.';
      if(mounted) await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('저장 실패'),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
      if(mounted) await Future.wait([_loadSaved(),_loadVendors()]);
    } finally { if(mounted) setState(()=>_saving=false); }
  }
  Future<void> _deleteSaved(Map<String,dynamic> saved) async {
    if (_saving || _loadingSaved || _savedError || saved['can_delete']!=true) return;
    setState(()=>_saving=true);
    try {
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
        title:const Text('지출 삭제 확인'),
        content:Text('${saved['vendor_name']} · ${NumberFormat('#,##0').format(saved['supply'])}원\n\n삭제하면 결제내역과 실행가 합계에서도 제외됩니다. 삭제하시겠습니까?'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),
          TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('삭제'))],
      ));
      if (!mounted || ok!=true) return;
      await _repo.delete(widget.projectId,saved['id'].toString());
      if (!mounted) return;
      await _loadSaved();
    } catch (_) {
      if(mounted) await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('삭제 실패'),content:const Text('삭제 권한 또는 지출 상태를 확인하세요.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
      if(mounted) await _loadSaved();
    } finally { if(mounted) setState(()=>_saving=false); }
  }
  Future<void> _confirmDate(Map<String,dynamic> saved) async {
    if (_saving || _loadingSaved || _savedError) return;
    final id = saved['id'].toString();
    final draft = ExpenseDraft();
    final previous = _pendingDates[id];
    if (previous != null) draft.setDateInput(DateFormat('MM/dd').format(previous));
    final result = await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      shape: RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:const Text('지출 날짜 입력'),
      content:SizedBox(width:240,child:TextFormField(
        initialValue:draft.dateInput, autofocus:true, keyboardType:TextInputType.number,
        decoration:InputDecoration(labelText:'${draft.year}년 월일 (MM/DD)',hintText:'1225',errorText:draft.dateInput.isNotEmpty && draft.date==null ? '월일을 확인하세요' : null),
        onChanged:(v)=>update(()=>draft.setDateInput(v)),
      )),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
        if(previous!=null) TextButton(onPressed:()=>Navigator.pop(ctx,'clear'),child:const Text('날짜 지우기')),
        TextButton(onPressed:draft.date==null ? null : ()=>Navigator.pop(ctx,'apply'),child:const Text('입력'))],
    )));
    if (!mounted || result==null || _saving) return;
    setState(() {
      if(result=='clear') { _pendingDates.remove(id); }
      else if(draft.date!=null) { _pendingDates[id]=draft.date!; }
    });
  }
  List<ExpenseVendorOption> _vendors = [];
  List<Map<String,dynamic>> _orders=[];
  int? _catalogRevision;
  bool _testProject=false;
  bool _vendorLoading = true;
  bool _vendorError = false;
  @override
  void initState() {
    super.initState();
    _loadVendors();
    _loadSaved();
  }
  Future<void> _loadVendors() async {
    if(!mounted)return;
    setState(()=>_vendorLoading=true);
    try {
      final data=await _repo.context(widget.projectId);
      final vendors=expenseVendorOptions(data['vendors']);
      final orders=(data['orders'] as List? ?? const []).whereType<Map>().map((v)=>Map<String,dynamic>.from(v)).toList();
      if (mounted) setState(() { _vendors=vendors;_orders=orders;_testProject=data['isTestProject']==true;_catalogRevision=(data['catalogRevision'] as num?)?.toInt();_vendorLoading=false;_vendorError=false; });
    } catch (_) {
      if (mounted) setState(() { _vendorLoading=false;_vendorError=true; });
    }
  }
  Future<void> _refreshAll() async{await Future.wait([_loadSaved(),_loadVendors()]);}
  Future<void> _addFromOrder() async{
    if(_saving||_vendorLoading||_vendorError)return;
    final choice=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('발주에서 지출 추가'),
      content:SizedBox(width:520,height:320,child:_orders.isEmpty
        ?const Center(child:Text('연결 가능한 발주가 없습니다.'))
        :ListView.separated(itemCount:_orders.length,separatorBuilder:(_,i)=>const Divider(height:1),itemBuilder:(context,i){
          final o=_orders[i];
          return ListTile(dense:true,title:Text("${o['room']} · ${o['itemName']}"),
            subtitle:Text("${o['vendorName']} · ${o['vendorCategory']} · 지출 ${o['expenseCount']}건"),
            onTap:()=>Navigator.pop(ctx,o));
        })),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소'))]));
    if(!mounted||choice==null||_saving)return;
    final draft=ExpenseDraft()..linkOrder(choice);
    setState((){
      final index=_rows.indexWhere((r)=>r.isEmpty);
      if(index<0){_rows.add(draft);}else{_rows[index]=draft;}
    });
  }
  String get _total => NumberFormat('#,##0').format(_rows.fold<int>(_saved.fold<int>(0,(sum,r)=>sum+(int.tryParse('${r['supply']}')??0)), (sum, row) => sum + (int.tryParse(row.supply) ?? 0)));
  Future<void> _remove(ExpenseDraft row) async {
    if (_saving || _rows.length <= 1) return;
    if (!row.isEmpty) {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('입력행 삭제'), content: const Text('작성 중인 입력행을 삭제하시겠습니까?'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제'))]));
      if (!mounted || ok != true) return;
    }
    if (!_saving && _rows.length > 1) setState(() => _rows.remove(row));
  }
  static const _teal = Color(0xFF285B51);
  static const _border = Color(0xFFDDE5E3);
  static const _columns = <(String, double)>[
    ('지급상태', 88), ('소분류', 120), ('업체 / 일용직', 120),
    ('금액(별도)', 100), ('금액(포함)', 100),
    ('세부사항', 130), ('날짜', 90),
  ];

  Widget _reference() => ProjectExpenseReference(
    key: ValueKey(widget.projectId),
    projectId: widget.projectId,
    expenses: _saved,
    execution: _loadingSaved || _savedError ? null : _saved.fold<int>(0, (sum, row) => sum + (int.tryParse('${row['supply']}') ?? 0)),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    if (constraints.maxWidth < 1000) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _expenseList(), const SizedBox(height: 12), _reference(),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 7, child: _expenseList()),
      const SizedBox(width: 12),
      Expanded(flex: 3, child: _reference()),
    ]);
  });

  Widget _expenseList() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,
      border: Border.all(color: _border), borderRadius: BorderRadius.circular(6)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('실행금액 정리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        Text('${_total}원', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _teal)),
        IconButton(tooltip:'회계 상태 새로고침',onPressed:_saving||_loadingSaved||_vendorLoading?null:_refreshAll,icon:const Icon(Icons.refresh,size:18)),
        const SizedBox(width:8),
        OutlinedButton.icon(onPressed:_saving||_vendorLoading||_vendorError||_testProject?null:_addFromOrder,icon:const Icon(Icons.link,size:16),label:const Text('발주 연결')),
        const SizedBox(width:8),
        FilledButton(onPressed: _saving || _loadingSaved || _savedError || _testProject ? null : _save, child: Text(_saving ? '저장 중' : '저장')),
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        final total = _columns.fold<double>(0, (sum, c) => sum + c.$2);
        final width = constraints.maxWidth > total ? constraints.maxWidth : total;
        return SingleChildScrollView(scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, child: Column(children: [
            Row(children: [
              for (final c in _columns)
                Container(width: c.$2 * width / total, height: 34,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  color: _teal,
                  child: Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
            for (final saved in _saved)
              Container(height:42, decoration:BoxDecoration(color:ExpenseAccountingStyle.background(saved),border:const Border(bottom:BorderSide(color:_border))),child:Row(children:[
                for(final (i,v) in [saved['expense_date']==null ? (_pendingDates.containsKey(saved['id'].toString()) ? '미저장' : '저장됨') : ExpenseAccountingStyle.label(saved),saved['trade_code']==null?'${saved['category']}':'${saved['category']}','${saved['vendor_name']}',NumberFormat('#,##0').format(saved['supply']),NumberFormat('#,##0').format(ProjectExpenseRepository.includedAmount((saved['supply'] as num).toInt())),[if(saved['order_id']!=null) '발주 연결',if((saved['estimate_item_name']??'').toString().isNotEmpty) saved['estimate_item_name'].toString(),(saved['memo']??'').toString()].where((s)=>s.isNotEmpty).join(' · '),'${saved['expense_date'] ?? (_pendingDates.containsKey(saved['id'].toString()) ? DateFormat('MM/dd').format(_pendingDates[saved['id'].toString()]!) : '날짜 입력')}'].indexed)
                  SizedBox(width:_columns[i].$2*width/total,child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child: i==0 && saved['can_delete']==true ? Row(children:[Expanded(child:Text(v,style:const TextStyle(fontSize:11),overflow:TextOverflow.ellipsis)),InkWell(onTap:_saving || _loadingSaved || _savedError ? null : ()=>_deleteSaved(saved),child:const Tooltip(message:'지출 삭제',child:Icon(Icons.delete_outline,size:16,color:Color(0xFFB84040))))]) : i==6 && saved['expense_date']==null ? InkWell(onTap:_saving || _loadingSaved ? null : ()=>_confirmDate(saved),child:Text(v,style:const TextStyle(fontSize:13,color:_teal,decoration:TextDecoration.underline))) : Text(v,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13))))
              ])),
            for (final row in _rows)
              IgnorePointer(key:ObjectKey(row),ignoring:_saving, child:ExpenseInputRow(key: ObjectKey(row), draft: row,
                vendors: _vendors,
                widths: [for (final c in _columns) c.$2 * width / total],
                onAdd: () => setState(() => _rows.insert(_rows.indexOf(row) + 1, ExpenseDraft())),
                onRemove: () => _remove(row), canRemove: _rows.length > 1,
                onChanged: () => setState(() {}))),
            if (_vendorLoading) const Text('업체 불러오는 중…')
            else if (_vendorError) TextButton(onPressed: _loadVendors, child: const Text('업체 조회 실패 · 다시 시도'))
            else if (_testProject) const Text('테스트 프로젝트는 실제 지출 및 결제 집계에서 제외됩니다.')
            else if (_vendors.isEmpty) const Text('등록된 실제 승인 업체가 없습니다.'),
            if(_loadingSaved) const Text('저장된 지출 조회 중…')
            else if(_savedError) TextButton(onPressed:_loadSaved,child:const Text('지출 조회 실패 · 다시 시도')),
            const Padding(padding: EdgeInsets.all(8), child: Text('업체와 실제 작업 분류를 선택하거나 발주를 연결한 후 금액을 직접 입력하세요. 저장 전에는 반영되지 않습니다.',
              style: TextStyle(fontSize: 12, color: Color(0xFF66736F)))),
          ])));
      }),
    ]),
  );
}
