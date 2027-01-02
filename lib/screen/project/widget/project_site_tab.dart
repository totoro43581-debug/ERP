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
  // Display labels are derived from the current directory; stored keys never change.
  Map<String,String> _tradeLabels={};
  String tradeLabel(String name)=>_tradeLabels[name]??(name.startsWith('trade:')
    ?'공종 ${name.substring(6)}'
    :name=='주방가구(현장 미팅 이후 변동될 수 있습니다)'?'주방가구':name);

  Future<void> showEstimateItems(String key,List<Map<String,dynamic>> items) async{
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('${tradeLabel(key)} · 계약 품목',style:const TextStyle(fontSize:16)),
      content:SizedBox(width:520,height:340,child:ListView.separated(
        itemCount:items.length,separatorBuilder:(_,i)=>const Divider(height:1),
        itemBuilder:(context,i){
          final item=items[i];
          final spaces={for(final k in ['room','space']) if((item[k]??'').toString().trim().isNotEmpty) item[k].toString()};
          return Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text((item['name']??'품목명 미등록').toString(),style:const TextStyle(fontWeight:FontWeight.w600)),
              Text([item['code'],item['group'],...spaces].where((v)=>v!=null&&v.toString().isNotEmpty).join(' · '),
                style:const TextStyle(fontSize:12,color:muted)),
            ]));
        })),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    ));
  }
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

  Future<void> saveMemo(String name,String value) async{
    await repo.addMemo(widget.projectId,name,value);
    if(mounted)refreshRecords();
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
  // Display order only; original estimate and storage trade names remain unchanged.
  static const _tradeOrder=[
    '공사준비','보양','철거','바닥철거','설비','방수','전기','샷시시공','창호','목공',
    '방문/문틀','문·문틀','타일시공','주방/현관타일','베란다타일','거실욕실','안방욕실','욕실',
    '도장','필름','도배','바닥','바닥시공','가구','주방가구','중문','유리','기타시공','기타','전체청소',
  ];
  int tradeRank(String name){
    final index=_tradeOrder.indexOf(tradeLabel(name));
    return index<0?_tradeOrder.length:index;
  }
  Widget photoStrip(String name,List<Map<String,dynamic>> rows){
    if(rows.isEmpty)return const SizedBox(height:64,child:Center(child:Text('등록된 사진 없음',
      style:TextStyle(fontSize:12,color:muted))));
    return LayoutBuilder(builder:(context,c){
      final count=((c.maxWidth-8)/72).floor().clamp(1,3).toInt();
      return Row(children:[
        for(final row in rows.take(count))Padding(
          padding:const EdgeInsets.only(right:6),
          child:ClipRRect(borderRadius:BorderRadius.circular(5),child:photo(row,size:64))),
        if(rows.length>count)Expanded(child:Align(alignment:Alignment.centerLeft,
          child:IconButton(tooltip:'${tradeLabel(name)} 사진 전체 보기',
            onPressed:()=>showPhotos(name),icon:const Icon(Icons.more_horiz,size:19),
            padding:EdgeInsets.zero,constraints:const BoxConstraints.tightFor(width:26,height:30)))),
      ]);
    });
  }
  Widget tradeCard(String name,double width,Map<String,List<Map<String,dynamic>>> memos,Map<String,List<Map<String,dynamic>>> photos,{List<Map<String,dynamic>> items=const [],bool legacy=false,bool unclassified=false}){
    final notes=memos[name]??[];
    final images=photos[name]??[];
    return SizedBox(width:width,key:ValueKey('site-trade:$name'),
      child:Material(color:Colors.white,
        shape:RoundedRectangleBorder(side:const BorderSide(color:line),borderRadius:BorderRadius.circular(8)),
        clipBehavior:Clip.antiAlias,
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Container(
            color:const Color(0xffEAF0EE),
            padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),
            child:Row(children:[
              Container(width:4,height:15,decoration:BoxDecoration(color:const Color(0xff285B51),borderRadius:BorderRadius.circular(2))),
              const SizedBox(width:8),
              Expanded(child:Text(tradeLabel(name),maxLines:1,overflow:TextOverflow.ellipsis,
                style:const TextStyle(fontSize:15,fontWeight:FontWeight.w700,color:Color(0xff183D37)))),
            ]),
          ),
          Padding(padding:const EdgeInsets.all(10),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            if(legacy)const Padding(padding:EdgeInsets.only(bottom:4),child:Text('기존 공정 기록',style:TextStyle(fontSize:12,color:muted))),
            if(unclassified)const Padding(padding:EdgeInsets.only(bottom:4),child:Text('항목관리 공종 미분류',style:TextStyle(fontSize:12,color:muted))),
            if(items.isNotEmpty)Align(alignment:Alignment.centerLeft,child:TextButton.icon(
              style:_compact,onPressed:()=>showEstimateItems(name,items),icon:const Icon(Icons.list_alt_outlined,size:15),
              label:Text('계약 품목 ${items.length}건'))),
            Row(children:[
              const Expanded(child:Text('현장 사진',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),
              if(images.isNotEmpty)TextButton(style:_compact,onPressed:()=>showPhotos(name),child:const Text('전체 보기')),
              Tooltip(message:'${tradeLabel(name)} 사진 등록',child:OutlinedButton.icon(
                style:_compact,onPressed:busy?null:()=>upload(name),
                icon:const Icon(Icons.add_a_photo_outlined,size:15),label:const Text('사진 등록'))),
            ]),
            const SizedBox(height:4),
            DecoratedBox(decoration:BoxDecoration(color:const Color(0xffF5F8F7),borderRadius:BorderRadius.circular(6)),
              child:Padding(padding:const EdgeInsets.all(4),child:photoStrip(name,images))),
            const SizedBox(height:8),
            Row(children:[
              const Expanded(child:Text('현장 메모',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),
              if(notes.isNotEmpty)TextButton(style:_compact,onPressed:()=>showMemos(name),child:const Text('기록 보기')),
            ]),
            if(notes.isNotEmpty)InkWell(onTap:()=>showMemos(name),
              child:Padding(padding:const EdgeInsets.only(bottom:6),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(notes.first['memo'].toString(),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)),
                Text(dateOf(notes.first),style:const TextStyle(fontSize:11,color:muted)),
              ]))),
            _SiteMemoInput(
              key:ValueKey('memo-input:$name'),label:tradeLabel(name),enabled:!busy,
              onSave:(value)=>saveMemo(name,value),
            ),
          ])),
        ]),
      ));
  }
  @override Widget build(BuildContext context)=>Material(
    color:Colors.white,shape:RoundedRectangleBorder(side:const BorderSide(color:line),borderRadius:BorderRadius.circular(6)),
    child:Padding(padding:const EdgeInsets.all(8),child:FutureBuilder<Map<String,dynamic>>(future:estimate,builder:(context,est)=>
      FutureBuilder<Map<String,Map<String,List<Map<String,dynamic>>>>>(future:records,builder:(context,snapshot){
        final tradeRows=(est.data?['trades'] as List? ?? const []).whereType<Map>().toList();
        final groups=tradeRows.map((v)=>v['trade'].toString()).toList();
        final directory=(est.data?['trade_catalog'] as List? ?? const []).whereType<Map>().toList();
        final hasDirectory=est.data?['trade_catalog'] is List;
        if(hasDirectory)_tradeLabels={
          for(final g in directory)'trade:${g['code']}':g['name'].toString(),
        };
        final itemsByTrade=<String,List<Map<String,dynamic>>>{
          for(final g in tradeRows)g['trade'].toString():
            (g['estimate_items'] as List? ?? const []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList(),
        };
        final unmapped={for(final g in tradeRows)if(hasDirectory&&g['trade_code']==null)g['trade'].toString()};
        final memos=snapshot.data?['memos']??<String,List<Map<String,dynamic>>>{};
        final photos=snapshot.data?['photos']??<String,List<Map<String,dynamic>>>{};
        final names=<String>{...groups,...memos.keys,...photos.keys,...added}.where((v)=>v!='전체'&&v.isNotEmpty).toList();
        // Tie-break on the incoming order so unknown trades stay predictable.
        final originalOrder={for(final (i,name) in names.indexed)name:i};
        names.sort((a,b){
          final rank=tradeRank(a).compareTo(tradeRank(b));
          return rank!=0?rank:originalOrder[a]!.compareTo(originalOrder[b]!);
        });
        final available=hasDirectory
          ?[for(final g in directory)if(g['active']==true)'trade:${g['code']}']
          :defaults;
        final extras=available.where((v)=>!names.contains(v)).toList();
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
          if(names.isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:LayoutBuilder(builder:(context,c){
            const gap=10.0;
            final columns=c.maxWidth>=930?3:c.maxWidth>=600?2:1;
            final width=(c.maxWidth-gap*(columns-1))/columns;
            return Wrap(key:ValueKey(columns>1?'site-wide-layout':'site-narrow-layout'),
              spacing:gap,runSpacing:gap,children:[
                for(final name in names)tradeCard(name,width,memos,photos,
                  items:itemsByTrade[name]??const [],
                  legacy:hasDirectory&&!name.startsWith('trade:')&&!groups.contains(name),
                  unclassified:unmapped.contains(name)),
              ]);
          })),
        ]);
      }))));
}

