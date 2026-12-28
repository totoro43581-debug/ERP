import 'dart:async';
import 'package:flutter/material.dart';
import '../../../service/material_repository.dart';

const sampleMaterials = <String,List<String>>{
 '도배지':['LX Z:IN|크림화이트','LX Z:IN|회벽 아이보리','LX Z:IN|웜그레이','LX Z:IN|린넨 베이지','개나리|퓨어화이트','신한|샌드 베이지'],
 '바닥재':['동화|내추럴 오크','동화|카라멜 오크','LX Z:IN|라이트 오크'],
 '필름':['영림|내추럴 우드','현대L&C|밀키화이트','LX Z:IN|웜그레이'],
 '중문':['영림|슬라이딩 우드','영림|화이트 3연동','예림|블랙 슬림'],
 '가구':['샘플|매트 화이트','샘플|오크','샘플|그레이'],
 '주방':['샘플|싱크볼','샘플|싱크수전','샘플|후드'],
 '타일':['샘플|라이트그레이','샘플|아이보리','샘플|차콜'],
 '거실 욕실':['대림|양변기','대림|세면수전','샘플|세면대'],
 '안방 욕실':['대림|양변기','샘플|샤워수전','샘플|세면대'],
 '기타':['샘플|방문 손잡이','샘플|걸레받이','샘플|스위치'],
 '조명':['샘플|다운라이트','샘플|간접조명','샘플|평판등'],
};

class MaterialSamplePreview extends StatelessWidget {
 final Map<String,String> product;
 final double height;
 const MaterialSamplePreview({super.key,required this.product,this.height=100});
 @override
 Widget build(BuildContext context) {
   final image=_buildImage();
   if(product['active']!='false')return image;
   return SizedBox(height:height,width:double.infinity,child:Stack(fit:StackFit.expand,children:[
     image,
     const Positioned.fill(child:IgnorePointer(child:ColoredBox(color:Color(0x55000000)))),
     Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:6),decoration:BoxDecoration(color:const Color(0xE6334140),borderRadius:BorderRadius.circular(5)),child:Text('사용 중지',style:TextStyle(color:Colors.white,fontSize:height>120?16:13,fontWeight:FontWeight.w600)))),
   ]));
 }
 Widget _buildImage() {
   if((product['imagePath']??'').isNotEmpty)return _StoredMaterialImage(path:product['imagePath']!,height:height);
   if(product['id']!=null && !(product['제품명 / 모델번호']??'').startsWith('TEST-')) return Container(height:height,color:const Color(0xffF5F8F7),alignment:Alignment.center,child:const Text('이미지 미등록'));
   final i=int.tryParse(product['sampleIndex']??'${(int.tryParse((product['제품명 / 모델번호']??'').replaceFirst('TEST-',''))??1)-1}')??0;
   const colors=[Color(0xffeeeae0),Color(0xffd8c8ae),Color(0xffb8b7b2),Color(0xffe4d7c3),Color(0xfff5f5f0),Color(0xffc9b99f)];
   final category=product['category'];
   final texture=['도배지','바닥재','필름','가구','타일'].contains(category);
   return Container(height:height,width:double.infinity,color:colors[i%colors.length],child:CustomPaint(
     painter:texture?_SampleTexture(i,category=='바닥재'||category=='필름'):null,
     child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
       if(!texture) Icon(category=='중문'?Icons.door_sliding_outlined:category=='조명'?Icons.lightbulb_outline:Icons.widgets_outlined,size:34,color:Colors.black54),
       const Text('예시 이미지',style:TextStyle(fontSize:11,color:Colors.black54)),
     ])),
   ));
 }
}
class _SampleTexture extends CustomPainter {
 final int index; final bool wood;
 _SampleTexture(this.index,this.wood);
 @override
 void paint(Canvas canvas,Size size){
   final p=Paint()..color=Colors.black.withOpacity(.055)..strokeWidth=1;
   for(var i=0;i<180;i++){
     final x=((i*37+index*11)%997)/997*size.width;
     final y=((i*71)%991)/991*size.height;
     canvas.drawLine(Offset(x,y),Offset(x+(wood?24:2),y+(wood?1:2)),p);
   }
 }
 @override bool shouldRepaint(covariant _SampleTexture oldDelegate)=>oldDelegate.index!=index||oldDelegate.wood!=wood;
}

