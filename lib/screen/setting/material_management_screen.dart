import 'package:flutter/material.dart';
import '../project/widget/material_product_picker.dart';

class MaterialManagementScreen extends StatefulWidget {
  const MaterialManagementScreen({super.key});
  @override
  State<MaterialManagementScreen> createState() => _MaterialManagementScreenState();
}

class _MaterialManagementScreenState extends State<MaterialManagementScreen> {
  String category = '전체';
  String query = '';
  @override
  Widget build(BuildContext context) {
    final rows = <Map<String,String>>[
      for (final group in sampleMaterials.entries)
        for (final item in group.value.asMap().entries)
          {'category':group.key,'제조사':item.value.split('|').first,
           '품목':item.value.split('|').last,'제품명 / 모델번호':'TEST-${item.key+1}',
           'sampleIndex':'${item.key}'},
    ].where((p)=>(category=='전체'||p['category']==category) &&
      (p.values.join(' ').toLowerCase().contains(query.toLowerCase()) ||
       (query.toLowerCase()=='lg' && p['제조사']=='LX Z:IN'))).toList();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('자재관리',style:TextStyle(fontSize:20,fontWeight:FontWeight.w600)),
        const SizedBox(height:8),
        const Text('테스트 제품 목록 · 실제 제품 등록 및 서버 저장은 아직 연결되지 않았습니다.',style:TextStyle(fontSize:13)),
        const SizedBox(height:12),
        Row(children:[
          DropdownButton<String>(value:category,items:[
            for(final c in ['전체',...sampleMaterials.keys]) DropdownMenuItem(value:c,child:Text(c)),
          ],onChanged:(v){if(v!=null)setState(()=>category=v);}),
          const SizedBox(width:12),
          Text('${rows.length}개'),
          const Spacer(),
          Flexible(child:TextField(onChanged:(v)=>setState(()=>query=v.trim()),
            decoration:const InputDecoration(prefixIcon:Icon(Icons.search,size:18),hintText:'제품명 / 제조사 검색',isDense:true,border:OutlineInputBorder()))),
        ]),
        const SizedBox(height:12),
        Expanded(child:rows.isEmpty?const Center(child:Text('검색 결과가 없습니다.')):GridView.builder(
          gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:240,mainAxisExtent:190,crossAxisSpacing:10,mainAxisSpacing:10),
          itemCount:rows.length,itemBuilder:(context,i){
            final p=rows[i];
            return Card(clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6),side:const BorderSide(color:Color(0xffDDE5E3))),
              child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                MaterialSamplePreview(product:p),
                Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('${p['category']} · ${p['제조사']}',style:const TextStyle(fontSize:12)),
                  Text(p['품목']!,style:const TextStyle(fontWeight:FontWeight.w600)),
                  Text(p['제품명 / 모델번호']!,style:const TextStyle(fontSize:12)),
                ])),
              ]));
          })),
      ]),
    );
  }
}