// Each card owns its draft. Refreshing other cards does not discard typing.
class _SiteMemoInput extends StatefulWidget {
  final String label;
  final bool enabled;
  final Future<void> Function(String) onSave;
  const _SiteMemoInput({super.key,required this.label,required this.enabled,required this.onSave});
  @override State<_SiteMemoInput> createState()=>_SiteMemoInputState();
}
class _SiteMemoInputState extends State<_SiteMemoInput>{
  final controller=TextEditingController();
  bool saving=false;
  String? error;
  @override void dispose(){controller.dispose();super.dispose();}
  Future<void> save() async{
    if(saving||!widget.enabled)return;
    final value=controller.text.trim();
    if(value.isEmpty){setState(()=>error='메모를 입력해 주세요.');return;}
    if(value.length>3000){setState(()=>error='메모는 최대 3000자입니다.');return;}
    setState((){saving=true;error=null;});
    try{
      await widget.onSave(value);
      if(mounted){controller.clear();setState(()=>saving=false);}
    }catch(_){
      if(mounted)setState((){saving=false;error='저장 실패. 다시 시도해 주세요.';});
    }
  }
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
      Expanded(child:TextField(
        controller:controller,enabled:widget.enabled&&!saving,
        minLines:1,maxLines:3,style:const TextStyle(fontSize:13),
        decoration:const InputDecoration(
          hintText:'작업 메모 입력',isDense:true,
          contentPadding:EdgeInsets.symmetric(horizontal:8,vertical:8),
          border:OutlineInputBorder(),
        ),
        onChanged:(_){if(error!=null)setState(()=>error=null);},
      )),
      const SizedBox(width:6),
      Tooltip(message:'${widget.label} 메모 저장',child:FilledButton(
        style:FilledButton.styleFrom(
          backgroundColor:const Color(0xff285B51),minimumSize:const Size(48,32),
          padding:const EdgeInsets.symmetric(horizontal:8),tapTargetSize:MaterialTapTargetSize.shrinkWrap,
          textStyle:const TextStyle(fontSize:13)),
        onPressed:saving||!widget.enabled?null:save,child:Text(saving?'저장 중':'저장'),
      )),
    ]),
    if(error!=null)Padding(padding:const EdgeInsets.only(top:3),child:Text(error!,style:const TextStyle(fontSize:12,color:Color(0xffB84040)))),
  ]);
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