Future<Map<String,String>?> pickMaterial(BuildContext context,String category) =>
 showDialog<Map<String,String>>(context:context,builder:(_)=>_MaterialPicker(category:category));

class _MaterialPicker extends StatefulWidget {
 final String category;
 const _MaterialPicker({required this.category});
 @override State<_MaterialPicker> createState()=>_MaterialPickerState();
}
class _MaterialPickerState extends State<_MaterialPicker>{
 final repo=MaterialRepository();
 List<Map<String,String>> items=[];
 String query='',error='';
 int page=0,request=0;
 bool loading=true,more=false;
 Timer? timer;
 @override void initState(){super.initState();fetch();}
 @override void dispose(){timer?.cancel();super.dispose();}
 Future<void> fetch() async {
   final token=++request;
   setState(()=>loading=true);
   try{
     final rows=await repo.page(category:widget.category,search:query,offset:page*48,size:49,picker:true);
     if(mounted&&token==request)setState((){items=rows.take(48).toList();more=rows.length>48;loading=false;error='';});
   }catch(e){if(mounted&&token==request)setState((){loading=false;error='조회 실패: $e';});}
 }
 @override Widget build(BuildContext context)=>AlertDialog(
 shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
 title:Text('${widget.category} 제품 선택',style:const TextStyle(fontSize:16)),
 content:SizedBox(width:720,height:420,child:Column(children:[
 TextField(onChanged:(v){query=v.trim();page=0;request++;timer?.cancel();setState(()=>loading=true);timer=Timer(const Duration(milliseconds:350),fetch);},decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'제조사, 제품명, 모델번호 검색',isDense:true,border:OutlineInputBorder())),
 const SizedBox(height:8),
 Expanded(child:loading?const Center(child:CircularProgressIndicator()):error.isNotEmpty?Center(child:Text(error)):items.isEmpty?const Center(child:Text('검색 결과가 없습니다.')):GridView.builder(
 gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:240,mainAxisExtent:176,crossAxisSpacing:8,mainAxisSpacing:8),
 itemCount:items.length,itemBuilder:(context,i){final p=items[i];return Card(
 shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6),side:const BorderSide(color:Color(0xffDDE5E3))),
 clipBehavior:Clip.antiAlias,child:InkWell(onTap:()=>Navigator.pop(context,p),child:Column(children:[
 MaterialSamplePreview(product:p),Text(p['제조사']!,style:const TextStyle(fontSize:12)),
 Text(p['품목']!,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),
 Text(p['제품명 / 모델번호']!,style:const TextStyle(fontSize:12)),
 ])));})),
 Row(mainAxisAlignment:MainAxisAlignment.end,children:[IconButton(onPressed:loading||page==0?null:(){page--;fetch();},icon:const Icon(Icons.chevron_left)),Text('${page+1}'),IconButton(onPressed:loading||!more?null:(){page++;fetch();},icon:const Icon(Icons.chevron_right))]),
 ])),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기'))]);
}

class _StoredMaterialImage extends StatefulWidget {
 final String path;
 final double height;
 const _StoredMaterialImage({required this.path,required this.height});
 @override State<_StoredMaterialImage> createState()=>_StoredMaterialImageState();
}
class _StoredMaterialImageState extends State<_StoredMaterialImage>{
 late Future<String> url;
 @override void initState(){super.initState();url=MaterialRepository().imageUrl(widget.path,thumbnail:widget.height<=120);}
 @override void didUpdateWidget(covariant _StoredMaterialImage oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.path!=widget.path||(oldWidget.height<=120)!=(widget.height<=120))url=MaterialRepository().imageUrl(widget.path,thumbnail:widget.height<=120);}
 @override Widget build(BuildContext context)=>SizedBox(height:widget.height,width:double.infinity,child:FutureBuilder<String>(future:url,builder:(context,snapshot){
 if(snapshot.hasError)return const Center(child:Text('이미지 조회 실패'));
 if(!snapshot.hasData)return const Center(child:Text('이미지 불러오는 중'));
 return Image.network(snapshot.data!,fit:BoxFit.contain,errorBuilder:(context,error,stack)=>const Center(child:Text('이미지 표시 실패')));
 }));
}
