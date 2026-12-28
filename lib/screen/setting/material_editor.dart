import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../service/material_repository.dart';
import '../project/widget/material_product_picker.dart';

Future<bool?> editMaterial(BuildContext context,String category,[Map<String,String>? old,List<String> categories=const ['도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타']]) {
  final values=<String,String>{'active':'true','category':category,'제조사':'','품목':'','제품명 / 모델번호':'','규격':'','비고':'',...?old};
  final form=GlobalKey<FormState>();
  bool busy=false;
  Uint8List? image;
  String mime='';
  String? pendingImagePath;
  bool readingImage=false;
  String error='';
  return showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>PopScope(
    canPop:!busy,
    child:AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:Text(old==null?'자재 등록':'자재 수정',style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,
      content:SizedBox(width:640,child:SingleChildScrollView(child:Form(key:form,child:LayoutBuilder(builder:(context,constraints){
        final preview=Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        ClipRRect(borderRadius:BorderRadius.circular(6),child: image!=null?Image.memory(image!,height:200,fit:BoxFit.contain,errorBuilder:(context,error,stack)=>const SizedBox(height:200,child:Center(child:Text('이미지를 표시할 수 없습니다.')))):old!=null?MaterialSamplePreview(product:values,height:200):Container(height:200,color:const Color(0xffF5F8F7),child:const Center(child:Icon(Icons.image_outlined,size:36,color:Color(0xff829994))))),
        const SizedBox(height:10),
        OutlinedButton.icon(onPressed:busy||readingImage?null:()async{
          final input=html.FileUploadInputElement()..accept='image/jpeg,image/png,image/webp';
          input.onChange.first.then((_) async {
            final file=(input.files?.isNotEmpty??false)?input.files!.first:null;
            if(file==null||!ctx.mounted)return;
            if(file.size>5242880||!['image/jpeg','image/png','image/webp'].contains(file.type)){refresh(()=>error='JPG, PNG, WebP 이미지 5MB 이하만 가능합니다.');return;}
            if(busy||readingImage)return;
            refresh(()=>readingImage=true);
            final reader=html.FileReader();
            final loaded=reader.onLoadEnd.first;
            reader.readAsArrayBuffer(file);
            await loaded;
            if(reader.error!=null){if(ctx.mounted)refresh((){readingImage=false;error='이미지 읽기 실패';});return;}
            if(!ctx.mounted)return;
            final result=reader.result;
            if(result is Uint8List){refresh((){image=result;mime=file.type;error='';pendingImagePath=null;readingImage=false;});}
            else if(result is ByteBuffer){refresh((){image=result.asUint8List();mime=file.type;error='';pendingImagePath=null;readingImage=false;});}
            else {refresh((){readingImage=false;error='이미지 읽기 실패';});}
          });
          input.click();
        },style:OutlinedButton.styleFrom(minimumSize:const Size(0,36),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5))),icon:const Icon(Icons.image_outlined,size:16),label:Text(old!=null||image!=null?'이미지 교체':'이미지 업로드')),
        const SizedBox(height:6),const Text('JPG · PNG · WebP / 최대 5MB',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Color(0xff66736F))),
        ]);
        final fields=Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:values['category'],items:[for(final c in {...categories,values['category']!}) DropdownMenuItem(value:c,child:Text(c))],onChanged:busy?null:(v)=>values['category']=v!,decoration:const InputDecoration(labelText:'카테고리',isDense:true,border:OutlineInputBorder())),
        for(final f in ['제조사','품목','제품명 / 모델번호','규격','비고']) Padding(padding:const EdgeInsets.only(top:10),child:TextFormField(initialValue:values[f],enabled:!busy,maxLength:f=='규격'||f=='비고'?500:120,decoration:InputDecoration(labelText:f=='품목'?'제품명':f=='제품명 / 모델번호'?'모델번호':f,counterText:'',isDense:true,border:const OutlineInputBorder()),style:const TextStyle(fontSize:14),onChanged:(v)=>values[f]=v.trim(),validator:(v)=>(f=='제조사'||f=='품목'||f=='제품명 / 모델번호')&&(v??'').trim().isEmpty?'필수 입력 항목입니다.':null)),
        if(old!=null) SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('사용 중'),subtitle:const Text('사용 중지 제품은 신규 마감재 선택에서 제외됩니다.'),value:values['active']!='false',onChanged:busy?null:(v)=>refresh(()=>values['active']=v.toString())),
        if(error.isNotEmpty) Text(error,style:const TextStyle(color:Colors.red)),
      ]);
      return constraints.maxWidth<500?Column(children:[preview,const SizedBox(height:16),fields]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:220,child:preview),const SizedBox(width:20),Expanded(child:fields)]);
      })))),
      actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(style:FilledButton.styleFrom(minimumSize:const Size(80,36),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5))),onPressed:busy||readingImage?null:()async{
        if(!form.currentState!.validate())return;
        refresh((){busy=true;error='';});
        try{final repo=MaterialRepository();final duplicate=await repo.findImportProduct(values);if(duplicate!=null&&duplicate['id']!=values['id'])throw StateError('동일 카테고리·제조사·모델번호 제품이 이미 등록되어 있습니다.');if(image!=null){pendingImagePath??=await repo.uploadImage(image!,mime);values['imagePath']=pendingImagePath!;}await repo.save(values,expected:old == null || old['id'] == null ? null : old);if(ctx.mounted){refresh(()=>busy=false);Navigator.pop(ctx,true);}}
        catch(e){if(ctx.mounted)refresh((){busy=false;error='저장 실패: $e';});}
      },child:Text(busy?'저장 중':'저장'))],
    ),
  )));
}
