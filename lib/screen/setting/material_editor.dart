import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../service/material_repository.dart';

Future<bool?> editMaterial(BuildContext context,String category,[Map<String,String>? old,List<String> categories=const ['도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타']]) {
  final values=<String,String>{'active':'true','category':category,'제조사':'','품목':'','제품명 / 모델번호':'','규격':'','비고':'',...?old};
  final form=GlobalKey<FormState>();
  bool busy=false;
  Uint8List? image;
  String mime='';
  String error='';
  return showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>PopScope(
    canPop:!busy,
    child:AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:Text(old==null?'자재 등록':'자재 수정',style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,
      content:SizedBox(width:420,child:SingleChildScrollView(child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(image!=null) Image.memory(image!,height:120,fit:BoxFit.contain),
        if(image==null&&(values['imagePath']??'').isNotEmpty) const Text('기존 이미지 등록됨'),
        OutlinedButton.icon(onPressed:busy?null:()async{
          final input=html.FileUploadInputElement()..accept='image/jpeg,image/png,image/webp';
          input.onChange.first.then((_) async {
            final file=(input.files?.isNotEmpty??false)?input.files!.first:null;
            if(file==null||!ctx.mounted)return;
            if(file.size>5242880||!['image/jpeg','image/png','image/webp'].contains(file.type)){refresh(()=>error='JPG, PNG, WebP 이미지 5MB 이하만 가능합니다.');return;}
            final reader=html.FileReader();
            reader.readAsArrayBuffer(file);
            await reader.onLoad.first;
            if(!ctx.mounted)return;
            final result=reader.result;
            if(result is Uint8List){refresh((){image=result;mime=file.type;error='';});}
            else if(result is ByteBuffer){refresh((){image=result.asUint8List();mime=file.type;error='';});}
          });
          input.click();
        },icon:const Icon(Icons.image_outlined),label:Text(image==null?'이미지 업로드':'이미지 교체')),
        DropdownButtonFormField<String>(value:values['category'],items:[for(final c in {...categories,values['category']!}) DropdownMenuItem(value:c,child:Text(c))],onChanged:busy?null:(v)=>values['category']=v!,decoration:const InputDecoration(labelText:'카테고리',isDense:true,border:OutlineInputBorder())),
        for(final f in ['제조사','품목','제품명 / 모델번호','규격','비고']) Padding(padding:const EdgeInsets.only(top:10),child:TextFormField(initialValue:values[f],enabled:!busy,maxLength:f=='규격'||f=='비고'?500:120,decoration:InputDecoration(labelText:f=='품목'?'제품명':f,counterText:'',isDense:true,border:const OutlineInputBorder()),style:const TextStyle(fontSize:14),onChanged:(v)=>values[f]=v.trim(),validator:(v)=>(f=='제조사'||f=='품목')&&(v??'').trim().isEmpty?'필수 입력 항목입니다.':null)),
        if(old!=null) SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('사용 중'),subtitle:const Text('사용 중지 제품은 신규 마감재 선택에서 제외됩니다.'),value:values['active']!='false',onChanged:busy?null:(v)=>refresh(()=>values['active']=v.toString())),
        if(error.isNotEmpty) Text(error,style:const TextStyle(color:Colors.red)),
      ])))),
      actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:busy?null:()async{
        if(!form.currentState!.validate())return;
        refresh((){busy=true;error='';});
        try{final repo=MaterialRepository();if(image!=null){values['imagePath']=await repo.uploadImage(image!,mime);image=null;}await repo.save(values);if(ctx.mounted){refresh(()=>busy=false);Navigator.pop(ctx,true);}}
        catch(e){if(ctx.mounted)refresh((){busy=false;error='저장 실패: $e';});}
      },child:Text(busy?'저장 중':'저장'))],
    ),
  )));
}
