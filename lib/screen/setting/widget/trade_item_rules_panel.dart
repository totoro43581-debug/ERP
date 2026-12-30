import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../service/estimate_material_analyzer.dart';
import '../../estimate/estimate_catalog.dart';
import '../../estimate/estimate_amount.dart' show won;

/// One editable row per named estimate item. Equivalent model/price options
/// share a single action, but saved overrides are keyed by stable item codes.
class TradeItemRulesPanel extends StatefulWidget {
  final List<String> groups,materialCategories;
  final Map<String,dynamic> rules;
  final bool enabled;
  final void Function(List<String>,Map<String,dynamic>?) onChanged;
  const TradeItemRulesPanel({super.key,required this.groups,required this.rules,
    required this.materialCategories,required this.enabled,required this.onChanged});
  @override State<TradeItemRulesPanel> createState()=>_TradeItemRulesPanelState();
}
class _TradeItemRulesPanelState extends State<TradeItemRulesPanel>{
  static const teal=Color(0xff285B51),line=Color(0xffDDE5E3),muted=Color(0xff66736F);
  static const roomOptions=['현관','거실','주방','안방','방1','방2','방3','복도','거실 욕실','안방 욕실','베란다','다용도실','드레스룸','팬트리','발코니'];
  String search='';
  bool changedOnly=false;
  Map<String,List<String>> items(String group){
    final result=<String,List<String>>{};
    for(final (code,name,_,_) in estimateCatalog[group]??const <(String,String,String,int)>[]){
      (result[name]??=[]).add(code);
    }
    return result;
  }
  List<MaterialScope> defaults(String group,String name,String code)=>
    EstimateMaterialAnalyzer.analyze([{'group':group,'name':name,'code':code}]);
  String shortGroup(String group)=>group.startsWith('주방가구(')?'주방가구':group;
  String spaces(Map? rule,List<MaterialScope> base){
    if(rule!=null){
      if(rule['mode']=='none')return '공간 무관';
      if(rule['mode']=='choose')return '현장 선택';
      return (rule['rooms'] as List).join(' · ');
    }
    if(base.every((s)=>s.status==MaterialScopeStatus.excluded))return '공간 무관';
    final rooms=EstimateMaterialAnalyzer.suggestedRooms(base);
    return rooms.isEmpty?'현장 선택':rooms.join(' · ');
  }
  String materials(Map? rule,List<MaterialScope> base){
    if(rule!=null)return (rule['category']??'')==''?'해당 없음':'${rule['category']} · ${rule['part']}';
    final names={for(final s in base)if(s.status!=MaterialScopeStatus.excluded&&s.category.isNotEmpty)'${s.category} · ${s.part}'};
    return names.isEmpty?'해당 없음':names.join(' / ');
  }
  Future<void> edit(String group,String name,List<String> codes) async{
    final base=defaults(group,name,codes.first);
    final current=widget.rules[codes.first] as Map?;
    final inferred=EstimateMaterialAnalyzer.suggestedRooms(base);
    final first=base.first;
    var mode=current?['mode']?.toString()??(first.status==MaterialScopeStatus.excluded?'none':inferred.isEmpty?'choose':'fixed');
    final rooms=<String>{...List<String>.from(current?['rooms'] as List? ?? inferred)};
    final options=<String>{...roomOptions,...rooms};
    var cat=materialCategory(current?['category']?.toString()??first.category);
    var part=current?['part']?.toString()??first.part;
    final categories=<String>{'',...widget.materialCategories.map(materialCategory),'가구','중문','도배지','바닥재','필름','타일','조명','거실 욕실','안방 욕실','기타',cat};
    final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final valid=mode=='none'||((mode!='fixed'||rooms.isNotEmpty)&&(cat.isEmpty||part.trim().isNotEmpty));
      return AlertDialog(
        title:Text('${shortGroup(group)} · $name',style:const TextStyle(fontSize:16)),
        content:SizedBox(width:480,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          if(codes.length>1)Text('같은 품목명의 규격·단가 옵션 ${codes.length}개에 함께 적용합니다.',style:const TextStyle(fontSize:12,color:muted)),
          if(base.length>1)const Text('자동 기본값은 공간별 부위가 다를 수 있습니다. 직접 설정은 모든 선택 공간에 동일 부위를 적용합니다.',style:TextStyle(fontSize:12,color:muted)),
          const SizedBox(height:10),
          const Text('적용 공간',style:TextStyle(fontWeight:FontWeight.w600)),
          Wrap(spacing:6,children:[
            for(final (value,label) in [('fixed','고정 공간'),('choose','현장 선택'),('none','공간 무관')])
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
          if(mode!='none')...[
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
          const SizedBox(height:8),
          const Text('설정은 상단 저장 후 견적 공간 분석에 반영됩니다.',style:TextStyle(fontSize:12,color:muted)),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,{'reset':true}),child:const Text('자동 기본값')),
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,{
            'mode':mode,'rooms':mode=='fixed'?rooms.toList():<String>[],
            'category':mode=='none'?'':cat,'part':mode=='none'||cat.isEmpty?'':part.trim(),
          }):null,child:const Text('적용')),
        ],
      );
    }));
    if(!mounted||result==null)return;
    widget.onChanged(codes,result['reset']==true?null:result);
  }
  Widget itemRow(String group,String name,List<String> codes){
    final base=defaults(group,name,codes.first);
    final rule=widget.rules[codes.first] as Map?;
    final mixed=codes.any((code)=>jsonEncode(widget.rules[code])!=jsonEncode(rule));
    final custom=codes.any(widget.rules.containsKey);
    return InkWell(key:ValueKey('trade-item:${codes.first}'),onTap:widget.enabled?()=>edit(group,name,codes):null,
      child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),
        decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:line))),
        child:Row(children:[
          Expanded(flex:4,child:Text(name,style:const TextStyle(fontSize:13))),
          const SizedBox(width:8),
          Expanded(flex:3,child:Text(mixed?'설정 혼합':spaces(rule,base),style:const TextStyle(fontSize:13))),
          const SizedBox(width:8),
          Expanded(flex:4,child:Text(mixed?'개별 설정 확인':materials(rule,base),style:const TextStyle(fontSize:13))),
          const SizedBox(width:6),
          SizedBox(width:66,child:Text(custom?'직접 설정':'자동',style:TextStyle(fontSize:12,color:custom?teal:muted))),
          const Icon(Icons.edit_outlined,size:16,color:teal),
        ])));
  }
  @override Widget build(BuildContext context){
    final query=search.trim().toLowerCase();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('공간 · 마감재 설정',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      const SizedBox(height:4),
      const Text('기존 견적 품목을 자동 분류했습니다. 변경할 항목만 클릭하세요.',style:TextStyle(fontSize:13,color:muted)),
      const SizedBox(height:8),
      Row(children:[
        Expanded(child:TextField(onChanged:(v)=>setState(()=>search=v),decoration:const InputDecoration(hintText:'품목 검색',prefixIcon:Icon(Icons.search,size:18),isDense:true,border:OutlineInputBorder()))),
        const SizedBox(width:8),
        FilterChip(label:const Text('직접 설정만'),selected:changedOnly,onSelected:(v)=>setState(()=>changedOnly=v)),
      ]),
      const SizedBox(height:8),
      if(widget.groups.isEmpty)const Padding(padding:EdgeInsets.all(12),child:Text('먼저 견적 분류를 연결하세요.',style:TextStyle(color:muted))),
      for(final group in widget.groups)Builder(builder:(context){
        final rows=items(group).entries.where((e)=>(query.isEmpty||e.key.toLowerCase().contains(query)||group.toLowerCase().contains(query))&&(!changedOnly||e.value.any(widget.rules.containsKey))).toList();
        if(rows.isEmpty)return const SizedBox.shrink();
        return Padding(padding:const EdgeInsets.only(bottom:10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Container(padding:const EdgeInsets.all(8),color:const Color(0xffEAF0EE),child:Text(shortGroup(group),style:const TextStyle(fontWeight:FontWeight.w600,color:teal))),
          const Padding(padding:EdgeInsets.symmetric(horizontal:10,vertical:6),child:Row(children:[
            Expanded(flex:4,child:Text('견적 품목',style:TextStyle(fontSize:12,color:muted))),
            SizedBox(width:8),Expanded(flex:3,child:Text('적용 공간',style:TextStyle(fontSize:12,color:muted))),
            SizedBox(width:8),Expanded(flex:4,child:Text('마감재 · 부위',style:TextStyle(fontSize:12,color:muted))),
            SizedBox(width:88,child:Text('설정',style:TextStyle(fontSize:12,color:muted))),
          ])),
          for(final row in rows)itemRow(group,row.key,row.value),
        ]));
      }),
    ]);
  }
}


