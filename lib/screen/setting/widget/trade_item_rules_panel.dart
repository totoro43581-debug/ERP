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
    if(rule!=null&&rule['mode']!='auto'){
      final entries=EstimateMaterialAnalyzer.materialEntries(rule);
      return entries.isEmpty?'해당 없음':entries.map((e)=>'${e.$1} · ${e.$2}').join(' / ');
    }
    final names={for(final s in base)if(s.status!=MaterialScopeStatus.excluded&&s.category.isNotEmpty)'${s.category} · ${s.part}'};
    return names.isEmpty?'해당 없음':names.join(' / ');
  }
  List<Map<String,dynamic>> candidatesFor(String? code,List<String> items){
    final disabled={for(final row in widget.tradeRows)if(row['active']!=true)row['code'].toString()};
    final categories=TradeCatalog.vendorCategoriesForTrade(code,catalog:catalog,inactiveCodes:disabled);
    return TradeCatalog.vendorsForItems(TradeCatalog.vendorsInCategories(widget.approvedVendors,categories),items);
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
    final excluded=base.every((s)=>s.status==MaterialScopeStatus.excluded);
    final inferred=EstimateMaterialAnalyzer.suggestedRooms(base);
    final hasTrade=widget.tradeRows.isNotEmpty;
    final owner=tradeCode(group,codes.first);
    final available=catalog;
    const suggestions={'23-001':'22','23-002':'01','23-003':'01','23-004':'22','23-005':'01','23-006':'01','23-007':'01','23-008':'01'};
    final suggestion=suggestions[codes.first];
    var selectedTrade=owner??((current?.containsKey('tradeCode')??false)?'':available.containsKey(suggestion)?suggestion!:'');
    var selectedVendors=TradeCatalog.linkedVendorIds(codes.first,rules:widget.rules).toSet();
    var mode=current?['mode']?.toString()??'auto';
    var spaceMode=mode=='auto'?(excluded?'none':inferred.isEmpty||base.any((s)=>s.status==MaterialScopeStatus.review)?'choose':'fixed'):mode;
    var rooms=<String>{...List<String>.from(mode=='auto'?inferred:(current?['rooms'] as List? ?? const []))};
    final materials=<String,Set<String>>{};
    final entries=mode=='auto'?
      base.where((s)=>s.status!=MaterialScopeStatus.excluded&&s.category.isNotEmpty).map((s)=>(s.category,s.part)):
      EstimateMaterialAnalyzer.materialEntries(current??{});
    for(final entry in entries){
      (materials[materialCategory(entry.$1)]??=<String>{}).add(entry.$2);
    }
    final multiBase=base.where((s)=>s.status!=MaterialScopeStatus.excluded).map((s)=>'${s.category} · ${s.part}').toSet();
    final categories=<String>{...widget.materialCategories.map(materialCategory),'가구','중문','도배지','바닥재','필름','타일','조명','거실 욕실','안방 욕실','기타',...materials.keys}..remove('');
    void changeScope(){mode=spaceMode;}
    final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final candidates=candidatesFor(selectedTrade,codes);
      final materialPairs=[for(final e in materials.entries)for(final part in e.value)(e.key,part)];
      final valid=selectedVendors.length<=100&&(mode=='auto'||mode=='none'||((mode!='fixed'||(rooms.isNotEmpty&&rooms.length<=20))&&materials.values.every((v)=>v.isNotEmpty&&v.every((p)=>p.trim().isNotEmpty))&&materialPairs.length<=100));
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
      Widget picker(String key,String label,VoidCallback? open)=>InkWell(key:ValueKey(key),onTap:open,child:InputDecorator(decoration:decoration,child:Row(children:[Expanded(child:Text(label,style:const TextStyle(fontSize:14))),const Icon(Icons.arrow_drop_down,size:20)])));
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
          if(spaceMode=='none')materials.clear();
        });
      }
      Future<Set<String>?> checkOptions(String title,Map<String,String> options,Set<String> initial,{String? emptyHint}) async{
        final draft=<String>{...initial};
        return showDialog<Set<String>>(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
          title:Text(title,style:const TextStyle(fontSize:16)),
          content:SizedBox(width:360,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
            if(emptyHint!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:Text(emptyHint,style:const TextStyle(fontSize:12,color:muted))),
            for(final e in options.entries)CheckboxListTile(
              key:ValueKey('multi:$title:${e.key}'),dense:true,title:Text(e.value),value:draft.contains(e.key),
              onChanged:(v)=>refresh((){if(v==true){draft.add(e.key);}else{draft.remove(e.key);}})),
            if(options.isEmpty)const Text('선택 가능한 항목 없음'),
          ]))),
          actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
            FilledButton(onPressed:()=>Navigator.pop(c,draft),child:const Text('선택 완료'))],
        )));
      }
      Future<void> selectVendors() async{
        final options=<String,String>{for(final v in candidates)v['id'].toString():v['name'].toString()};
        for(final id in selectedVendors){options.putIfAbsent(id,()=> '기존 업체 · 확인 필요');}
        final picked=await checkOptions('협력업체 선택',options,selectedVendors,emptyHint:'선택하지 않으면 프로젝트에서 해당 공종 업체를 선택합니다.');
        if(ctx.mounted&&picked!=null)update(()=>selectedVendors=picked);
      }
      Future<void> selectMaterials() async{
        final picked=await checkOptions('마감재 선택',{for(final c in categories)c:c},materials.keys.toSet(),emptyHint:'해당 없음은 선택을 모두 해제하세요.');
        if(!ctx.mounted||picked==null)return;
        update((){
          if(spaceMode=='none'&&picked.isNotEmpty)spaceMode='choose';
          changeScope();
          materials.removeWhere((c,_)=>!picked.contains(c));
          for(final c in picked){materials.putIfAbsent(c,()=> <String>{});}
        });
      }
      Future<void> selectParts(String cat) async{
        final draft=<String>{...materials[cat]??const <String>{}};
        final options=<String>{...partOptions[cat]??const <String>[],name,...draft}..remove('');
        final picked=await showDialog<Set<String>>(context:ctx,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
          title:Text('$cat · 부위 선택',style:const TextStyle(fontSize:16)),
          content:SizedBox(width:340,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
            for(final part in options)CheckboxListTile(key:ValueKey('part:$cat:$part'),dense:true,title:Text(part),value:draft.contains(part),
              onChanged:(v)=>refresh((){if(v==true){draft.add(part);}else{draft.remove(part);}})),
            TextButton(onPressed:()async{
              var value='';
              final custom=await showDialog<String>(context:c,builder:(d)=>AlertDialog(title:const Text('부위 추가'),
                content:TextField(maxLength:100,autofocus:true,onChanged:(v)=>value=v.trim()),
                actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(d,value),child:const Text('추가'))]));
              if(c.mounted&&custom!=null&&custom.isNotEmpty)refresh((){options.add(custom);draft.add(custom);});
            },child:const Text('+ 부위 추가')),
          ]))),
          actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
            FilledButton(onPressed:draft.isEmpty?null:()=>Navigator.pop(c,draft),child:const Text('선택 완료'))],
        )));
        if(ctx.mounted&&picked!=null)update((){changeScope();materials[cat]=picked;});
      }
      final vendorNames=[for(final id in selectedVendors)candidates.where((v)=>v['id']==id).firstOrNull?['name']?.toString()??'업체 확인 필요'];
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
            ],(v)=>update((){if(selectedTrade!=(v??'')){selectedTrade=v??'';selectedVendors.clear();}}))),
            field('협력업체',picker('item-vendor',selectedVendors.isEmpty?'프로젝트에서 선택':vendorNames.join(' · '),
              widget.vendorLookupFailed||selectedTrade.isEmpty?null:selectVendors)),
            if(widget.vendorLookupFailed)const Text('업체 조회 실패 · 기존 선택 유지',style:TextStyle(fontSize:12,color:muted)),
          ],
          field('공간',InkWell(key:const ValueKey('item-space'),onTap:selectSpace,child:InputDecorator(
            decoration:decoration,child:Row(children:[Expanded(child:Text(spaceLabel(),style:const TextStyle(fontSize:14))),const Icon(Icons.arrow_drop_down,size:20)]),
          ))),
          field('마감재',picker('item-material',materials.isEmpty?'해당 없음':materials.keys.join(' · '),selectMaterials)),
          if(materials.isEmpty)field('부위',const Text('해당 없음',style:TextStyle(fontSize:13,color:muted)))
          else for(final entry in materials.entries)
            field(materials.length==1?'부위':'${entry.key} 부위',picker('item-part:${entry.key}',entry.value.isEmpty?'부위 선택':entry.value.join(' · '),()=>selectParts(entry.key))),
          if(mode!='auto'&&materials.length>1&&spaceMode=='fixed')const Padding(padding:EdgeInsets.only(bottom:8),child:Text('선택한 공간에 각 마감재·부위를 적용합니다.',style:TextStyle(fontSize:12,color:muted))),
          if(mode=='auto'&&multiBase.length>1)Text('기존 복수 부위 유지: ${multiBase.join(' / ')}',style:const TextStyle(fontSize:12,color:muted)),
          if(codes.length>1)Text('동일 품목 ${codes.length}종에 적용',style:const TextStyle(fontSize:12,color:muted)),
        ]))),
        actions:[
          if(!hasTrade)TextButton(onPressed:()=>Navigator.pop(ctx,{'reset':true}),child:const Text('자동 기본값')),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,<String,dynamic>{
            if(current!=null)...Map<String,dynamic>.from(current),
            'mode':mode,'rooms':mode=='fixed'?rooms.toList():<String>[],
            'category':mode=='none'||mode=='auto'||materialPairs.isEmpty?'':materialPairs.first.$1,
            'part':mode=='none'||mode=='auto'||materialPairs.isEmpty?'':materialPairs.first.$2,
            'materials':mode=='none'||mode=='auto'?<Map<String,String>>[]:[for(final pair in materialPairs){'category':pair.$1,'part':pair.$2}],
            if(hasTrade)'tradeCode':selectedTrade,
            if(hasTrade)'vendorIds':selectedVendors.toList(),
          }):null,child:const Text('적용')),
        ],
      );
    }));
    if(!mounted||result==null)return;
    if(result['reset']==true){widget.onChanged(codes,null);return;}
    if((result['materials'] as List).length<=1)result.remove('materials');
    if(hasTrade){
      for(final key in ['supplyVendorCategory','supplyVendorId','vendorLinked','workVendorId','workVendorCategory']){result.remove(key);}
      if((result['vendorIds'] as List).isEmpty)result.remove('vendorIds');
    }
    widget.onChanged(codes,result);
  }
  Future<void> showLinkedVendors(String name,List<String> linked,List<Map<String,dynamic>> candidates) async{
    final byId={for(final v in candidates)v['id'].toString():v};
    final ids=linked.isEmpty?byId.keys.toList():linked;
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('$name · 협력업체',style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      content:SizedBox(width:360,child:SingleChildScrollView(child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
          if(widget.vendorLookupFailed)
            const Text('업체 조회 실패. 다시 조회해 주세요.',style:TextStyle(fontSize:13,color:muted))
          else...[
            Text(linked.isEmpty?'품목에 지정된 업체가 없습니다. 아래 공종 업체 중 프로젝트에서 선택합니다.':'연결된 협력업체 ${linked.length}곳',
              style:const TextStyle(fontSize:12,color:muted)),
            const SizedBox(height:8),
            if(ids.isEmpty)const Text('등록된 협력업체 없음',style:TextStyle(fontSize:13,color:muted)),
            for(final id in ids)
              Container(
                constraints:const BoxConstraints(minHeight:38),
                alignment:Alignment.centerLeft,
                padding:const EdgeInsets.symmetric(vertical:8),
                decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:line))),
                child:Text(byId[id]?['name']?.toString()??'기존 업체 · 확인 필요',style:const TextStyle(fontSize:13)),
              ),
          ],
        ],
      ))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    ));
  }
  Widget itemRow(({String group,String name,List<String> codes}) item,bool wide){
    final code=item.codes.first;
    final base=defaults(item.group,item.name,code);
    final rule=widget.rules[code] as Map?;
    final owner=tradeName(item.group,code);
    final room=spaces(rule,base);
    final material=materials(rule,base);
    final candidates=candidatesFor(tradeCode(item.group,code),item.codes);
    final linked=TradeCatalog.linkedVendorIds(code,rules:widget.rules);
    final vendorButton=TextButton(
      key:ValueKey('trade-vendors:$code'),
      style:TextButton.styleFrom(foregroundColor:teal,minimumSize:const Size(0,30),
        padding:const EdgeInsets.symmetric(horizontal:6),tapTargetSize:MaterialTapTargetSize.shrinkWrap,
        visualDensity:VisualDensity.compact,alignment:Alignment.centerLeft,
        textStyle:const TextStyle(fontSize:13,fontWeight:FontWeight.w500)),
      onPressed:()=>showLinkedVendors(item.name,linked,candidates),
      child:const Text('업체보기',maxLines:1),
    );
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
            if(widget.tradeRows.isNotEmpty)Expanded(flex:4,child:Align(alignment:Alignment.centerLeft,child:vendorButton)),
            Expanded(flex:3,child:Text(room,style:const TextStyle(fontSize:13))),
            Expanded(flex:5,child:Text(material,style:const TextStyle(fontSize:13,color:muted))),
          ]else Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            name,
            const SizedBox(height:3),
            Text([if(widget.tradeRows.isNotEmpty)owner,room,material].join(' · '),style:const TextStyle(fontSize:12,color:muted)),
          ])),
          if(!wide&&widget.tradeRows.isNotEmpty)vendorButton,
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
