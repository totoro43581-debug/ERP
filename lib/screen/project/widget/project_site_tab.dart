import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../service/site_photo_repository.dart';

class ProjectSiteTab extends StatefulWidget {
  final String projectId;
  final SitePhotoRepository? repository;
  const ProjectSiteTab({super.key,required this.projectId,this.repository});
  @override State<ProjectSiteTab> createState()=>_ProjectSiteTabState();
}
class _ProjectSiteTabState extends State<ProjectSiteTab>{
  late final repo=widget.repository??SitePhotoRepository();
  static const defaults=['철거','바닥철거','설비','전기','목공','타일시공','필름','도장','도배','바닥시공','가구','샷시시공','중문','유리','전체청소','기타'];
  static const line=Color(0xffDDE5E3);
  static const muted=Color(0xff66736F);
  final added=<String>{};
  final urls=<String,Future<String>>{};
  bool busy=false;
  late Future<Map<String,dynamic>> estimate;
  late Future<Map<String,Map<String,List<Map<String,dynamic>>>>> records;
  @override void initState(){
    super.initState();
    estimate=repo.estimateTrades(widget.projectId);
    records=loadRecords();
  }
  Future<Map<String,Map<String,List<Map<String,dynamic>>>>> loadRecords() async{
    final result=await Future.wait([repo.memoPreviews(widget.projectId),repo.photoPreviews(widget.projectId)]);
    return {'memos':result[0],'photos':result[1]};
  }
  void refreshRecords(){
    final next=loadRecords();
    setState((){records=next;urls.clear();});
  }
  void refreshAll(){
    final next=repo.estimateTrades(widget.projectId);
    final data=loadRecords();
    setState((){estimate=next;records=data;urls.clear();});
  }
  String tradeLabel(String name)=>name=='주방가구(현장 미팅 이후 변동될 수 있습니다)'?'주방가구':name;
  String dateOf(Map<String,dynamic> row){
    final date=DateTime.tryParse(row['created_at'].toString())?.toLocal();
    return date==null?'':date.toString().substring(0,16);
  }
  static const _compact=ButtonStyle(
    minimumSize:WidgetStatePropertyAll(Size(0,30)),
    padding:WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal:9)),
    tapTargetSize:MaterialTapTargetSize.shrinkWrap,
    visualDensity:VisualDensity.compact,
    textStyle:WidgetStatePropertyAll(TextStyle(fontSize:13)),
  );

  Future<void> editMemo(String selected) async {
    if(busy)return;
    String value='',failure='';
    bool saving=false;
    final saved=await showDialog<bool>(context:context,barrierDismissible:false,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>PopScope(canPop:!saving,
        child:AlertDialog(title:Text('${tradeLabel(selected)} · 현장 메모'),
          content:SizedBox(width:480,child:Column(mainAxisSize:MainAxisSize.min,children:[
            TextFormField(autofocus:true,enabled:!saving,minLines:3,maxLines:6,maxLength:3000,
              decoration:const InputDecoration(labelText:'작업 내용 / 현장 특이사항',border:OutlineInputBorder()),
              onChanged:(v)=>value=v),
            if(failure.isNotEmpty)Text(failure,style:const TextStyle(color:Colors.red)),
          ])),
          actions:[
            TextButton(onPressed:saving?null:()=>Navigator.pop(ctx,false),child:const Text('취소')),
            FilledButton(onPressed:saving?null:() async{
              if(value.trim().isEmpty){update(()=>failure='메모 내용을 입력해 주세요.');return;}
              update((){saving=true;failure='';});
              try{
                await repo.addMemo(widget.projectId,selected,value.trim());
                if(ctx.mounted){update(()=>saving=false);Navigator.pop(ctx,true);}
              }catch(_){if(ctx.mounted)update((){saving=false;failure='메모 저장 실패. 입력 내용은 유지됩니다.';});}
            },child:Text(saving?'저장 중':'저장')),
          ],
        ),
      )));
    if(mounted&&saved==true)refreshRecords();
  }

  Future<void> upload(String selected) async{
    if(busy)return;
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
    refreshRecords();
    if(mounted&&failures.isNotEmpty)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('등록 실패 사진'),content:SizedBox(width:400,child:SingleChildScrollView(child:Text(failures.join('\n')))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
  }

  Widget photo(Map<String,dynamic> row,{double size=42}){
    final path=row['path'].toString();
    return SizedBox(width:size,height:size,child:FutureBuilder<String>(
      future:urls.putIfAbsent(path,()=>repo.url(path)),builder:(context,snapshot){
        if(snapshot.hasError)return const Icon(Icons.broken_image_outlined,size:18);
        if(!snapshot.hasData)return const Center(child:SizedBox(width:14,height:14,child:CircularProgressIndicator(strokeWidth:2)));
        final url=snapshot.data!;
        return InkWell(onTap:()=>showDialog<void>(
          context:context,barrierColor:Colors.black87,
          builder:(ctx)=>SitePhotoViewer(image:Image.network(url,
            fit:BoxFit.contain,
            frameBuilder:(context,child,frame,sync)=>sync||frame!=null?child:
              const SizedBox(width:180,height:120,child:Center(child:CircularProgressIndicator(color:Colors.white))),
            errorBuilder:(context,error,stack)=>const SizedBox(width:240,height:120,
              child:Center(child:Text('사진을 불러오지 못했습니다.',style:TextStyle(color:Colors.white,fontSize:14)))),
          ))),
          child:Image.network(url,fit:BoxFit.cover,cacheWidth:size<=42?160:480,errorBuilder:(c,e,s)=>const Icon(Icons.broken_image_outlined)));
      }));
  }
  Future<void> showMemos(String name) async{
    final future=repo.memos(widget.projectId,name);
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('${tradeLabel(name)} · 현장 메모',style:const TextStyle(fontSize:16)),
      content:SizedBox(width:520,height:360,child:FutureBuilder<List<Map<String,dynamic>>>(
        future:future,builder:(context,snapshot){
          if(snapshot.hasError)return const Text('메모 조회 실패');
          if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
          final rows=snapshot.data!;
          return ListView.separated(itemCount:rows.length,separatorBuilder:(_,i)=>const Divider(),
            itemBuilder:(context,i)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(dateOf(rows[i]),style:const TextStyle(fontSize:12,color:muted)),
              SelectableText(rows[i]['memo'].toString()),
            ]));
        })),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    ));
  }
  Future<void> showPhotos(String name) async{
    var page=0;
    var future=repo.load(widget.projectId,name,0);
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text('${tradeLabel(name)} · 현장 사진',style:const TextStyle(fontSize:16)),
      content:SizedBox(width:620,height:400,child:FutureBuilder<List<Map<String,dynamic>>>(
        future:future,builder:(context,snapshot){
          if(snapshot.hasError)return const Text('사진 조회 실패');
          if(snapshot.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
          final rows=snapshot.data??[];
          return Column(children:[
            Expanded(child:GridView.extent(maxCrossAxisExtent:130,mainAxisSpacing:6,crossAxisSpacing:6,
              children:[for(final row in rows)photo(row,size:120)])),
            Row(mainAxisAlignment:MainAxisAlignment.end,children:[
              IconButton(onPressed:page==0?null:(){final next=repo.load(widget.projectId,name,(page-1)*48);update((){page--;future=next;});},icon:const Icon(Icons.chevron_left)),
              Text('${page+1}'),
              IconButton(onPressed:rows.length<48?null:(){final next=repo.load(widget.projectId,name,(page+1)*48);update((){page++;future=next;});},icon:const Icon(Icons.chevron_right)),
            ])
          ]);
        })),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    )));
  }
  Widget smallAction(String hint,IconData icon,VoidCallback? action)=>IconButton(
    tooltip:hint,onPressed:action,icon:Icon(icon,size:17),
    padding:EdgeInsets.zero,visualDensity:VisualDensity.compact,
    constraints:const BoxConstraints.tightFor(width:30,height:30));
  Widget memoCell(String name,List<Map<String,dynamic>> rows)=>Row(children:[
    Expanded(child:rows.isEmpty?const Text('—',style:TextStyle(fontSize:13,color:muted)):
      InkWell(onTap:()=>showMemos(name),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(rows.first['memo'].toString(),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)),
        Text('${dateOf(rows.first)}${rows.length>1?' · 이전 메모 있음':''}',style:const TextStyle(fontSize:11,color:muted)),
      ]))),
    smallAction('${tradeLabel(name)} 메모 추가',Icons.edit_note,busy?null:()=>editMemo(name)),
  ]);
  Widget photoCell(String name,List<Map<String,dynamic>> rows)=>Row(children:[
    Expanded(child:rows.isEmpty?const Text('—',style:TextStyle(fontSize:13,color:muted)):
      LayoutBuilder(builder:(context,c){
        final count=((c.maxWidth-28)/46).floor().clamp(1,3).toInt();
        return Row(children:[
          for(final row in rows.take(count))Padding(padding:const EdgeInsets.only(right:4),child:photo(row)),
          if(rows.length>count)smallAction('${tradeLabel(name)} 사진 전체 보기',Icons.more_horiz,()=>showPhotos(name)),
        ]);
      })),
    smallAction('${tradeLabel(name)} 사진 등록',Icons.add_a_photo_outlined,busy?null:()=>upload(name)),
  ]);
  Widget tradeRow(String name,bool wide,Map<String,List<Map<String,dynamic>>> memos,Map<String,List<Map<String,dynamic>>> photos){
    final title=Text(tradeLabel(name),style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600));
    final memo=memoCell(name,memos[name]??[]);
    final images=photoCell(name,photos[name]??[]);
    return Container(key:ValueKey('site-trade:$name'),padding:const EdgeInsets.symmetric(horizontal:6,vertical:3),
      decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:line))),
      constraints:const BoxConstraints(minHeight:38),
      child:wide?Row(children:[
        SizedBox(width:120,child:title),const SizedBox(width:8),
        Expanded(flex:5,child:memo),const SizedBox(width:12),Expanded(flex:4,child:images),
      ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        title,Row(children:[const SizedBox(width:48,child:Text('메모',style:TextStyle(fontSize:12,color:muted))),Expanded(child:memo)]),
        Row(children:[const SizedBox(width:48,child:Text('사진',style:TextStyle(fontSize:12,color:muted))),Expanded(child:images)]),
      ]));
  }
  @override Widget build(BuildContext context)=>Material(
    color:Colors.white,shape:RoundedRectangleBorder(side:const BorderSide(color:line),borderRadius:BorderRadius.circular(6)),
    child:Padding(padding:const EdgeInsets.all(8),child:FutureBuilder<Map<String,dynamic>>(future:estimate,builder:(context,est)=>
      FutureBuilder<Map<String,Map<String,List<Map<String,dynamic>>>>>(future:records,builder:(context,snapshot){
        final groups=(est.data?['trades'] as List? ?? const []).map((v)=>(v as Map)['trade'].toString()).toList();
        final memos=snapshot.data?['memos']??<String,List<Map<String,dynamic>>>{};
        final photos=snapshot.data?['photos']??<String,List<Map<String,dynamic>>>{};
        final names=<String>{...groups,...memos.keys,...photos.keys,...added}.where((v)=>v!='전체'&&v.isNotEmpty).toList();
        final extras=defaults.where((v)=>!names.contains(v)).toList();
        final pending=est.connectionState!=ConnectionState.done||snapshot.connectionState!=ConnectionState.done;
        return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[
            const Expanded(child:Text('현장 공정',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
            OutlinedButton(style:_compact,onPressed:busy?null:refreshAll,child:const Text('새로고침')),
            const SizedBox(width:6),
            PopupMenuButton<String>(enabled:!busy&&extras.isNotEmpty,tooltip:'추가 공정',
              onSelected:(name)=>setState(()=>added.add(name)),
              itemBuilder:(context)=>[for(final name in extras)PopupMenuItem(value:name,child:Text(tradeLabel(name)))],
              child:const Padding(padding:EdgeInsets.symmetric(horizontal:6,vertical:5),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.add,size:16),Text('추가 공정',style:TextStyle(fontSize:13))]))),
          ]),
          if(pending)const LinearProgressIndicator(),
          if(est.hasError)const Text('견적 조회 실패 · 새로고침을 눌러 주세요.',style:TextStyle(fontSize:12,color:muted)),
          if(snapshot.hasError)const Text('메모·사진 조회 실패 · 새로고침을 눌러 주세요.',style:TextStyle(fontSize:12,color:muted)),
          if(!pending&&!est.hasError&&groups.isEmpty)const Text('연결된 계약 견적 공정이 없습니다. 추가 공정에서 등록할 수 있습니다.',style:TextStyle(fontSize:12,color:muted)),
          if(names.isNotEmpty)LayoutBuilder(builder:(context,c){
            final wide=c.maxWidth>=600;
            return Column(key:ValueKey(wide?'site-wide-layout':'site-narrow-layout'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              if(wide)Container(color:const Color(0xffEAF0EE),padding:const EdgeInsets.symmetric(horizontal:6,vertical:6),child:const Row(children:[
                SizedBox(width:120,child:Text('공정',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),SizedBox(width:8),
                Expanded(flex:5,child:Text('현장 메모',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),SizedBox(width:12),
                Expanded(flex:4,child:Text('현장 사진',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),
              ])),
              for(final name in names)tradeRow(name,wide,memos,photos),
            ]);
          }),
        ]);
      }))));
}

