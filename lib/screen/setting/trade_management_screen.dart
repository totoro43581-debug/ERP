import 'package:flutter/material.dart';
import 'package:hoho/service/trade_catalog.dart';

class TradeManagementScreen extends StatefulWidget {
  const TradeManagementScreen({super.key});
  @override
  State<TradeManagementScreen> createState()=>_TradeManagementScreenState();
}
class _TradeManagementScreenState extends State<TradeManagementScreen> {
  List<Map<String,dynamic>> rows=[];
  int revision=0, selected=0;
  bool busy=true, failed=false;
  final name=TextEditingController(), aliases=TextEditingController();
  @override
  void initState(){super.initState();load();}
  @override
  void dispose(){name.dispose();aliases.dispose();super.dispose();}
  Future<void> load() async {
    setState((){busy=true;failed=false;});
    try{
      final data=await TradeCatalog.load();
      if(!mounted)return;
      setState((){rows=data;revision=TradeCatalog.revision;selected=0;fill();});
    }catch(_){if(mounted)setState(()=>failed=true);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  void fill(){
    if(rows.isEmpty)return;
    name.text=rows[selected]['name'].toString();
    aliases.text=(rows[selected]['aliases'] as List).join('\n');
  }
  void capture(){
    rows[selected]['name']=name.text.trim();
    rows[selected]['aliases']=aliases.text.split('\n').map((s)=>s.trim()).where((s)=>s.isNotEmpty).toList();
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
        SizedBox(width:180,child:ListView.builder(itemCount:rows.length,itemBuilder:(c,i)=>ListTile(dense:true,selected:i==selected,selectedTileColor:const Color(0xFFEAF0EE),title:Text('${rows[i]['code']}  ${rows[i]['name']}'),subtitle:rows[i]['active']==true?null:const Text('사용 중지'),onTap:busy?null:(){capture();setState((){selected=i;fill();});}))),
        const VerticalDivider(width:20),
        Expanded(child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('공종코드 ${rows[selected]['code']}'),
          const SizedBox(height:8),
          TextField(controller:name,enabled:!busy,decoration:const InputDecoration(labelText:'통합공종명',border:OutlineInputBorder())),
          const SizedBox(height:12),
          TextField(controller:aliases,enabled:!busy,minLines:8,maxLines:18,decoration:const InputDecoration(labelText:'업체 및 견적 연결 분류 (한 줄에 하나)',border:OutlineInputBorder())),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('사용 중'),value:rows[selected]['active']==true,onChanged:busy?null:(v)=>setState(()=>rows[selected]['active']=v)),
          const Text('분류 이동은 기존 공종에서 제거한 뒤 대상 공종에 추가하세요. 저장 시 전체 변경이 반영됩니다.',style:TextStyle(fontSize:13)),
        ]))),
      ])),
    ]));
  }
}
