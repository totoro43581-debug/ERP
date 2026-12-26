import 'package:flutter/material.dart';
import 'material_product_picker.dart';

class ProjectMaterialTab extends StatefulWidget {
  const ProjectMaterialTab({super.key});
  @override
  State<ProjectMaterialTab> createState() => _ProjectMaterialTabState();
}

class _ProjectMaterialTabState extends State<ProjectMaterialTab> {
  static const categories = ['중문','바닥재','도배지','필름','가구','주방','타일','거실 욕실','안방 욕실','기타','조명'];
  static const teal = Color(0xff285B51);
  String category = categories.first;
  final rows = <Map<String,String>>[];

  Future<void> edit([Map<String,String>? old]) async {
    if (old == null) {
      final product = await pickMaterial(context, category);
      if (!mounted || product == null) return;
      setState(() => rows.add(product));
      return;
    }
    final fields = ['적용 위치','시공 특이사항'];
    final values = {...old};
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String,String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text('$category 자재 ${old == null ? '추가' : '수정'}', style: const TextStyle(fontSize:16)),
        content: SizedBox(width:420, child: SingleChildScrollView(child: Form(key:form, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [for(final f in fields) Padding(
            padding: const EdgeInsets.only(bottom:8),
            child: TextFormField(initialValue:values[f], maxLength:f=='시공 특이사항'?500:120,
              decoration: InputDecoration(labelText:f, counterText:'', border:const OutlineInputBorder(), isDense:true),
              onChanged:(v)=>values[f]=v,
              validator:(v)=>f=='품목' && (v??'').trim().isEmpty?'품목을 입력하세요.':null),
          )],
        )))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
          FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(ctx, {...values,'category':category});},child:const Text('적용')),
        ],
      ),
    );
    if (!mounted || result == null) return;
    setState(() { if(old == null) {rows.add(result);} else {rows[rows.indexOf(old)]=result;} });
  }

  @override
  Widget build(BuildContext context) {
    final visible = rows.where((r)=>r['category']==category).toList();
    return Container(
      padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(6),border:Border.all(color:const Color(0xffDDE5E3))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          const Expanded(child:Text('마감재 관리',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
          FilledButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add,size:16),label:const Text('제품 검색 / 추가'),style:FilledButton.styleFrom(backgroundColor:teal)),
        ]),
        const SizedBox(height:8),
        const Text('임시 작성 화면 · 서버 저장 전 단계입니다. 탭 이동 시 입력 내용이 사라질 수 있습니다.',style:TextStyle(fontSize:13,color:Colors.brown)),
        const SizedBox(height:12),
        Wrap(spacing:6,runSpacing:6,children:[for(final c in categories) OutlinedButton(
          style:OutlinedButton.styleFrom(backgroundColor:c==category?const Color(0xffEAF0EE):Colors.white,foregroundColor:teal,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6))),
          onPressed:()=>setState(()=>category=c),child:Text(c))]),
        const Divider(height:24),
        Text('$category · ${visible.length}개',style:const TextStyle(fontWeight:FontWeight.bold)),
        if(visible.isEmpty) const Padding(padding:EdgeInsets.all(32),child:Center(child:Text('등록된 자재가 없습니다. 자재 추가를 눌러 작성하세요.'))),
        LayoutBuilder(builder:(context,box)=>Wrap(spacing:12,runSpacing:12,children:[
          for(final r in visible) SizedBox(width:box.maxWidth<600?box.maxWidth:(box.maxWidth-24)/3,child:Container(
            padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(border:Border.all(color:const Color(0xffDDE5E3)),borderRadius:BorderRadius.circular(6)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              MaterialSamplePreview(product:r),
              const SizedBox(height:8),
              Text(r['품목']??'',style:const TextStyle(fontWeight:FontWeight.bold)),
              for(final f in ['제조사','제품명 / 모델번호','규격','적용 위치','시공 특이사항']) if((r[f]??'').isNotEmpty) Text('$f: ${r[f]}',style:const TextStyle(fontSize:13)),
              Row(mainAxisAlignment:MainAxisAlignment.end,children:[
                TextButton(onPressed:()=>edit(r),child:const Text('수정')),
                TextButton(onPressed:()=>setState(()=>rows.remove(r)),child:const Text('제외')),
              ]),
            ]),
          )),
        ])),
      ]),
    );
  }
}