/// Read-only reference to the existing estimate catalogue. Links are managed
/// by the parent screen; prices are not changed by classification edits.
class TradeEstimateItemsPanel extends StatefulWidget {
  final List<String> groups;
  const TradeEstimateItemsPanel({super.key,required this.groups});
  @override State<TradeEstimateItemsPanel> createState()=>_TradeEstimateItemsPanelState();
}
class _TradeEstimateItemsPanelState extends State<TradeEstimateItemsPanel>{
  static const teal=Color(0xff285B51),line=Color(0xffDDE5E3),muted=Color(0xff66736F);
  String search='';
  @override Widget build(BuildContext context){
    final query=search.trim().toLowerCase();
    final matched={
      for(final group in widget.groups)
        group:(estimateCatalog[group]??const <(String,String,String,int)>[])
          .where((item)=>query.isEmpty||[group,item.$1,item.$2,item.$3].any((v)=>v.toLowerCase().contains(query))).toList(),
    };
    final count=matched.values.fold<int>(0,(sum,items)=>sum+items.length);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[
        const Expanded(child:Text('연결된 견적 품목',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
        Text('$count개',style:const TextStyle(fontSize:13,color:muted)),
      ]),
      const SizedBox(height:4),
      const Text('현재 견적서 기본 품목과 단가를 확인합니다. 품목·단가 자체는 이 화면에서 변경하지 않습니다.',style:TextStyle(fontSize:12,color:muted)),
      const SizedBox(height:8),
      TextField(onChanged:(v)=>setState(()=>search=v),decoration:const InputDecoration(
        hintText:'품목명 · 규격 · 코드 검색',prefixIcon:Icon(Icons.search,size:18),isDense:true,border:OutlineInputBorder())),
      const SizedBox(height:8),
      if(count==0)Padding(padding:const EdgeInsets.all(12),child:Text(widget.groups.isEmpty?'연결된 견적 분류가 없습니다.':'검색 결과가 없습니다.',style:const TextStyle(color:muted))),
      for(final group in matched.entries.where((e)=>e.value.isNotEmpty))...[
        Container(padding:const EdgeInsets.all(8),color:const Color(0xffEAF0EE),child:Text(group.key,style:const TextStyle(fontWeight:FontWeight.w600,color:teal))),
        const Padding(padding:EdgeInsets.symmetric(horizontal:10,vertical:8),child:Row(children:[
          Expanded(flex:2,child:Text('코드',style:TextStyle(fontSize:12,color:muted))),
          Expanded(flex:5,child:Text('품목명',style:TextStyle(fontSize:12,color:muted))),
          Expanded(flex:4,child:Text('단위 / 규격',style:TextStyle(fontSize:12,color:muted))),
          Expanded(flex:3,child:Text('기본 단가',textAlign:TextAlign.right,style:TextStyle(fontSize:12,color:muted))),
        ])),
        for(final (code,name,spec,price) in group.value)
          Container(
            key:ValueKey('estimate-reference:$code'),
            padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),
            decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:line))),
            child:Row(children:[
              Expanded(flex:2,child:Text(code,style:const TextStyle(fontSize:12,color:muted))),
              Expanded(flex:5,child:Padding(padding:const EdgeInsets.only(right:8),child:Text(name,style:const TextStyle(fontSize:13)))),
              Expanded(flex:4,child:Text(spec.isEmpty?'—':spec,style:const TextStyle(fontSize:13))),
              Expanded(flex:3,child:Text(won(price),textAlign:TextAlign.right,style:const TextStyle(fontSize:13))),
            ]),
          ),
        const SizedBox(height:12),
      ],
    ]);
  }
}
