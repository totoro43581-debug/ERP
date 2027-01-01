import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../service/estimate_material_analyzer.dart';
import '../../../service/trade_catalog.dart';
import '../../estimate/estimate_catalog.dart';

/// One editable row per named estimate item. Equivalent model/price options
/// share a single action, but saved overrides are keyed by stable item codes.
class TradeItemRulesPanel extends StatefulWidget {
  final List<String> groups,materialCategories;
  final Map<String,dynamic> rules;
  final bool enabled,fillHeight;
  final String? filterCode;
  final List<Map<String,dynamic>> tradeRows,approvedVendors;
  final List<String> vendorCategories;
  final bool vendorLookupFailed;
  final void Function(List<String>,Map<String,dynamic>?) onChanged;
  const TradeItemRulesPanel({super.key,required this.groups,required this.rules,
    required this.materialCategories,required this.enabled,required this.onChanged,
    this.tradeRows=const [],this.filterCode,this.fillHeight=false,
    this.vendorCategories=const [],this.approvedVendors=const [],this.vendorLookupFailed=false});
  @override State<TradeItemRulesPanel> createState()=>_TradeItemRulesPanelState();
}
class _TradeItemRulesPanelState extends State<TradeItemRulesPanel>{
  static const teal=Color(0xff285B51),line=Color(0xffDDE5E3),muted=Color(0xff66736F);
  static const roomOptions=['현관','거실','주방','안방','방1','방2','방3','복도','거실 욕실','안방 욕실','베란다','다용도실','드레스룸','팬트리','발코니'];
  String search='';
  Map<String,(String,List<String>)> get catalog=>{for(final row in widget.tradeRows)
    row['code'].toString():(row['name'].toString(),List<String>.from(row['aliases'] as List))};
  String? tradeCode(String group,String code)=>TradeCatalog.estimateCodeFor(code,group,rules:widget.rules,catalog:catalog);
  String tradeName(String group,String code)=>catalog[tradeCode(group,code)]?.$1??'미분류';
  // Group identical names only when all existing rules and owners agree.
  List<({String group,String name,List<String> codes})> visibleItems(){
    final result=<String,({String group,String name,List<String> codes})>{};
    final q=search.trim().toLowerCase();
    final c=catalog;
    for(final group in widget.groups){
      for(final (code,name,spec,_) in estimateCatalog[group]??const <(String,String,String,int)>[]){
        final owner=TradeCatalog.estimateCodeFor(code,group,rules:widget.rules,catalog:c);
        if(widget.filterCode!=null&&(owner??'')!=widget.filterCode)continue;
        if(q.isNotEmpty&&![group,name,code,spec,c[owner]?.$1??'미분류'].any((v)=>v.toLowerCase().contains(q)))continue;
        final key=jsonEncode([group,name,owner,widget.rules[code]]);
        (result[key]??=(group:group,name:name,codes:<String>[])).codes.add(code);
      }
    }
    return result.values.toList();
  }
  List<MaterialScope> defaults(String group,String name,String code)=>
    EstimateMaterialAnalyzer.analyze([{'group':group,'name':name,'code':code}]);
  String shortGroup(String group)=>group.startsWith('주방가구(')?'주방가구':group;
  String spaces(Map? rule,List<MaterialScope> base){
    if(rule!=null&&rule['mode']!='auto'){
      if(rule['mode']=='none')return '공간 무관';
      if(rule['mode']=='choose')return '현장 선택';
      return (rule['rooms'] as List).join(' · ');
    }
    if(base.every((s)=>s.status==MaterialScopeStatus.excluded))return '공간 무관';
    final rooms=EstimateMaterialAnalyzer.suggestedRooms(base);
    return rooms.isEmpty?'현장 선택':rooms.join(' · ');
  }
  String materials(Map? rule,List<MaterialScope> base){
    if(rule!=null&&rule['mode']!='auto')return (rule['category']??'')==''?'해당 없음':'${rule['category']} · ${rule['part']}';
    final names={for(final s in base)if(s.status!=MaterialScopeStatus.excluded&&s.category.isNotEmpty)'${s.category} · ${s.part}'};
    return names.isEmpty?'해당 없음':names.join(' / ');
  }
  List<Map<String,dynamic>> candidatesFor(String? code){
    final disabled={for(final row in widget.tradeRows)if(row['active']!=true)row['code'].toString()};
    final categories=TradeCatalog.vendorCategoriesForTrade(code,catalog:catalog,inactiveCodes:disabled);
    return TradeCatalog.vendorsInCategories(widget.approvedVendors,categories);
  }

