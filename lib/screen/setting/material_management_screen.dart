import 'package:flutter/material.dart';
import '../../service/material_repository.dart';
import 'material_editor.dart';
import '../project/widget/material_product_picker.dart';

class MaterialManagementScreen extends StatefulWidget {
  const MaterialManagementScreen({super.key});
  @override
  State<MaterialManagementScreen> createState() => _MaterialManagementScreenState();
}

class _MaterialManagementScreenState extends State<MaterialManagementScreen> {
  String category = '도배지';
  String manufacturer = '전체';
  String sort = '제조사순';
  final categories = ['전체','도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타'];
  bool canAdd=false;
  Future<void> addCategory() async {
    String name='',error='';
    bool busy=false;
    final result=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>PopScope(canPop:!busy,child:AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:const Text('카테고리 추가',style:TextStyle(fontSize:16)),
      content:SizedBox(width:300,child:TextField(autofocus:true,enabled:!busy,maxLength:40,onChanged:(v)=>name=v.trim(),decoration:InputDecoration(labelText:'카테고리명',errorText:error.isEmpty?null:error,border:const OutlineInputBorder()))),
      actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(ctx),child:const Text('취소')),FilledButton(onPressed:busy?null:()async{
        if(name.isEmpty||categories.any((c)=>c.toLowerCase()==name.toLowerCase())){refresh(()=>error='이름을 입력하거나 중복을 확인하세요.');return;}
        refresh(()=>busy=true);
        try{await MaterialRepository().addCategory(name);if(ctx.mounted){refresh(()=>busy=false);Navigator.pop(ctx,true);}}
        catch(e){if(ctx.mounted)refresh((){busy=false;error='저장 실패: 중복 또는 권한을 확인하세요.';});}
      },child:const Text('추가'))],
    ))));
    if(mounted&&result==true){await reload();if(mounted&&categories.contains(name))setState(()=>category=name);}
  }
  bool matchesCategory(String? value) => category=='전체' || value==category || (category=='욕실' && (value=='거실 욕실'||value=='안방 욕실'));
  String query = '';
  bool showInactive=false;
  List<Map<String,String>> saved = [];
  String loadError = '';
  @override
  void initState(){super.initState();reload();}
  Future<void> reload() async {
    try{final repo=MaterialRepository();final data=await repo.load(includeInactive:true);final names=await repo.categories();final allowed=await repo.canAddCategory();if(mounted)setState((){saved=data;canAdd=allowed;for(final n in names){if(!categories.contains(n)&&n!='거실 욕실'&&n!='안방 욕실')categories.add(n);}loadError='';manufacturer='전체';});}
    catch(e){if(mounted)setState(()=>loadError='조회 실패: $e');}
  }
  Future<void> edit([Map<String,String>? old]) async {
    final ok=await editMaterial(context,category=='전체'?'도배지':category,old,categories.where((c)=>c!='전체').toList());
    if(mounted&&ok==true)await reload();
  }
  @override
  Widget build(BuildContext context) {
    final catalog = <Map<String,String>>[
      ...saved.where((p)=>showInactive || p['active']!='false'),
      for (final group in sampleMaterials.entries)
        for (final item in group.value.asMap().entries)
          {'category':group.key,'제조사':item.value.split('|').first,
           '품목':item.value.split('|').last,'제품명 / 모델번호':'TEST-${item.key+1}',
           'sampleIndex':'${item.key}'},
    ];
    final brands = catalog.where((p)=>matchesCategory(p['category'])).map((p)=>p['제조사']!).toSet().toList()..sort();
    final rows = catalog.where((p)=>matchesCategory(p['category']) && (manufacturer=='전체'||p['제조사']==manufacturer) &&
      (p.values.join(' ').toLowerCase().contains(query.toLowerCase()) ||
       (query.toLowerCase()=='lg' && p['제조사']=='LX Z:IN'))).toList();
    rows.sort((a,b){
      final c = categories.indexOf(a['category']!.endsWith('욕실')?'욕실':a['category']!).compareTo(categories.indexOf(b['category']!.endsWith('욕실')?'욕실':b['category']!));
      if(c!=0)return c;
      final field=sort=='제품명순'?'품목':'제조사';
      final order=a[field]!.compareTo(b[field]!);
      return order!=0?order:a['품목']!.compareTo(b['품목']!);
    });
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('자재관리',style:TextStyle(fontSize:20,fontWeight:FontWeight.w600)),
        const SizedBox(height:8),
        const Text('등록 제품 및 테스트용 샘플',style:TextStyle(fontSize:13)),
        if(loadError.isNotEmpty) Text(loadError,style:const TextStyle(color:Colors.red)),
        Row(children:[Checkbox(value:showInactive,onChanged:(v)=>setState((){showInactive=v??false;manufacturer='전체';})),const Text('사용 중지 포함')]),
        const SizedBox(height:12),
        Row(children:[
          DropdownButton<String>(value:manufacturer,items:[
            for(final c in ['전체',...brands]) DropdownMenuItem(value:c,child:Text(c=='전체'?'전체 제조사':c)),
          ],onChanged:(v){if(v!=null && v!=manufacturer)setState(()=>manufacturer=v);}),
          const SizedBox(width:12),
          DropdownButton<String>(value:sort,items:[for(final c in ['제조사순','제품명순']) DropdownMenuItem(value:c,child:Text(c))],onChanged:(v){if(v!=null&&v!=sort)setState(()=>sort=v);}),
          const SizedBox(width:12),
          Text('${rows.length}개'),
          const Spacer(),
          Flexible(child:TextField(onChanged:(v)=>setState(()=>query=v.trim()),
            decoration:const InputDecoration(prefixIcon:Icon(Icons.search,size:18),hintText:'제품명 / 제조사 검색',isDense:true,border:OutlineInputBorder()))),
          const SizedBox(width:8),
          FilledButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add,size:16),label:const Text('자재 등록')),
        ]),
        const SizedBox(height:12),
        Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SizedBox(width:144,child:ListView(children:[
            for(final c in categories) Padding(padding:const EdgeInsets.only(bottom:2),child:ListTile(dense:true,visualDensity:VisualDensity.compact,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),selected:c==category,selectedTileColor:const Color(0xffEAF0EE),title:Text(c,style:const TextStyle(fontSize:14)),onTap:(){if(c!=category)setState((){category=c;manufacturer='전체';});})),
            if(canAdd) TextButton.icon(onPressed:addCategory,icon:const Icon(Icons.add,size:16),label:const Text('카테고리 추가',style:TextStyle(fontSize:13))),
          ])),
          const VerticalDivider(width:20,color:Color(0xffDDE5E3)),
          Expanded(child:rows.isEmpty?const Center(child:Text('검색 결과가 없습니다.')):GridView.builder(
          gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:240,mainAxisExtent:190,crossAxisSpacing:10,mainAxisSpacing:10),
          itemCount:rows.length,itemBuilder:(context,i){
            final p=rows[i];
            return Card(elevation:0,margin:EdgeInsets.zero,clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6),side:const BorderSide(color:Color(0xffDDE5E3))),
              child:InkWell(onTap:p['id']==null?null:()=>edit(p),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                RepaintBoundary(child:MaterialSamplePreview(product:p)),
                Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('${p['category']} · ${p['제조사']}',style:const TextStyle(fontSize:12)),
                  Text(p['active']=='false'?'[사용 중지] ${p['품목']}':p['품목']!,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w600)),
                  Text(p['제품명 / 모델번호']!,style:const TextStyle(fontSize:12)),
                ])),
              ])));
          })),
        ])),
      ]),
    );
  }
}
