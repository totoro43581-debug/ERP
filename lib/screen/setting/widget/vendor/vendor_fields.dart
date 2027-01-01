part of '../../vendor_register_screen_web.dart';

extension _VendorFields on _VendorRegisterScreenWebState {
  Widget _sectionRow(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

}


/// A vendor's capabilities are independent of actual project assignment.
/// Keep the primary legacy category for existing financial/list consumers.
class VendorScopeDraft {
  String primary='';
  Set<String> trades={},categories={},itemCodes={},materialCategories={},partKeys={};
  VendorScopeDraft();
  VendorScopeDraft.fromData(Map<String,dynamic> data){
    primary=(data['category']??'').toString();
    categories=TradeCatalog.registeredVendorCategories(data).toSet();
    itemCodes=TradeCatalog.stringValues(data['estimateItemCodes']).toSet();
    final raw=data['materialCapabilities'];
    if(raw is List){
      for(final entry in raw.whereType<Map>()){
        final cat=materialCategory((entry['category']??'').toString());
        final part=(entry['part']??'').toString();
        if(cat.isEmpty)continue;
        materialCategories.add(cat);
        if(part.isNotEmpty)partKeys.add(jsonEncode([cat,part]));
      }
    }
    syncTrades();
  }
  String owner(String category)=>TradeCatalog.codeFor(category)??'';
  void syncTrades(){trades=categories.map(owner).toSet();}
  Map<String,String> get tradeOptions=>{
    for(final e in TradeCatalog.groups.entries)
      if(!TradeCatalog.inactive.contains(e.key)||trades.contains(e.key))e.key:e.value.$1,
    if(trades.contains(''))'':'미분류 (기존)',
  };
  Map<String,String> get categoryOptions=>{
    for(final c in TradeCatalog.vendorCategories)if(trades.contains(owner(c)))c:c,
    for(final c in categories)if(trades.contains(owner(c)))c:c,
  };
  Map<String,String> get itemOptions=>{
    for(final g in estimateCatalog.entries)
      for(final item in g.value)
        if(trades.contains(TradeCatalog.estimateCodeFor(item.$1,g.key)))
          item.$1:'${item.$2} · ${g.key} · ${item.$1}',
    for(final code in itemCodes)if(!estimateCatalog.values.any((items)=>items.any((i)=>i.$1==code)))code:'기존 품목 $code',
  };
  List<MaterialScope> get scopes=>EstimateMaterialAnalyzer.analyze([
    for(final g in estimateCatalog.entries)
      for(final item in g.value)
        if(trades.contains(TradeCatalog.estimateCodeFor(item.$1,g.key)))
          {'group':g.key,'code':item.$1,'name':item.$2},
  ],rules:TradeCatalog.itemRules).where((s)=>s.status!=MaterialScopeStatus.excluded&&s.category.isNotEmpty).toList();
  Map<String,String> get materialOptions=>{
    for(final s in scopes)materialCategory(s.category):materialCategory(s.category),
    for(final c in materialCategories)c:c,
  };
  Map<String,String> get partOptions=>{
    for(final s in scopes)
      if(materialCategories.contains(materialCategory(s.category))&&s.part.isNotEmpty)
        jsonEncode([materialCategory(s.category),s.part]):'${materialCategory(s.category)} · ${s.part}',
    for(final key in partKeys)
      if(materialCategories.contains((jsonDecode(key) as List).first))
        key:(jsonDecode(key) as List).join(' · '),
  };
  void selectTrades(Set<String> picked){
    trades=picked;
    categories.removeWhere((c)=>!trades.contains(owner(c)));
    itemCodes.removeWhere((c)=>!itemOptions.containsKey(c));
    // Do not silently discard registered material/part capabilities.
  }
  void selectMaterials(Set<String> picked){
    materialCategories=picked;
    partKeys.removeWhere((p)=>!materialCategories.contains((jsonDecode(p) as List).first));
  }
  String? get validationError{
    if(trades.isEmpty||categories.isEmpty)return '공종과 세부 분류를 하나 이상 선택해 주세요.';
    if(trades.any((t)=>!categories.any((c)=>owner(c)==t)))return '선택한 공종마다 세부 분류를 하나 이상 선택해 주세요.';
    return null;
  }
  Map<String,dynamic> toData()=>{
    'category':categories.contains(primary)?primary:categories.first,
    'vendorCategories':categories.toList(),
    'tradeCodes':trades.where((t)=>t.isNotEmpty).toList(),
    'estimateItemCodes':itemCodes.toList(),
    'materialCapabilities':[
      for(final cat in materialCategories)
        if(partKeys.any((p)=>(jsonDecode(p) as List).first==cat))...[
          for(final key in partKeys)
            if((jsonDecode(key) as List).first==cat)
              {'category':cat,'part':(jsonDecode(key) as List).last.toString()},
        ]else {'category':cat,'part':''},
    ],
  };
}

class VendorScopeFields extends StatelessWidget{
  final VendorScopeDraft draft;
  final bool enabled;
  final VoidCallback onChanged;
  const VendorScopeFields({super.key,required this.draft,required this.onChanged,this.enabled=true});
  static const teal=Color(0xff285B51),muted=Color(0xff66736F);
  Future<Set<String>?> _choose(BuildContext context,String title,Map<String,String> options,Set<String> selected) {
    final values=<String>{...selected};
    final entries={...options,for(final key in selected)if(!options.containsKey(key))key:'기존 항목 · $key'};
    var query='';
    return showDialog<Set<String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:Text('$title 선택',style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      content:SizedBox(width:420,height:380,child:Column(children:[
        TextField(key:ValueKey('vendor-search:$title'),autofocus:true,onChanged:(v)=>refresh(()=>query=v.trim().toLowerCase()),
          decoration:InputDecoration(hintText:'$title 검색',prefixIcon:const Icon(Icons.search,size:18),border:const OutlineInputBorder(),isDense:true)),
        const SizedBox(height:8),
        Expanded(child:ListView(children:[
          for(final e in entries.entries)
            if(e.value.toLowerCase().contains(query)||e.key.toLowerCase().contains(query))
              CheckboxListTile(key:ValueKey('vendor-option:$title:${e.key}'),dense:true,
                title:Text(e.value,style:const TextStyle(fontSize:13)),value:values.contains(e.key),
                onChanged:(v)=>refresh((){if(v==true){values.add(e.key);}else{values.remove(e.key);}})),
          if(!entries.entries.any((e)=>e.value.toLowerCase().contains(query)||e.key.toLowerCase().contains(query)))
            const Padding(padding:EdgeInsets.all(12),child:Text('검색 결과가 없습니다.',style:TextStyle(fontSize:13,color:muted))),
        ])),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,values),child:const Text('선택 완료')),
      ],
    )));
  }
  Widget _field(BuildContext context,String title,Map<String,String> options,Set<String> values,void Function(Set<String>) set,{
    String empty='선택',bool canChoose=true,
  })=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
    SizedBox(width:130,child:Text(title,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600))),
    Expanded(child:InkWell(key:ValueKey('vendor-field:$title'),onTap:!enabled||!canChoose?null:()async{
      final picked=await _choose(context,title,options,values);
      if(!context.mounted||picked==null)return;
      set(picked);onChanged();
    },child:InputDecorator(decoration:const InputDecoration(border:OutlineInputBorder(),isDense:true),
      child:Row(children:[
        Expanded(child:Text(values.isEmpty?empty:values.map((v)=>options[v]??v).join(' · '),
          maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:13,color:values.isEmpty?muted:teal))),
        const Icon(Icons.arrow_drop_down,size:20),
      ])))),
  ]));
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _field(context,'공종',draft.tradeOptions,draft.trades,draft.selectTrades),
    _field(context,'세부 분류',draft.categoryOptions,draft.categories,(v)=>draft.categories=v,canChoose:draft.trades.isNotEmpty),
    _field(context,'시공 품목',draft.itemOptions,draft.itemCodes,(v)=>draft.itemCodes=v,empty:'제한 없음',canChoose:draft.trades.isNotEmpty),
    _field(context,'마감재',draft.materialOptions,draft.materialCategories,draft.selectMaterials,empty:'제한 없음',canChoose:draft.trades.isNotEmpty),
    _field(context,'부위',draft.partOptions,draft.partKeys,(v)=>draft.partKeys=v,empty:'제한 없음',canChoose:draft.materialCategories.isNotEmpty),
    const Padding(padding:EdgeInsets.only(left:130,top:4,bottom:8),child:Text(
      '공종·세부 분류는 필수입니다. 품목·마감재·부위는 선택한 경우에만 업체 후보를 제한합니다.',
      style:TextStyle(fontSize:12,color:muted))),
  ]);
}
