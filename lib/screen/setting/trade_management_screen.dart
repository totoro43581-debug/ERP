import 'package:flutter/material.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'package:hoho/screen/estimate/estimate_catalog.dart';

class TradeManagementScreen extends StatefulWidget {
  const TradeManagementScreen({super.key});
  @override
  State<TradeManagementScreen> createState()=>_TradeManagementScreenState();
}
class _TradeManagementScreenState extends State<TradeManagementScreen> {
  List<Map<String,dynamic>> rows=[];
  int revision=0, selected=0;
  bool busy=true, failed=false;
  final name=TextEditingController();
  final Set<String> known = {};
  String query='';
  bool unlinkedOnly=false;
  @override
  void initState(){super.initState();load();}
  @override
  void dispose(){name.dispose();super.dispose();}
  Future<void> load() async {
    setState((){busy=true;failed=false;});
    try{
      final data=await TradeCatalog.load();
      if(!mounted)return;
      setState((){rows=data;known.addAll(TradeCatalog.vendorCategories);for(final row in rows){known.addAll(List<String>.from(row['aliases'] as List));}revision=TradeCatalog.revision;selected=0;fill();});
    }catch(_){if(mounted)setState(()=>failed=true);}
    finally{if(mounted)setState(()=>busy=false);}
  }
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
    setState(()=>known.add(result));
    await toggle(result,true);
  }
  Widget choices(String title,Iterable<String> source){
    final items=source.where((v)=>v.contains(query)&&(!unlinkedOnly||owner(v)<0)).toList()..sort();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      if(items.isEmpty)const Text('표시할 항목 없음'),
      Wrap(spacing:6,runSpacing:4,children:[
        for(final value in items) FilterChip(
          label:Text(owner(value)>=0 && owner(value)!=selected ? '$value · ${rows[owner(value)]['name']}' : value,style:const TextStyle(fontSize:13)),
          selected:owner(value)==selected,
          selectedColor:const Color(0xFFEAF0EE),
          onSelected:busy?null:(v)=>toggle(value,v)),
      ]),
    ]);
  }
  void add(){
    capture();
    final next=rows.map((r)=>int.parse(r['code'].toString())).reduce((a,b)=>a>b?a:b)+1;
    setState((){rows.add({'code':next.toString().padLeft(2,'0'),'name':'새 공종','aliases':<String>[],'active':true});selected=rows.length-1;fill();});
  }
  Future<void> save() async {
    capture();
    setState(()=>busy=true);
    try{
      await TradeCatalog.save(revision,rows);
      if(!mounted)return;
      revision=TradeCatalog.revision;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('항목을 저장했습니다.')));
    }catch(_){
      if(mounted)await showDialog<void>(context:context,builder:(c)=>AlertDialog(title:const Text('저장 실패'),content:const Text('중복 분류, 빈 공종명, 권한 또는 다른 관리자의 변경 여부를 확인하세요. 입력은 유지됩니다.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('확인'))]));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context){
    if(rows.isEmpty)return Center(child:busy?const CircularProgressIndicator():TextButton(onPressed:load,child:Text(failed?'조회 실패 · 다시 시도':'다시 조회')));
    return Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Text('항목관리',style:TextStyle(fontSize:20,fontWeight:FontWeight.w600)),const Spacer(),TextButton(onPressed:busy?null:add,child:const Text('+ 공종 추가')),FilledButton(onPressed:busy?null:save,child:const Text('저장'))]),
      const Text('공종명 및 연결 분류를 관리합니다. 기존 분류명은 과거 데이터 연결을 위해 유지하세요.',style:TextStyle(fontSize:13)),
      const SizedBox(height:12),
      Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        SizedBox(width:180,child:ReorderableListView.builder(buildDefaultDragHandles:true,onReorder:(oldIndex,newIndex){if(busy)return;capture();final code=rows[selected]['code'];setState((){if(newIndex>oldIndex)newIndex--;rows.insert(newIndex,rows.removeAt(oldIndex));selected=rows.indexWhere((r)=>r['code']==code);});},itemCount:rows.length,itemBuilder:(c,i)=>ListTile(key:ValueKey(rows[i]['code']),dense:true,selected:i==selected,selectedTileColor:const Color(0xFFEAF0EE),title:Text('${rows[i]['code']}  ${rows[i]['name']}'),subtitle:rows[i]['active']==true?null:const Text('사용 중지'),onTap:busy?null:(){capture();setState((){selected=i;fill();});}))),
        const VerticalDivider(width:20),
        Expanded(child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('공종코드 ${rows[selected]['code']}'),
          const SizedBox(height:8),
          TextField(controller:name,enabled:!busy,decoration:const InputDecoration(labelText:'통합공종명',border:OutlineInputBorder())),
          const SizedBox(height:12),
          TextField(enabled:!busy,onChanged:(v)=>setState(()=>query=v.trim()),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'분류 검색',isDense:true,border:OutlineInputBorder())),
          CheckboxListTile(contentPadding:EdgeInsets.zero,dense:true,title:const Text('미연결 항목만 보기'),value:unlinkedOnly,onChanged:busy?null:(v)=>setState(()=>unlinkedOnly=v??false)),
          Row(children:[const Spacer(),TextButton(onPressed:busy?null:addAlias,child:const Text('+ 업체 소분류 추가'))]),
          choices('업체 소분류 연결',known.where((v)=>!estimateCatalog.containsKey(v)||TradeCatalog.vendorCategories.contains(v))),
          const Divider(),
          choices('견적 분류 연결',estimateCatalog.keys),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('사용 중'),value:rows[selected]['active']==true,onChanged:busy?null:(v)=>setState(()=>rows[selected]['active']=v)),
          const Text('다른 공종의 항목을 선택하면 이동 확인 후 연결됩니다. 저장 시 전체 변경이 반영됩니다.',style:TextStyle(fontSize:13)),
        ]))),
      ])),
    ]));
  }
}
