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
  final trades=['전체','철거','바닥철거','설비','전기','목공','타일시공','필름','도장','도배','바닥시공','가구','샷시시공','중문','유리','전체청소','기타'];
  String trade='전체',error='';
  bool busy=false,loading=true,showExtra=false;
  int page=0,request=0;
  List<Map<String,dynamic>> rows=[];
  final urls=<String,Future<String>>{};
  late Future<Map<String,dynamic>> estimate;
  Future<List<Map<String,dynamic>>>? notes;
  @override void initState(){super.initState();estimate=repo.estimateTrades(widget.projectId);load();}
  void refreshEstimate(){
    final next=repo.estimateTrades(widget.projectId);
    setState((){estimate=next;});
  }
  String tradeLabel(String name)=>name=='주방가구(현장 미팅 이후 변동될 수 있습니다)'?'주방가구':name;
  void selectTrade(String value){
    final next=value=='전체'?null:repo.memos(widget.projectId,value);
    setState((){trade=value;page=0;notes=next;});
    load();
  }
  Future<void> editMemo() async {
    if(trade=='전체'||busy)return;
    final selected=trade;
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
    if(mounted&&saved==true&&trade==selected){
      final next=repo.memos(widget.projectId,selected);
      setState((){notes=next;});
    }
  }
  static const _compact=ButtonStyle(
    minimumSize:WidgetStatePropertyAll(Size(0,30)),
    padding:WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal:9)),
    tapTargetSize:MaterialTapTargetSize.shrinkWrap,
    visualDensity:VisualDensity.compact,
    textStyle:WidgetStatePropertyAll(TextStyle(fontSize:13)),
  );
  Widget memoPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[
      const Expanded(child:Text('현장 메모',style:TextStyle(fontSize:15,fontWeight:FontWeight.bold))),
      OutlinedButton.icon(style:_compact,onPressed:busy||trade=='전체'?null:editMemo,
        icon:const Icon(Icons.edit_note),label:const Text('메모 추가')),
    ]),
    if(trade=='전체')const Padding(padding:EdgeInsets.symmetric(vertical:4),child:Text('공정을 선택해 메모를 작성하세요.',style:TextStyle(fontSize:13)))
    else FutureBuilder<List<Map<String,dynamic>>>(future:notes,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
      if(snapshot.hasError)return Row(children:[
        const Expanded(child:Text('메모 조회 실패')),
        TextButton(onPressed:(){final next=repo.memos(widget.projectId,trade);setState((){notes=next;});},child:const Text('다시 시도')),
      ]);
      final records=snapshot.data??[];
      if(records.isEmpty)return const Padding(padding:EdgeInsets.symmetric(vertical:4),child:Text('등록된 메모가 없습니다.',style:TextStyle(fontSize:13)));
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.symmetric(vertical:3),
          child:Text('최근 메모 ${records.length}건',style:const TextStyle(fontSize:12,color:Color(0xff66736F)))),
        ConstrainedBox(constraints:const BoxConstraints(maxHeight:220),
          child:ListView.separated(shrinkWrap:true,primary:false,padding:EdgeInsets.zero,
            itemCount:records.length,separatorBuilder:(_,i)=>const Divider(height:1),
            itemBuilder:(context,i){
              final row=records[i];
              final timestamp=DateTime.tryParse(row['created_at'].toString())?.toLocal();
              final date=timestamp?.toString().substring(0,16)??'';
              final memo=row['memo'].toString();
              return InkWell(onTap:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
                title:Text('${tradeLabel(trade)} · 현장 메모',style:const TextStyle(fontSize:16)),
                content:SizedBox(width:480,child:SingleChildScrollView(child:SelectableText(memo))),
                actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))])),
                child:Padding(padding:const EdgeInsets.symmetric(vertical:5,horizontal:2),
                  child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    SizedBox(width:92,child:Text(date,style:const TextStyle(fontSize:11,color:Color(0xff66736F)))),
                    const SizedBox(width:6),
                    Expanded(child:Text(memo,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13))),
                  ])));
            })),
        if(records.length==100)const Text('최근 메모 100건을 표시합니다.',style:TextStyle(fontSize:12)),
      ]);
    }),
  ]);
  Widget estimatePanel()=>FutureBuilder<Map<String,dynamic>>(future:estimate,builder:(context,snapshot){
    final data=snapshot.data??{};
    final groups=(data['trades'] as List? ?? const []).map((v)=>Map<String,dynamic>.from(v as Map)).toList();
    final names=groups.map((v)=>v['trade'].toString()).toSet();
    final extra=trades.where((v)=>v!='전체'&&!names.contains(v)).toList();
    Widget chip(String name,String label)=>ChoiceChip(
      label:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13)),
      selected:trade==name,showCheckmark:false,labelPadding:const EdgeInsets.symmetric(horizontal:2),
      padding:const EdgeInsets.symmetric(horizontal:3),visualDensity:VisualDensity.compact,
      materialTapTargetSize:MaterialTapTargetSize.shrinkWrap,
      onSelected:busy?null:(_)=>selectTrade(name));
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        const Expanded(child:Text('견적 연동 공정',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
        OutlinedButton(style:_compact,onPressed:busy?null:refreshEstimate,child:const Text('견적 새로고침')),
      ]),
      if(snapshot.connectionState!=ConnectionState.done)const LinearProgressIndicator()
      else if(snapshot.hasError)const Text('계약 견적 조회 실패 · 새로고침을 눌러 주세요.')
      else if(groups.isEmpty)const Text('연결된 계약 견적에 포함된 공정이 없습니다.')
      else ...[
        Text(data['source']=='snapshot'?'확정 계약 견적 기준':'연결된 계약 견적 기준 · 확정 스냅샷 없음',
          style:const TextStyle(fontSize:12,color:Color(0xff66736F))),
        const SizedBox(height:3),
        Wrap(spacing:4,runSpacing:3,children:[chip('전체','전체'),
          for(final group in groups)chip(group['trade'].toString(),tradeLabel(group['trade'].toString()))]),
      ],
      TextButton(style:_compact,onPressed:()=>setState(()=>showExtra=!showExtra),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          Icon(showExtra?Icons.expand_less:Icons.expand_more,size:16),
          const Text('기존 사진 공종 / 추가 공정'),
        ])),
      if(showExtra||groups.isEmpty)Wrap(spacing:4,runSpacing:3,children:[
        if(groups.isEmpty)chip('전체','전체'),
        for(final name in extra)chip(name,tradeLabel(name)),
        if(trade!='전체'&&!names.contains(trade)&&!extra.contains(trade))chip(trade,tradeLabel(trade)),
      ]),
      if(!showExtra&&groups.isNotEmpty&&trade!='전체'&&!names.contains(trade))chip(trade,tradeLabel(trade)),
    ]);
  });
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
      return InkWell(onTap:()=>showDialog<void>(context:context,builder:(ctx)=>Dialog(child:SizedBox(width:900,height:650,child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),Expanded(child:InteractiveViewer(child:Image.network(url,fit:BoxFit.contain)))])))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Expanded(child:Image.network(url,fit:BoxFit.cover,cacheWidth:480,errorBuilder:(c,e,s)=>const Icon(Icons.broken_image_outlined))),Padding(padding:const EdgeInsets.all(3),child:Text('${row['trade']} · ${row['created_at'].toString().split('T').first}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11))) ]));
    });
  }
  Widget photoPanel()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[
      const Expanded(child:Text('현장 사진',style:TextStyle(fontSize:15,fontWeight:FontWeight.bold))),
      IconButton(tooltip:'사진 새로고침',onPressed:busy?null:load,icon:const Icon(Icons.refresh,size:18),
        constraints:const BoxConstraints.tightFor(width:30,height:30),padding:EdgeInsets.zero,visualDensity:VisualDensity.compact),
      FilledButton.icon(style:_compact,onPressed:busy||trade=='전체'?null:upload,
        icon:const Icon(Icons.upload,size:16),label:Text(busy?'등록 중':'사진 등록')),
    ]),
    if(trade=='전체')const Text('사진을 등록하려면 공종을 선택하세요.',style:TextStyle(fontSize:12)),
    const SizedBox(height:4),
    if(loading)const LinearProgressIndicator()
    else if(error.isNotEmpty)Text(error,style:const TextStyle(fontSize:13))
    else if(rows.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('등록된 사진이 없습니다.',style:TextStyle(fontSize:13)))
    else SizedBox(height:232,child:GridView.builder(primary:false,padding:EdgeInsets.zero,
      gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:144,mainAxisExtent:106,crossAxisSpacing:6,mainAxisSpacing:6),
      itemCount:rows.length,itemBuilder:(context,i)=>photo(rows[i]))),
    if(page>0||rows.length>=48)Row(mainAxisAlignment:MainAxisAlignment.end,children:[
      IconButton(onPressed:busy||loading||page==0?null:(){page--;load();},icon:const Icon(Icons.chevron_left,size:18),constraints:const BoxConstraints.tightFor(width:28,height:28),padding:EdgeInsets.zero),
      Text('${page+1}',style:const TextStyle(fontSize:12)),
      IconButton(onPressed:busy||loading||rows.length<48?null:(){page++;load();},icon:const Icon(Icons.chevron_right,size:18),constraints:const BoxConstraints.tightFor(width:28,height:28),padding:EdgeInsets.zero),
    ])
  ]);

  @override Widget build(BuildContext context)=>Material(
    color:Colors.white,shape:RoundedRectangleBorder(side:const BorderSide(color:Color(0xffDDE5E3)),borderRadius:BorderRadius.circular(6)),
    child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      estimatePanel(),
      const Divider(height:10),
      Text('선택 공정: ${tradeLabel(trade)}',style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600,color:Color(0xff285B51))),
      const SizedBox(height:4),
      LayoutBuilder(builder:(context,constraints){
        if(constraints.maxWidth>=680){
          return Row(key:const ValueKey('site-wide-layout'),crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(flex:4,child:memoPanel()),
            const SizedBox(width:8),
            Container(width:1,height:32,color:const Color(0xffDDE5E3)),
            const SizedBox(width:8),
            Expanded(flex:5,child:photoPanel()),
          ]);
        }
        return Column(key:const ValueKey('site-narrow-layout'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          memoPanel(),const Divider(height:10),photoPanel(),
        ]);
      }),
    ])));
}
