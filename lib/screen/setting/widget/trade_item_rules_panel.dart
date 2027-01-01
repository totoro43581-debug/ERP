import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../service/estimate_material_analyzer.dart';
import '../../../service/trade_catalog.dart';
import '../../estimate/estimate_catalog.dart';
import '../../estimate/estimate_amount.dart' show won;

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
  Future<void> edit(String group,String name,List<String> codes) async{
    final base=defaults(group,name,codes.first);
    final current=widget.rules[codes.first] as Map?;
    final inferred=EstimateMaterialAnalyzer.suggestedRooms(base);
    final first=base.first;
    var mode=current?['mode']?.toString()??'auto';
    final owner=tradeCode(group,codes.first);
    final available=catalog;
    // Proposed classifications for the mixed '안심서비스' heading; saving is explicit.
    const suggestions={'23-001':'22','23-002':'01','23-003':'01','23-004':'22','23-005':'01','23-006':'01','23-007':'01','23-008':'01'};
    final suggestion=suggestions[codes.first];
    var selectedTrade=owner??((current is Map&&current.containsKey('tradeCode'))?'':available.containsKey(suggestion)?suggestion!:'');
    final hasTrade=widget.tradeRows.isNotEmpty;
    final work=TradeCatalog.itemVendorRule(codes.first,supply:false,rules:widget.rules);
    final supply=TradeCatalog.itemVendorRule(codes.first,supply:true,rules:widget.rules);
    var workCategory=work.category,workId=work.preferredId;
    var supplyCategory=supply.category,supplyId=supply.preferredId;
    final rooms=<String>{...List<String>.from(mode=='auto'?inferred:(current?['rooms'] as List? ?? inferred))};
    final options=<String>{...roomOptions,...rooms};
    var cat=materialCategory(mode=='auto'?first.category:(current?['category']?.toString()??first.category));
    var part=mode=='auto'?first.part:(current?['part']?.toString()??first.part);
    final categories=<String>{'',...widget.materialCategories.map(materialCategory),'가구','중문','도배지','바닥재','필름','타일','조명','거실 욕실','안방 욕실','기타',cat};
    final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final valid=mode=='auto'||mode=='none'||((mode!='fixed'||rooms.isNotEmpty)&&(cat.isEmpty||part.trim().isNotEmpty));
      final availableCategories=(available[selectedTrade]?.$2??const <String>[])
          .where(widget.vendorCategories.contains).toSet().toList()..sort();
      Widget optional(String key,String label,List<Widget> children,{String? summary}){
        return ExpansionTile(
          key:ValueKey(key),tilePadding:EdgeInsets.zero,childrenPadding:const EdgeInsets.only(bottom:8),
          visualDensity:VisualDensity.compact,shape:const Border(),collapsedShape:const Border(),
          maintainState:true,
          title:Text(label,style:const TextStyle(fontSize:13)),
          subtitle:summary==null?null:Text(summary,style:const TextStyle(fontSize:12,color:muted),maxLines:2,overflow:TextOverflow.ellipsis),
          expandedCrossAxisAlignment:CrossAxisAlignment.stretch,
          children:children,
        );
      }
      Widget vendorField(String label,String role,String category,String preferred,void Function(String,String) change){
        final choices=TradeCatalog.vendorCandidates(widget.approvedVendors,category);
        final possible=<String>{...availableCategories,if(category.isNotEmpty)category};
        final auto=TradeCatalog.automaticVendorId(choices,preferredId:preferred);
        final preferredName=preferred.isEmpty?null:choices.where((v)=>v['id']==preferred).firstOrNull?['name']?.toString()??'기존 업체 확인 필요';
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          DropdownButtonFormField<String>(
            key:ValueKey('$role-category:$selectedTrade'),value:category,isExpanded:true,
            decoration:InputDecoration(labelText:label,border:const OutlineInputBorder(),isDense:true),
            items:[
              const DropdownMenuItem(value:'',child:Text('연결 안 함')),
              for(final c in possible)DropdownMenuItem(value:c,child:Text(availableCategories.contains(c)?c:'$c (연결 확인)')),
            ],
            onChanged:selectedTrade.isEmpty?null:(v)=>update(()=>change(v??'','')),
          ),
          if(category.isNotEmpty)...[
            const SizedBox(height:4),
            if(widget.vendorLookupFailed)const Text('업체 조회 실패 · 기존 설정 유지',style:TextStyle(fontSize:12,color:muted))
            else...[
              Text(choices.isEmpty?'승인 업체 없음':auto!=null?'자동 선택: ${choices.firstWhere((v)=>v['id']==auto)['name']}':'협력업체 ${choices.length}곳 · 프로젝트에서 선택',style:const TextStyle(fontSize:12,color:muted)),
              optional('$role-preferred','기본 업체 지정',[
                DropdownButtonFormField<String>(
                  key:ValueKey('$role-vendor:$category'),value:preferred,isExpanded:true,
                  decoration:const InputDecoration(labelText:'기본 업체',border:OutlineInputBorder(),isDense:true),
                  items:[
                    const DropdownMenuItem(value:'',child:Text('프로젝트에서 선택')),
                    for(final v in choices)DropdownMenuItem(value:v['id'].toString(),child:Text(v['name'].toString(),overflow:TextOverflow.ellipsis)),
                    if(preferred.isNotEmpty&&!choices.any((v)=>v['id']==preferred))
                      DropdownMenuItem(value:preferred,child:const Text('기존 업체 · 확인 필요')),
                  ],
                  onChanged:(v)=>update(()=>change(category,v??'')),
                ),
              ],summary:preferredName),
            ],
          ],
        ]);
      }
      return AlertDialog(
        title:Text(name,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
        content:SizedBox(width:400,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Text('견적 분류: ${shortGroup(group)}',style:const TextStyle(fontSize:12,color:muted)),
          if(hasTrade)...[
            const SizedBox(height:10),
            DropdownButtonFormField<String>(
              key:const ValueKey('item-trade-code'),value:selectedTrade,isExpanded:true,
              decoration:const InputDecoration(labelText:'공종',border:OutlineInputBorder(),isDense:true),
              items:[
                const DropdownMenuItem(value:'',child:Text('미분류')),
                for(final row in widget.tradeRows)
                  if(row['active']==true||row['code']==selectedTrade)
                    DropdownMenuItem(value:row['code'].toString(),child:Text(row['name'].toString())),
              ],
              onChanged:(v)=>update((){if(selectedTrade!=(v??'')){selectedTrade=v??'';workCategory='';workId='';supplyCategory='';supplyId='';}}),
            ),
            if(owner==null&&suggestion!=null&&available.containsKey(suggestion)&&current?['tradeCode']==null)
              const Text('공종 추천값입니다. 적용 후 저장하면 연결됩니다.',style:TextStyle(fontSize:12,color:muted)),
            const SizedBox(height:12),
            vendorField('협력업체 분류','work',workCategory,workId,(c,id){workCategory=c;workId=id;}),
            const Divider(height:16),
            optional('supply-settings','자재 공급업체 별도 연결',[
              vendorField('자재업체 분류','supply',supplyCategory,supplyId,(c,id){supplyCategory=c;supplyId=id;}),
            ],summary:supplyCategory.isEmpty?null:supplyCategory),
          ],
          if(codes.length>1)Text('동일 설정의 규격·단가 옵션 ${codes.length}개에 적용합니다.',style:const TextStyle(fontSize:12,color:muted)),
          optional('space-settings','공간·마감재 설정',[
          if(base.length>1)const Text('공간별 부위가 다른 자동 설정은 직접 지정 시 동일 부위로 적용됩니다.',style:TextStyle(fontSize:12,color:muted)),
          Wrap(spacing:6,children:[
            for(final (value,label) in [('auto','기본 설정'),('fixed','공간 지정'),('choose','프로젝트에서 선택'),('none','해당 없음')])
              ChoiceChip(label:Text(label),selected:mode==value,onSelected:(_)=>update(()=>mode=value)),
          ]),
          if(mode=='fixed')...[
            const SizedBox(height:8),
            Wrap(spacing:5,runSpacing:3,children:[
              for(final room in options)FilterChip(label:Text(room),selected:rooms.contains(room),onSelected:(v)=>update((){if(v){rooms.add(room);}else{rooms.remove(room);}})),
            ]),
            TextButton(onPressed:() async{
              var value='';
              final added=await showDialog<String>(context:ctx,builder:(c)=>AlertDialog(title:const Text('공간명 추가'),
                content:TextField(maxLength:30,autofocus:true,onChanged:(v)=>value=v.trim()),
                actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('취소')),
                  FilledButton(onPressed:()=>Navigator.pop(c,value),child:const Text('추가'))]));
              if(ctx.mounted&&added!=null&&added.isNotEmpty&&added!='미지정')update((){options.add(added);rooms.add(added);});
            },child:const Text('+ 공간 추가')),
          ],
          if(mode=='fixed'||mode=='choose')...[
            const SizedBox(height:12),
            DropdownButtonFormField<String>(value:cat,isExpanded:true,decoration:const InputDecoration(labelText:'마감재 분류',border:OutlineInputBorder(),isDense:true),
              items:[for(final c in categories)DropdownMenuItem(value:c,child:Text(c.isEmpty?'해당 없음 (공간만 관리)':c))],
              onChanged:(v)=>update(()=>cat=v??'')),
            if(cat.isNotEmpty)...[
              const SizedBox(height:10),
              TextFormField(initialValue:part,maxLength:100,decoration:const InputDecoration(labelText:'시공 부위',hintText:'예: 신발장, 벽·천장',border:OutlineInputBorder(),isDense:true),
                onChanged:(v)=>update(()=>part=v)),
            ],
          ],
          if(mode=='auto')Padding(padding:const EdgeInsets.only(top:8),child:Text('${spaces(null,base)} · ${materials(null,base)}',style:const TextStyle(fontSize:12,color:muted))),
          ],summary:mode=='none'||(mode=='auto'&&base.every((s)=>s.status==MaterialScopeStatus.excluded))?null:
            mode=='fixed'?rooms.join(' · '):mode=='choose'?'프로젝트에서 선택':spaces(null,base)),
          ExpansionTile(
            tilePadding:EdgeInsets.zero,visualDensity:VisualDensity.compact,
            title:const Text('견적 규격 · 기본 단가',style:TextStyle(fontSize:12,color:muted)),
            children:[
              for(final (code,_,spec,price) in estimateCatalog[group]??const <(String,String,String,int)>[])
                if(codes.contains(code))Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
                  Expanded(child:Text('$code · ${spec.isEmpty?'규격 없음':spec}',style:const TextStyle(fontSize:12))),
                  Text(won(price),style:const TextStyle(fontSize:12)),
                ])),
            ],
          ),
        ]))),
        actions:[
          if(!hasTrade)TextButton(onPressed:()=>Navigator.pop(ctx,{'reset':true}),child:const Text('자동 기본값')),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,{
            'mode':mode,'rooms':mode=='fixed'?rooms.toList():<String>[],
            'category':mode=='none'||mode=='auto'?'':cat,'part':mode=='none'||mode=='auto'||cat.isEmpty?'':part.trim(),
            if(hasTrade)...{
              'tradeCode':selectedTrade,
              if(workCategory.isNotEmpty)'workVendorCategory':workCategory,
              if(workId.isNotEmpty)'workVendorId':workId,
              if(supplyCategory.isNotEmpty)'supplyVendorCategory':supplyCategory,
              if(supplyId.isNotEmpty)'supplyVendorId':supplyId,
            },
          }):null,child:const Text('적용')),
        ],
      );
    }));
    if(!mounted||result==null)return;
    widget.onChanged(codes,result['reset']==true?null:result);
  }
  Widget itemRow(({String group,String name,List<String> codes}) item,bool wide){
    final code=item.codes.first;
    final base=defaults(item.group,item.name,code);
    final rule=widget.rules[code] as Map?;
    final owner=tradeName(item.group,code);
    final room=spaces(rule,base);
    final material=materials(rule,base);
    final work=TradeCatalog.itemVendorRule(code,supply:false,rules:widget.rules);
    final supply=TradeCatalog.itemVendorRule(code,supply:true,rules:widget.rules);
    final vendors=[if(work.category.isNotEmpty)'시공 · ${work.category}',if(supply.category.isNotEmpty)'자재 · ${supply.category}'].join('\n');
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
            if(widget.tradeRows.isNotEmpty)Expanded(flex:4,child:Padding(padding:const EdgeInsets.only(right:8),child:Text(vendors.isEmpty?'미설정':vendors,style:const TextStyle(fontSize:12,color:muted)))),
            Expanded(flex:3,child:Padding(padding:const EdgeInsets.only(right:8),child:Text(room,style:const TextStyle(fontSize:13)))),
            Expanded(flex:5,child:Text(material,style:const TextStyle(fontSize:13,color:muted))),
          ]else Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            name,
            const SizedBox(height:3),
            Text([if(widget.tradeRows.isNotEmpty)owner,if(vendors.isNotEmpty)vendors.replaceAll('\n',' / '),room,material].join(' · '),style:const TextStyle(fontSize:12,color:muted)),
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
          if(widget.tradeRows.isNotEmpty)const Expanded(flex:4,child:Text('업체 분류',style:TextStyle(fontSize:12,color:muted))),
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
