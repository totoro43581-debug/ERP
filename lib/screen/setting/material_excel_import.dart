import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../service/material_excel.dart';
import '../../service/material_repository.dart';

Future<void> downloadMaterialTemplate(BuildContext context) async {
  try {
  final repo=MaterialRepository();
  final headers=await repo.templateHeaders();
  final categories=await repo.categories();
  if(!context.mounted)return;
  final url=html.Url.createObjectUrlFromBlob(html.Blob([MaterialExcel.template(headers:headers,categories:categories)],'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'));
  html.AnchorElement(href:url)..download='HOHO_자재등록.xlsx'..click();
  Future<void>.delayed(const Duration(seconds:10),()=>html.Url.revokeObjectUrl(url));
  } catch(e){if(context.mounted)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('양식 다운로드 실패'),content:Text('$e'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));}
}

Future<void> importMaterials(BuildContext context) async {
  final input=html.FileUploadInputElement()..accept='.xlsx';
  input.click();
  await input.onChange.first;
  if(!context.mounted||input.files==null||input.files!.isEmpty)return;
  final file=input.files!.first;
  final repo=MaterialRepository();
  try{
    if(file.size>30*1024*1024)throw FormatException('최대 30MB');
    final reader=html.FileReader();
    final loaded=reader.onLoadEnd.first;
    reader.readAsArrayBuffer(file);
    await loaded;
    if(reader.error!=null)throw FormatException('엑셀 파일 읽기 실패');
    final raw=reader.result;
    final bytes=raw is ByteBuffer?raw.asUint8List():raw as Uint8List;
    final rows=MaterialExcel.parse(bytes);
    if(!await repo.canAddCategory())throw StateError('등록 권한 없음');
    final categories=await repo.categories();
    final keys=<String>{};
    final existing=<Map<String,String>?>[];
    for(final row in rows){
      final p=row.values;
      if(!categories.contains(p['category']))throw FormatException('${row.number}행: 등록되지 않은 카테고리: ${p['category']}\n허용 목록: ${categories.join(', ')}');
      final key=[p['category'],p['제조사'],p['제품명 / 모델번호']].map((v)=>v!.toLowerCase()).join('\u0000');
      if(!keys.add(key))throw FormatException('${row.number}행: 엑셀 내 중복 모델');
      existing.add(await repo.findImportProduct(p));
    }
    if(!context.mounted)return;
    var busy=false,done=0;
    final failures=<String>[];
    await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>PopScope(canPop:!busy,child:AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:const Text('엑셀 일괄 등록',style:TextStyle(fontSize:16)),
      content:SizedBox(width:600,height:360,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('신규 ${existing.where((e)=>e==null).length}건 / 수정 ${existing.where((e)=>e!=null).length}건 / 이미지 ${rows.where((r)=>r.image!=null).length}건'),
        if(busy||done>0)...[LinearProgressIndicator(value:done/rows.length),Text('$done / ${rows.length} 처리 · 성공 ${done-failures.length}건 · 실패 ${failures.length}건')],
        Expanded(child:ListView.builder(itemCount:rows.length,itemBuilder:(context,i)=>ListTile(dense:true,
          leading:rows[i].image==null?const Icon(Icons.image_not_supported_outlined):Image.memory(rows[i].image!,width:40,height:40,cacheWidth:120,fit:BoxFit.contain,errorBuilder:(context,error,stack)=>const Icon(Icons.broken_image_outlined)),
          title:Text('${rows[i].number}행 · ${rows[i].values['품목']}'),
          subtitle:Text('${rows[i].values['제조사']} · ${rows[i].values['제품명 / 모델번호']}'),
          trailing:Text(existing[i]==null?'신규':'수정')))),
        if(failures.isNotEmpty)SizedBox(height:90,child:ListView(children:failures.map((e)=>Text(e,style:const TextStyle(color:Colors.red,fontSize:12))).toList())),
      ])),
      actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(ctx),child:Text(done==0?'취소':'닫기')),
        FilledButton(onPressed:busy||done>0?null:()async{
          refresh(()=>busy=true);
          for(var i=0;i<rows.length;i++){
            final row=rows[i];
            try{
              final current=await repo.findImportProduct(row.values);
              if(!mapEquals(current,existing[i]))throw StateError('제품 변경됨: 다시 조회하세요.');
              final p=<String,String>{...?current,...row.values};
              if(row.image!=null)p['imagePath']=await repo.uploadImage(row.image!,row.mime!);
              await repo.save(p,expected:current);
            }catch(e){failures.add('${row.number}행: $e');}
            if(ctx.mounted)refresh(()=>done++);
          }
          if(ctx.mounted)refresh(()=>busy=false);
        },child:const Text('등록 실행'))],
    ))));
  }catch(e){
    if(context.mounted)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),title:const Text('엑셀 확인',style:TextStyle(fontSize:16)),content:SizedBox(width:420,child:SingleChildScrollView(child:Text(e is FormatException?e.message:'$e'))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
  }
}
