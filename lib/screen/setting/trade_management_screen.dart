import 'package:flutter/material.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'widget/trade_selection_dialog.dart';
import 'widget/trade_item_rules_panel.dart';
import '../../service/material_repository.dart';
import 'package:hoho/screen/estimate/estimate_catalog.dart';

typedef TradeManagementData = ({
  List<Map<String,dynamic>> rows,
  int revision,
  Map<String,dynamic> rules,
  List<String> materialCategories,
  List<String> vendorCategories,
});

class TradeManagementScreen extends StatefulWidget {
  final Future<TradeManagementData> Function()? loadData;
  final Future<int> Function(int,List<Map<String,dynamic>>,Map<String,dynamic>)? saveData;
  final Future<List<Map<String,dynamic>>> Function()? loadVendors;
  const TradeManagementScreen({super.key,this.loadData,this.saveData,this.loadVendors});
  @override
  State<TradeManagementScreen> createState()=>_TradeManagementScreenState();
}
class _TradeManagementScreenState extends State<TradeManagementScreen> {
  List<Map<String,dynamic>> rows=[];
  int revision=0, selected=0;
  String? filterCode;
  Map<String,dynamic> rules={};
  List<String> materialCategories=[];
  List<Map<String,dynamic>> approvedVendors=[];
  bool vendorLookupFailed=false;
  bool busy=true, failed=false;
  final Set<String> vendorNames={};
  final name=TextEditingController();
  final Set<String> known = {};
  @override
  void initState(){super.initState();load();}
  @override
  void dispose(){name.dispose();super.dispose();}
  Future<void> load() async {
    setState((){busy=true;failed=false;});
    try{
      final data=await (widget.loadData?.call()??readData());
      List<Map<String,dynamic>> vendors=[];
      var lookupFailed=false;
      try{
        if(widget.loadVendors!=null){vendors=await widget.loadVendors!();}
        else if(widget.loadData==null){vendors=await TradeCatalog.approvedVendorChoices();}
      }catch(_){lookupFailed=true;}
      if(!mounted)return;
      setState((){
        rows=data.rows.map((r)=>{...r,'aliases':List<String>.from(r['aliases'] as List)}).toList();
        rules=Map<String,dynamic>.from(data.rules);
        materialCategories=data.materialCategories;
        approvedVendors=vendors;vendorLookupFailed=lookupFailed;
        vendorNames..clear()..addAll(data.vendorCategories);
        known..clear()..addAll(vendorNames);
        for(final row in rows){known.addAll(List<String>.from(row['aliases'] as List));}
        revision=data.revision;selected=0;fill();
      });
    }catch(_){if(mounted)setState(()=>failed=true);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<TradeManagementData> readData() async{
    final data=await TradeCatalog.load();
    List<String> categories=[];
    try{categories=await MaterialRepository().categories();}catch(_){/* built-in categories remain available */}
    return (rows:data,revision:TradeCatalog.revision,rules:TradeCatalog.itemRules,
      materialCategories:categories,vendorCategories:TradeCatalog.vendorCategories);
  }
  Iterable<String> get vendorSource=>known.where((v)=>!estimateCatalog.containsKey(v)||vendorNames.contains(v));
  void fill(){
    if(rows.isEmpty)return;
    name.text=rows[selected]['name'].toString();
  }
  void capture(){
    rows[selected]['name']=name.text.trim();
  }
  int owner(String value)=>rows.indexWhere((r)=>(r['aliases'] as List).contains(value));
  Future<void> toggle(String value,bool checked) async {
    final target=selected;
    final previous=owner(value);
    if(checked && previous>=0 && previous!=target){
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:const Text('공종 이동'),
        content:Text('$value: ${rows[previous]['name']} → ${rows[target]['name']}'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('이동'))]));
      if(ok!=true || !mounted)return;
    }
    setState((){
      if(previous>=0)(rows[previous]['aliases'] as List).remove(value);
      if(checked)(rows[target]['aliases'] as List).add(value);
    });
  }
  Future<void> addAlias() async {
    String value='';
    final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(
      title:const Text('업체 소분류 추가'),
      content:TextField(autofocus:true,onChanged:(v)=>value=v.trim(),decoration:const InputDecoration(labelText:'신규 소분류명')),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('추가'))]));
    if(!mounted || result==null || result.isEmpty)return;
    setState((){known.add(result);vendorNames.add(result);});
    await toggle(result,true);
  }
  Future<void> choose(String title,Iterable<String> source) async {
    final target=selected;
    final items=source.toSet();
    final initial=items.where((v)=>owner(v)==target).toSet();
    final result=await showTradeSelection(context,title:title,initial:initial,owners:{
      for(final v in items) v:owner(v)<0?null:rows[owner(v)]['name'].toString(),
    });
    if(result==null||!mounted)return;
    final moves=result.where((v)=>owner(v)>=0&&owner(v)!=target).toList();
    final removed=initial.difference(result);
    if(moves.isNotEmpty||removed.isNotEmpty){
      final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
        title:const Text('연결 변경 확인'),
        content:Text('다른 공종에서 이동 ${moves.length}개, 연결 해제 ${removed.length}개. 기존 지출 및 견적의 잠정 집계가 달라질 수 있습니다.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('확인'))]));
      if(ok!=true||!mounted)return;
    }
    setState((){
      for(final v in removed){(rows[target]['aliases'] as List).remove(v);}
      for(final v in result.difference(initial)){
        final previous=owner(v);
        if(previous>=0)(rows[previous]['aliases'] as List).remove(v);
        (rows[target]['aliases'] as List).add(v);
      }
    });
  }
  Future<void> rename() async {
    String value=name.text;
    final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(
      title:const Text('공종명 수정'),
      content:TextFormField(initialValue:value,autofocus:true,onChanged:(v)=>value=v.trim()),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('적용'))]));
    if(!mounted||result==null||result.isEmpty)return;
    setState((){name.text=result;capture();});
  }
  static final compactAction=TextButton.styleFrom(minimumSize:const Size(0,30),padding:const EdgeInsets.symmetric(horizontal:6),tapTargetSize:MaterialTapTargetSize.shrinkWrap,textStyle:const TextStyle(fontSize:12));
  Widget choices(String title,Iterable<String> source,{bool vendor=false,VoidCallback? refresh}){
    final items=source.toSet().where((v)=>owner(v)==selected).toList()..sort();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$title (${items.length})',style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600)),
      Wrap(spacing:4,runSpacing:0,children:[
        if(vendor)TextButton(style:compactAction,onPressed:busy?null:()async{await addAlias();refresh?.call();},child:const Text('+ 신규')),
        TextButton(style:compactAction,onPressed:busy?null:()async{await choose(title,source);refresh?.call();},child:const Text('+ 항목 연결')),
      ]),
      const Divider(height:1),
      if(items.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Text('연결된 항목 없음',style:TextStyle(fontSize:13,color:Color(0xFF66736F)))),
      for(final value in items)...[
        SizedBox(height:38,child:Row(children:[
          const SizedBox(width:8),
          Expanded(child:Tooltip(message:value,child:Text(value,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)))),
          IconButton(tooltip:'연결 해제',visualDensity:VisualDensity.compact,icon:const Icon(Icons.close,size:16),onPressed:busy?null:()async{
            final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('연결 해제'),content:Text('$value 연결을 해제하시겠습니까? 잠정 마진 집계에 영향을 줄 수 있습니다.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('취소')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('해제'))]));
            if(ok==true&&mounted){await toggle(value,false);refresh?.call();}
          }),
        ])),
        const Divider(height:1),
      ],
    ]);
  }
  void add(){
    capture();
    final next=rows.map((r)=>int.parse(r['code'].toString())).reduce((a,b)=>a>b?a:b)+1;
    setState((){rows.add({'code':next.toString().padLeft(2,'0'),'name':'새 공종','aliases':<String>[],'active':true});selected=rows.length-1;filterCode=rows[selected]['code'].toString();fill();});
  }
  Future<void> save() async {
    capture();
    setState(()=>busy=true);
    try{
      if(widget.saveData!=null){
        revision=await widget.saveData!(revision,rows,rules);
      }else{
        await TradeCatalog.save(revision,rows,rules:rules);
        revision=TradeCatalog.revision;
      }
      if(!mounted)return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('항목을 저장했습니다.')));
    }catch(_){
      if(mounted)await showDialog<void>(context:context,builder:(c)=>AlertDialog(title:const Text('저장 실패'),content:const Text('중복 분류, 빈 공종명, 권한 또는 다른 관리자의 변경 여부를 확인하세요. 입력은 유지됩니다.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('확인'))]));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> showVendorCategories() async{
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:Text('${rows[selected]['name']} · 업체 분류',style:const TextStyle(fontSize:16)),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
          choices('업체 소분류',vendorSource,vendor:true,refresh:(){if(ctx.mounted)refresh((){});}),
          const SizedBox(height:8),
          const Text('업체명·연락처는 업체관리에서 수정합니다. 동일 이름의 기존 견적 분류와 업체 분류는 연결을 공유합니다.',style:TextStyle(fontSize:12,color:Color(0xff66736F))),
        ],
      ))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    )));
  }
  Widget filterTile(String label,String? value)=>ListTile(
    dense:true,selected:filterCode==value,selectedTileColor:const Color(0xffEAF0EE),
    title:Text(label,style:const TextStyle(fontSize:14)),
    onTap:busy?null:()=>setState(()=>filterCode=value),
  );
  @override
  Widget build(BuildContext context){
    if(rows.isEmpty)return Center(child:busy?const CircularProgressIndicator():TextButton(onPressed:load,child:Text(failed?'조회 실패 · 다시 시도':'다시 조회')));
    final isTrade=filterCode!=null&&filterCode!.isNotEmpty;
    final selectedName=isTrade?rows[selected]['name'].toString():filterCode==null?'전체 품목':'미분류';
    return Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        const Text('항목관리',style:TextStyle(fontSize:20,fontWeight:FontWeight.w600)),
        const Spacer(),
        TextButton(onPressed:busy?null:add,child:const Text('+ 공종 추가')),
        FilledButton(onPressed:busy?null:save,child:const Text('저장')),
      ]),
      const SizedBox(height:12),
      Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        SizedBox(width:164,child:Column(children:[
          filterTile('전체 품목',null),
          filterTile('미분류',''),
          const Divider(height:12),
          Expanded(child:ReorderableListView.builder(buildDefaultDragHandles:true,
            onReorder:(oldIndex,newIndex){
              if(busy)return;
              capture();
              final code=rows[selected]['code'];
              setState((){if(newIndex>oldIndex)newIndex--;rows.insert(newIndex,rows.removeAt(oldIndex));selected=rows.indexWhere((r)=>r['code']==code);});
            },
            itemCount:rows.length,
            itemBuilder:(c,i)=>ListTile(
              key:ValueKey(rows[i]['code']),dense:true,selected:filterCode==rows[i]['code'],
              selectedTileColor:const Color(0xffEAF0EE),
              title:Text('${rows[i]['code']}  ${rows[i]['name']}',style:const TextStyle(fontSize:13)),
              subtitle:rows[i]['active']==true?null:const Text('사용 중지'),
              onTap:busy?null:(){capture();setState((){selected=i;filterCode=rows[i]['code'].toString();fill();});},
            ),
          )),
        ])),
        const VerticalDivider(width:20),
        Expanded(child:Container(
          decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffDDE5E3)),borderRadius:BorderRadius.circular(8)),
          clipBehavior:Clip.antiAlias,
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Padding(padding:const EdgeInsets.fromLTRB(12,8,8,8),child:Row(children:[
              Expanded(child:Text(selectedName,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
              if(isTrade)...[
                TextButton(style:compactAction,onPressed:busy?null:showVendorCategories,child:const Text('업체 분류')),
                PopupMenuButton<String>(
                  enabled:!busy,tooltip:'공종 관리',
                  onSelected:(v)async{
                    if(v=='rename'){await rename();}
                    if(v=='active'){setState(()=>rows[selected]['active']=rows[selected]['active']!=true);}
                    if(v=='legacy'){await choose('기존 견적 분류 연결',estimateCatalog.keys);}
                  },
                  itemBuilder:(_)=>[
                    const PopupMenuItem(value:'rename',child:Text('공종명 수정')),
                    PopupMenuItem(value:'active',child:Text(rows[selected]['active']==true?'사용 중지':'사용 시작')),
                    const PopupMenuItem(value:'legacy',child:Text('기존 견적 분류 연결')),
                  ],
                ),
              ],
            ])),
            const Divider(height:1),
            Expanded(child:TradeItemRulesPanel(
              groups:estimateCatalog.keys.toList(),rules:rules,
              materialCategories:materialCategories,enabled:!busy,
              tradeRows:rows,filterCode:filterCode,fillHeight:true,
              vendorCategories:vendorSource.toList(),approvedVendors:approvedVendors,vendorLookupFailed:vendorLookupFailed,
              onChanged:(codes,rule)=>setState((){for(final code in codes){if(rule==null){rules.remove(code);}else{rules[code]=rule;}}}),
            )),
          ]),
        )),
      ])),
    ]));
  }
}