/// Photo-sized lightbox. Loose dialog constraints preserve the image's aspect
/// ratio while limiting it to the available viewport. No fixed white canvas.
class SitePhotoViewer extends StatelessWidget {
  final Widget image;
  const SitePhotoViewer({super.key,required this.image});

  @override
  Widget build(BuildContext context)=>Dialog(
    backgroundColor:Colors.transparent,
    surfaceTintColor:Colors.transparent,
    shadowColor:Colors.transparent,
    elevation:0,
    insetPadding:const EdgeInsets.all(24),
    constraints:const BoxConstraints(),
    child:Stack(
      alignment:Alignment.topRight,
      children:[
        ClipRRect(
          borderRadius:BorderRadius.circular(4),
          child:InteractiveViewer(
            key:const ValueKey('site-photo-zoom'),
            minScale:1,maxScale:5,
            child:image,
          ),
        ),
        Positioned(top:6,right:6,child:IconButton(
          tooltip:'사진 닫기',
          style:IconButton.styleFrom(
            foregroundColor:Colors.white,
            backgroundColor:Colors.black.withValues(alpha:0.65),
            minimumSize:const Size(32,32),
            tapTargetSize:MaterialTapTargetSize.shrinkWrap,
            padding:const EdgeInsets.all(6),
          ),
          icon:const Icon(Icons.close,size:20),
          onPressed:()=>Navigator.of(context).pop(),
        )),
      ],
    ),
  );
}