  static const partOptions=<String,List<String>>{
    '가구':['신발장','붙박이장','싱크대','후드','수납장','냉장고장','화장대'],
    '중문':['중문'],'도배지':['벽','천장','벽·천장'],'바닥재':['바닥'],
    '필름':['문','문틀','창틀','가구','몰딩','벽','적용 부위'],
    '타일':['벽','바닥','벽·바닥'],'조명':['천장','벽'],
    '거실 욕실':['양변기','세면대','세면대수전','샤워기 수전','거울','수납장'],
    '안방 욕실':['양변기','세면대','세면대수전','샤워기 수전','거울','수납장'],
  };
  Future<void> edit(String group,String name,List<String> codes) async{
    final current=widget.rules[codes.first] as Map?;
    final base=defaults(group,name,codes.first);
    final first=base.first;
    final excluded=base.every((s)=>s.status==MaterialScopeStatus.excluded);
    final inferred=EstimateMaterialAnalyzer.suggestedRooms(base);
    final hasTrade=widget.tradeRows.isNotEmpty;
    final owner=tradeCode(group,codes.first);
    final available=catalog;
    const suggestions={'23-001':'22','23-002':'01','23-003':'01','23-004':'22','23-005':'01','23-006':'01','23-007':'01','23-008':'01'};
    final suggestion=suggestions[codes.first];
    var selectedTrade=owner??((current?.containsKey('tradeCode')??false)?'':available.containsKey(suggestion)?suggestion!:'');
    var selectedVendor=TradeCatalog.linkedVendorId(codes.first,rules:widget.rules);
    var vendorCategory=selectedVendor.isEmpty?'':(current?['workVendorCategory']??'').toString();
    var mode=current?['mode']?.toString()??'auto';
    var spaceMode=mode=='auto'?(excluded?'none':inferred.isEmpty||base.any((s)=>s.status==MaterialScopeStatus.review)?'choose':'fixed'):mode;
    var rooms=<String>{...List<String>.from(mode=='auto'?inferred:(current?['rooms'] as List? ?? const []))};
    var cat=materialCategory(mode=='auto'?(excluded?'':first.category):(current?['category']?.toString()??''));
    var part=mode=='auto'?(excluded?'':first.part):(current?['part']?.toString()??'');
    final multiBase=base.where((s)=>s.status!=MaterialScopeStatus.excluded).map((s)=>'${s.category} · ${s.part}').toSet();
    final categories=<String>{'',...widget.materialCategories.map(materialCategory),'가구','중문','도배지','바닥재','필름','타일','조명','거실 욕실','안방 욕실','기타',cat};
    // Keep compound automatic rules intact until an actual space/material edit.
    void changeScope(){if(mode=='auto'&&multiBase.length>1)part='';mode=spaceMode;}
    final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final candidates=candidatesFor(selectedTrade);
      final valid=mode=='auto'||mode=='none'||((mode!='fixed'||(rooms.isNotEmpty&&rooms.length<=20))&&(cat.isEmpty||part.trim().isNotEmpty));
      const decoration=InputDecoration(border:OutlineInputBorder(),isDense:true);
      Widget field(String label,Widget child)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Row(
        crossAxisAlignment:CrossAxisAlignment.center,children:[
          SizedBox(width:88,child:Text(label,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w500))),
          Expanded(child:child),
        ],
      ));
      Widget dropdown(String key,String value,List<DropdownMenuItem<String>> items,ValueChanged<String?>? changed)=>
        DropdownButtonFormField<String>(key:ValueKey(key),value:value,isExpanded:true,decoration:decoration,
          items:items,onChanged:changed);
      String spaceLabel()=>spaceMode=='none'?'해당 없음':spaceMode=='choose'?'프로젝트에서 선택':rooms.join(' · ');
      Future<void> selectSpace() async{
        var draftMode=spaceMode;
        final draftRooms=<String>{...rooms};
        final options=<String>{...roomOptions,...rooms};
        final picked=await showDialog<Map<String,dynamic>>(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
          title:const Text('공간 선택',style:TextStyle(fontSize:16)),
          content:SizedBox(width:340,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
            RadioListTile<String>(dense:true,title:const Text('해당 없음'),value:'none',groupValue:draftMode,onChanged:(v)=>refresh(()=>draftMode=v!)),
            RadioListTile<String>(dense:true,title:const Text('프로젝트에서 선택'),value:'choose',groupValue:draftMode,onChanged:(v)=>refresh(()=>draftMode=v!)),
            const Divider(height:12),
            for(final room in options)CheckboxListTile(dense:true,title:Text(room),value:draftMode=='fixed'&&draftRooms.contains(room),
              onChanged:(v)=>refresh((){if(draftMode!='fixed')draftRooms.clear();draftMode='fixed';if(v==true){draftRooms.add(room);}else{draftRooms.remove(room);}})),
            TextButton(onPressed:()async{
              var custom='';
              final added=await showDialog<String>(context:c,builder:(d)=>AlertDialog(title:const Text('공간 추가'),
                content:TextField(maxLength:30,onChanged:(v)=>custom=v.trim(),autofocus:true),
                actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(d,custom),child:const Text('추가'))]));
              if(c.mounted&&added!=null&&added.isNotEmpty&&added!='미지정')refresh((){if(draftMode!='fixed')draftRooms.clear();draftMode='fixed';options.add(added);draftRooms.add(added);});
            },child:const Text('+ 공간 추가')),
          ]))),
          actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
            FilledButton(onPressed:draftMode=='fixed'&&(draftRooms.isEmpty||draftRooms.length>20)?null:()=>Navigator.pop(c,{'mode':draftMode,'rooms':draftRooms.toList()}),child:const Text('선택 완료'))],
        )));
        if(!ctx.mounted||picked==null)return;
        update((){
          spaceMode=picked['mode'] as String;
          rooms=Set<String>.from(picked['rooms'] as List);
          changeScope();
          if(spaceMode=='none'){cat='';part='';}
        });
      }
      Future<void> customPart() async{
        var value=part;
        final picked=await showDialog<String>(context:ctx,builder:(c)=>AlertDialog(
          title:const Text('시공 부위 입력'),
          content:TextFormField(initialValue:part,maxLength:100,autofocus:true,onChanged:(v)=>value=v.trim()),
          actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
            FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('적용'))],
        ));
        if(ctx.mounted&&picked!=null&&picked.trim().isNotEmpty)update((){changeScope();part=picked.trim();});
      }
      final parts=<String>{...partOptions[cat]??const <String>[],if(cat.isNotEmpty)name,if(part.isNotEmpty)part};
      return AlertDialog(
        title:Text(name,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
        content:SizedBox(width:440,child:SingleChildScrollView(child:Column(
          crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
          field('견적 분류',Text(shortGroup(group),style:const TextStyle(fontSize:14))),
          if(hasTrade)...[
            field('공종',dropdown('item-trade-code',selectedTrade,[
              const DropdownMenuItem(value:'',child:Text('미분류')),
              for(final row in widget.tradeRows)
                if(row['active']==true||row['code']==selectedTrade)
                  DropdownMenuItem(value:row['code'].toString(),child:Text(row['name'].toString())),
            ],(v)=>update((){if(selectedTrade!=(v??'')){selectedTrade=v??'';selectedVendor='';vendorCategory='';}}))),
            field('협력업체',dropdown('item-vendor:$selectedTrade:$selectedVendor',selectedVendor,[
              const DropdownMenuItem(value:'',child:Text('프로젝트에서 선택')),
              for(final v in candidates)DropdownMenuItem(value:v['id'].toString(),child:Text(v['name'].toString(),overflow:TextOverflow.ellipsis)),
              if(selectedVendor.isNotEmpty&&!candidates.any((v)=>v['id']==selectedVendor))
                DropdownMenuItem(value:selectedVendor,child:const Text('기존 업체 · 확인 필요')),
            ],widget.vendorLookupFailed||selectedTrade.isEmpty?null:(v)=>update((){
              selectedVendor=v??'';
              vendorCategory=selectedVendor.isEmpty?'':candidates.firstWhere((e)=>e['id']==selectedVendor)['category'].toString();
            }))),
            if(widget.vendorLookupFailed)const Text('업체 조회 실패 · 기존 선택 유지',style:TextStyle(fontSize:12,color:muted)),
          ],
          field('공간',InkWell(key:const ValueKey('item-space'),onTap:selectSpace,child:InputDecorator(
            decoration:decoration,child:Row(children:[Expanded(child:Text(spaceLabel(),style:const TextStyle(fontSize:14))),const Icon(Icons.arrow_drop_down,size:20)]),
          ))),
          field('마감재',dropdown('item-material:$cat',cat,[
            for(final c in categories)DropdownMenuItem(value:c,child:Text(c.isEmpty?'해당 없음':c)),
          ],(v)=>update((){
            if(cat==(v??''))return;
            if(spaceMode=='none'&&(v??'').isNotEmpty)spaceMode='choose';
            changeScope();cat=v??'';part='';
          }))),
          field('부위',dropdown('item-part:$cat:$part',part,[
            DropdownMenuItem(value:'',child:Text(cat.isEmpty?'해당 없음':'부위 선택')),
            if(cat.isNotEmpty)...[
              for(final value in parts)if(value.isNotEmpty)DropdownMenuItem(value:value,child:Text(value,overflow:TextOverflow.ellipsis)),
              const DropdownMenuItem(value:'__custom__',child:Text('직접 입력')),
            ],
          ],cat.isEmpty?null:(v){if(v=='__custom__'){customPart();}else{update((){changeScope();part=v??'';});}})),
          if(mode=='auto'&&multiBase.length>1)Text('기존 복수 부위 유지: ${multiBase.join(' / ')}',style:const TextStyle(fontSize:12,color:muted)),
          if(codes.length>1)Text('동일 품목 ${codes.length}종에 적용',style:const TextStyle(fontSize:12,color:muted)),
        ]))),
        actions:[
          if(!hasTrade)TextButton(onPressed:()=>Navigator.pop(ctx,{'reset':true}),child:const Text('자동 기본값')),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,<String,dynamic>{
            if(current!=null)...Map<String,dynamic>.from(current),
            'mode':mode,'rooms':mode=='fixed'?rooms.toList():<String>[],
            'category':mode=='none'||mode=='auto'?'':cat,'part':mode=='none'||mode=='auto'||cat.isEmpty?'':part.trim(),
            if(hasTrade)'tradeCode':selectedTrade,
            if(hasTrade)'vendorLinked':selectedVendor.isNotEmpty,
            if(hasTrade)'workVendorId':selectedVendor,
            if(hasTrade)'workVendorCategory':vendorCategory,
          }):null,child:const Text('적용')),
        ],
      );
    }));
    if(!mounted||result==null)return;
    if(result['reset']==true){widget.onChanged(codes,null);return;}
    if(hasTrade){
      result.remove('supplyVendorCategory');result.remove('supplyVendorId');
      if(result['vendorLinked']!=true){result.remove('vendorLinked');result.remove('workVendorId');result.remove('workVendorCategory');}
    }
    widget.onChanged(codes,result);
  }
  Widget itemRow(({String group,String name,List<String> codes}) item,bool wide){
    final code=item.codes.first;
    final base=defaults(item.group,item.name,code);
    final rule=widget.rules[code] as Map?;
    final owner=tradeName(item.group,code);
    final room=spaces(rule,base);
    final material=materials(rule,base);
    final candidates=candidatesFor(tradeCode(item.group,code));
    final linked=TradeCatalog.linkedVendorId(code,rules:widget.rules);
    final vendors=widget.vendorLookupFailed?'조회 실패':linked.isNotEmpty?
      (candidates.where((v)=>v['id']==linked).firstOrNull?['name']?.toString()??'업체 확인 필요'):
      candidates.isEmpty?'등록 없음':'프로젝트에서 선택';
    final name=Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
      Text(item.name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w500)),
      Text('${shortGroup(item.group)}${item.codes.length>1?' · ${item.codes.length}종':''}',style:const TextStyle(fontSize:11,color:muted)),
    ]);
    return InkWell(key:ValueKey('trade-item:$code'),onTap:widget.enabled?()=>edit(item.group,item.name,item.codes):null,
      child:Container(
        constraints:const BoxConstraints(minHeight:48),
        padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),
        decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:line))),
        child:Row(children:[
          if(wide)...[
            Expanded(flex:5,child:name),
            if(widget.tradeRows.isNotEmpty)Expanded(flex:3,child:Padding(padding:const EdgeInsets.only(right:8),child:Text(owner,style:TextStyle(fontSize:13,color:owner=='미분류'?muted:teal)))),
            if(widget.tradeRows.isNotEmpty)Expanded(flex:4,child:Padding(padding:const EdgeInsets.only(right:8),child:Text(vendors,style:const TextStyle(fontSize:13,color:muted)))),
            Expanded(flex:3,child:Text(room,style:const TextStyle(fontSize:13))),
            Expanded(flex:5,child:Text(material,style:const TextStyle(fontSize:13,color:muted))),
          ]else Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            name,
            const SizedBox(height:3),
            Text([if(widget.tradeRows.isNotEmpty)...[owner,vendors],room,material].join(' · '),style:const TextStyle(fontSize:12,color:muted)),
          ])),
          const SizedBox(width:8),
          const Icon(Icons.chevron_right,size:18,color:muted),
        ]),
      ));
  }

  @override Widget build(BuildContext context){
    final items=visibleItems();
    return LayoutBuilder(builder:(context,c){
      final wide=c.maxWidth>=(widget.tradeRows.isNotEmpty?680:540);
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.all(10),child:TextField(
          key:const ValueKey('trade-item-search'),
          onChanged:(v)=>setState(()=>search=v),
          decoration:const InputDecoration(hintText:'품목 검색',prefixIcon:Icon(Icons.search,size:18),isDense:true,border:OutlineInputBorder()),
        )),
        if(wide)Container(color:const Color(0xffF5F8F7),padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),child:Row(children:[
          const Expanded(flex:5,child:Text('견적 품목',style:TextStyle(fontSize:12,color:muted))),
          if(widget.tradeRows.isNotEmpty)const Expanded(flex:3,child:Text('공종',style:TextStyle(fontSize:12,color:muted))),
          if(widget.tradeRows.isNotEmpty)const Expanded(flex:4,child:Text('협력업체',style:TextStyle(fontSize:12,color:muted))),
          const Expanded(flex:3,child:Text('공간',style:TextStyle(fontSize:12,color:muted))),
          const Expanded(flex:5,child:Text('마감재 · 부위',style:TextStyle(fontSize:12,color:muted))),
          const SizedBox(width:26),
        ])),
        if(items.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('해당 품목이 없습니다.',style:TextStyle(fontSize:13,color:muted))),
        if(widget.fillHeight)Expanded(child:ListView.builder(
          key:ValueKey('trade-items:${widget.filterCode}'),
          itemCount:items.length,itemBuilder:(_,i)=>itemRow(items[i],wide),
        ))else for(final item in items)itemRow(item,wide),
      ]);
    });
  }
}
