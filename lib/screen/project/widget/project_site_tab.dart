import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../service/site_photo_repository.dart';

class ProjectSiteTab extends StatefulWidget {
  final String projectId;
  const ProjectSiteTab({super.key,required this.projectId});
  @override State<ProjectSiteTab> createState()=>_ProjectSiteTabState();
}
class _ProjectSiteTabState extends State<ProjectSiteTab>{
  final repo=SitePhotoRepository();
  final trades=['전체','철거','바닥철거','설비','전기','목공','타일시공','필름','도장','도배','바닥시공','가구','샷시시공','중문','유리','전체청소','기타'];
  String trade='전체',error='';
  bool busy=false,loading=true;
  int page=0,request=0;
  List<Map<String,dynamic>> rows=[];
  final urls=<String,Future<String>>{};
  @override void initState(){super.initState();load();}
  Future<void> load() async{
    final token=++request;
    setState(()=>loading=true);
    try{
      final data=await repo.load(widget.projectId,trade,page*48);
      if(mounted&&token==request)setState((){rows=data;urls.clear();error='';loading=false;});
    }catch(e){if(mounted&&token==request)setState((){error='사진 조회 실패: $e';loading=false;});}
  }
  Future<void> upload() async{
    if(busy||trade=='전체')return;
    final selected=trade;
    final input=html.FileUploadInputElement()..accept='image/jpeg,image/png,image/webp'..multiple=true;
    input.click();
    await input.onChange.first;
    if(!mounted||busy)return;
    final files=input.files??[];
    if(files.isEmpty)return;
    setState(()=>busy=true);
    final failures=<String>[];
    for(final file in files){
      try{
        if(file.size>10*1024*1024)throw FormatException('최대 10MB');
        final reader=html.FileReader();
        final done=reader.onLoadEnd.first;
        reader.readAsArrayBuffer(file);
        await done;
        final raw=reader.result;
        await repo.upload(widget.projectId,selected,raw is ByteBuffer?raw.asUint8List():raw as Uint8List,file.type);
      }catch(e){failures.add('${file.name}: $e');}
    }
    if(!mounted)return;
    setState(()=>busy=false);
    page=0;await load();
    if(mounted&&failures.isNotEmpty)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('등록 실패 사진'),content:SizedBox(width:400,child:SingleChildScrollView(child:Text(failures.join('\n')))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
  }
  Widget photo(Map<String,dynamic> row){
    final path=row['path'].toString();
    return FutureBuilder<String>(future:urls.putIfAbsent(path,()=>repo.url(path)),builder:(context,snapshot){
      if(snapshot.hasError)return const Center(child:Icon(Icons.broken_image_outlined));
      if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
      final url=snapshot.data!;
      return InkWell(onTap:()=>showDialog<void>(context:context,builder:(ctx)=>Dialog(child:SizedBox(width:900,height:650,child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),Expanded(child:InteractiveViewer(child:Image.network(url,fit:BoxFit.contain)))])))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Expanded(child:Image.network(url,fit:BoxFit.cover,cacheWidth:480,errorBuilder:(c,e,s)=>const Icon(Icons.broken_image_outlined))),Padding(padding:const EdgeInsets.all(6),child:Text('${row['trade']} · ${row['created_at'].toString().split('T').first}',style:const TextStyle(fontSize:13))) ]));
    });
  }
  @override Widget build(BuildContext context)=>Container(
    padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffDDE5E3)),borderRadius:BorderRadius.circular(6)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Expanded(child:Text('현장 사진',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),IconButton(onPressed:busy?null:load,icon:const Icon(Icons.refresh)),FilledButton.icon(onPressed:busy||trade=='전체'?null:upload,icon:const Icon(Icons.upload),label:Text(busy?'등록 중':'사진 등록'))]),
      const SizedBox(height:8),
      Wrap(spacing:6,runSpacing:6,children:[for(final t in trades)ChoiceChip(label:Text(t),selected:trade==t,onSelected:busy?null:(_){setState((){trade=t;page=0;});load();})]),
      const SizedBox(height:12),
      if(trade=='전체')const Text('사진을 등록하려면 공종을 선택하세요.'),
      if(loading)const LinearProgressIndicator() else if(error.isNotEmpty)Text(error) else if(rows.isEmpty)const Padding(padding:EdgeInsets.all(32),child:Center(child:Text('등록된 사진이 없습니다.'))) else GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:240,mainAxisExtent:190,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:rows.length,itemBuilder:(context,i)=>photo(rows[i])),
      Row(mainAxisAlignment:MainAxisAlignment.end,children:[IconButton(onPressed:busy||loading||page==0?null:(){page--;load();},icon:const Icon(Icons.chevron_left)),Text('${page+1}'),IconButton(onPressed:busy||loading||rows.length<48?null:(){page++;load();},icon:const Icon(Icons.chevron_right))])
    ]));
}
