import 'package:flutter/material.dart';
import 'material_product_picker.dart';
import 'material_proposal_dialog.dart';
import 'estimate_material_analysis_dialog.dart';
import '../../../service/estimate_material_analyzer.dart';
import '../../../service/project_material_repository.dart';
import 'dart:convert';
import '../../../service/material_repository.dart';

class MaterialDraft {
  int revision = 0;
  bool loaded = false;
  String savedSnapshot = '';
  String category = '중문';
  final scopes=<Map<String,String>>[];
  final excludedSlots=<String>{};
  final rows = <Map<String,String>>[];
  static const defaultRooms=['현관','거실','주방','안방','방1','방2','방3','복도','거실 욕실','안방 욕실','베란다'];
  final rooms = <String>[];
}

class ProjectMaterialTab extends StatefulWidget {
  final MaterialDraft draft;
  final String projectId;
  final String projectName;
  final ProjectMaterialRepository? repository;
  final Future<List<String>> Function()? categoryLoader;
  final Future<EstimateSpaceSource> Function(String)? estimateSourceLoader;
  final Future<List<Map<String,String>>?> Function(
      BuildContext, String, List<String>)? analysisLoader;
  const ProjectMaterialTab({super.key, required this.draft, this.projectId = '',
    this.projectName = '', this.repository, this.categoryLoader, this.analysisLoader, this.estimateSourceLoader});
  @override
  State<ProjectMaterialTab> createState() => _ProjectMaterialTabState();
}

class _ProjectMaterialTabState extends State<ProjectMaterialTab> {
  final categories = ['중문','바닥재','도배지','필름','가구','타일','거실 욕실','안방 욕실','기타','조명'];
  @override
  void initState(){super.initState();loadCategories();if(!widget.draft.loaded) loadSaved();}
  late final _repository = widget.repository ?? ProjectMaterialRepository();
  bool busy = false;
  String? loadError;
  String? estimateHint;
  String get snapshot => jsonEncode([rows, rooms, scopes, widget.draft.excludedSlots.toList()..sort()]);
  bool get dirty => widget.draft.loaded && snapshot != widget.draft.savedSnapshot;
  Future<void> loadSaved() async {
    setState((){busy=true;loadError=null;});
    try {
      final data=await _repository.load(widget.projectId);
      final revision=(data['revision'] as num).toInt();
      final loadedRows=(data['rows'] as List).map((r)=>Map<String,String>.from(r as Map)).toList();
      final loadedRooms=List<String>.from(data['rooms'] as List);
      final loadedScopes=(data['material_scopes'] as List? ?? const [])
          .map((s)=>Map<String,String>.from(s as Map)).toList();
      final loadedExcluded=List<String>.from(data['excluded_slots'] as List? ?? const []);
      if(!mounted)return;
      setState((){
        rows..clear()..addAll(loadedRows);
        scopes..clear()..addAll(loadedScopes);
        widget.draft.excludedSlots..clear()..addAll(loadedExcluded);
        rooms..clear()..addAll(loadedRooms.expand((r)=>r=='거실·주방'?['거실','주방']:[r]).toSet());
        widget.draft.revision=revision;
        widget.draft.loaded=true;
        widget.draft.savedSnapshot=snapshot;
      });
      // First visit only: derive an unsaved draft from the contract. Saved plans are authoritative.
      if(revision==0&&widget.analysisLoader==null){
        try{
          final source=await (widget.estimateSourceLoader??loadEstimateSpaceSource)(widget.projectId);
          if(!mounted)return;
          setState((){
            applyPlan(EstimateMaterialAnalyzer.automaticPlan(source.scopes));
            estimateHint=source.testMode?'테스트 견적 기준 · 실제 공간 확인 필요':'견적에 명시된 공간을 구성했습니다. 미확정 공간은 견적 공간 분석에서 확인하세요.';
          });
        }catch(_){if(mounted)setState(()=>estimateHint='계약 견적을 확인할 수 없습니다. 견적 공간 분석 또는 공간 추가를 이용하세요.');}
      }
    } catch(e){if(mounted)setState(()=>loadError='저장 내역을 불러오지 못했습니다.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> save() async {
    if(busy||!dirty)return;
    if(rows.any((r)=>(r['id']??'').isEmpty)){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('테스트 제품은 저장할 수 없습니다.')));
      return;
    }
    final draft=widget.draft;
    final captured=snapshot;
    setState(()=>busy=true);
    try{
      final revision=await _repository.save(widget.projectId,draft.revision,
          rows.map((r)=>Map<String,String>.from(r)).toList(),List<String>.from(rooms),
          scopes: scopes.map((s)=>Map<String,String>.from(s)).toList(),
          excludedSlots: draft.excludedSlots.toList()..sort());
      draft.revision=revision;
      draft.savedSnapshot=captured;
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('마감재 저장 완료')));
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().contains('revision conflict')?'다른 직원이 수정했습니다. 입력 내용을 확인한 후 프로젝트를 다시 열어주세요.':'저장 실패 · 입력 내용은 유지됩니다.')));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> loadCategories() async {
    try{final names=await (widget.categoryLoader?.call() ?? MaterialRepository().categories());if(mounted)setState((){for(final n in names.map(materialCategory)){if(!categories.contains(n)&&n!='욕실')categories.add(n);}});}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('추가 카테고리를 불러오지 못했습니다.')));}
  }
  bool spaceMode=true;
  String selectedRoom='현관';
  List<Map<String,String>> get scopes=>widget.draft.scopes;
  Set<String> get protectedRooms=>rows.map((r)=>r['공간']).whereType<String>()
    .where((r)=>r.isNotEmpty&&r!='미지정'&&rooms.contains(r)).toSet();
  void applyPlan(MaterialSpacePlan plan){
    final retained=<String>{...plan.rooms,...protectedRooms};
    rooms..clear()..addAll(retained);
    scopes.removeWhere((s)=>!retained.contains(s['공간']));
    final seen=scopes.map(slotKey).toSet();
    for(final item in plan.slots){
      if(!retained.contains(item['공간']))continue;
      final parts=item['부위']=='벽·천장'?['벽','천장']:[item['부위']??''];
      for(final part in parts){
        if(part.isEmpty)continue;
        final slot={...item,'category':materialCategory(item['category']??''),'부위':part};
        if(seen.add(slotKey(slot)))scopes.add(slot);
      }
    }
    if(!rooms.contains(selectedRoom)&&rooms.isNotEmpty)selectedRoom=rooms.first;
    spaceMode=true;
  }
  Future<void> analyze() async{
    MaterialSpacePlan? result;
    if(widget.analysisLoader!=null){
      final items=await widget.analysisLoader!(context,widget.projectId,List<String>.from(rooms));
      if(items!=null)result=MaterialSpacePlan({...rooms,...items.map((s)=>s['공간']).whereType<String>()}.toList(),items);
    }else{
      result=await showEstimateMaterialAnalysis(context,widget.projectId,List<String>.from(rooms),
        protectedRooms:protectedRooms,
        previousScopeRooms:{...scopes.map((s)=>s['공간']).whereType<String>(),...rooms.where((r)=>!MaterialDraft.defaultRooms.contains(r))},
        sourceLoader:widget.estimateSourceLoader);
    }
    if(!mounted||result==null)return;
    final plan=result;
    setState((){applyPlan(plan);estimateHint=null;});
  }
  // Notes belong to the selected space/part, not the catalog product.
  Map<String,String> workNotes(Map<String,String> row) => {
    for(final field in ['작업내용','특이사항','시공 특이사항'])
      if(row.containsKey(field)) field:row[field]!,
  };
  Future<void> selectSlot(Map<String,String> slot) async {
    if(rows.where((r)=>slotKey(r)==slotKey(slot)).length>1){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('기존 선정 항목이 여러 개입니다. 자재별 보기에서 개별 항목을 확인해 주세요.')));
      return;
    }
    final product=await pickMaterial(context,materialCategory(slot['category']!));
    if(!mounted||product==null)return;
    setState((){
      final previous=rows.where((r)=>slotKey(r)==slotKey(slot)).toList();
      rows.removeWhere((r)=>slotKey(r)==slotKey(slot));
      rows.add({...product,...slot,if(previous.isNotEmpty) 'category':previous.first['category']!,if(previous.isNotEmpty) ...workNotes(previous.first),'적용 위치':"${slot['공간']} · ${slot['부위']}"});
      if(!rooms.contains(slot['공간']))rooms.add(slot['공간']!);
    });
  }
  Future<void> editWorkMemo(Map<String,String> row) async {
    var work=row['작업내용']??'';
    var note=row['특이사항']??'';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text("${row['공간']??'미지정'} · ${row['category']??''} 작업 메모"),
      content:SizedBox(width:440,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(initialValue:work,maxLength:1000,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'작업 내용',hintText:'예: 창틀 전체, 방문 및 문틀'),onChanged:(v)=>work=v),
        TextFormField(initialValue:note,maxLength:1000,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'특이사항'),onChanged:(v)=>note=v),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('적용'))],
    ));
    if(!mounted||ok!=true||!rows.contains(row))return;
    setState((){row['작업내용']=work.trim();row['특이사항']=note.trim();});
  }
  String slotKey(Map<String,String> s)=>jsonEncode([s['공간'],materialCategory(s['category']??''),s['부위']]);
  bool isExcluded(Map<String,String> s)=>widget.draft.excludedSlots.contains(slotKey(s))||
    (materialCategory(s['category']??'')=='가구'&&['주방','주방가구','신발장','붙박이장'].any((c)=>widget.draft.excludedSlots.contains(jsonEncode([s['공간'],c,s['부위']]))));
  List<Map<String,String>> defaultSlots(String room){
    final List<(String,String)> parts;
    if(room=='현관') {
      parts=[('중문','중문'),('가구','신발장'),('타일','바닥'),('조명','천장')];
    } else if(room.contains('욕실')) {
      parts=[('타일','벽'),('타일','바닥'),(room,'양변기'),(room,'세면대'),(room,'세면대수전'),(room,'샤워기 수전'),(room,'거울'),(room,'수납장'),('조명','천장')];
    } else if(room=='베란다') {
      parts=[('타일','바닥'),('조명','천장')];
    } else {
      parts=[('도배지','벽'),('도배지','천장'),('바닥재','바닥'),('필름','적용 부위'),('조명','천장'),if(room=='주방') ...[('타일','벽'),('가구','싱크대'),('가구','후드')]];
    }
    return [for(final p in parts) {'공간':room,'category':p.$1,'부위':p.$2}];
  }
  Future<void> addSlot(String room) async {
    var cat=categories.first;
    var part='';
    final result=await showDialog<Map<String,String>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:Text('$room 마감재 추가'),
      content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButton<String>(isExpanded:true,value:cat,items:[for(final c in categories) DropdownMenuItem(value:c,child:Text(c))],onChanged:(v)=>refresh(()=>cat=v!)),
        TextField(maxLength:60,decoration:const InputDecoration(labelText:'시공 부위'),onChanged:(v)=>refresh(()=>part=v.trim())),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),FilledButton(onPressed:part.isEmpty?null:()=>Navigator.pop(ctx,{'공간':room,'category':cat,'부위':part}),child:const Text('추가'))],
    )));
    if(!mounted||result==null)return;
    setState((){widget.draft.excludedSlots.removeWhere((key)=>key==slotKey(result)||['주방','주방가구','신발장','붙박이장'].any((c)=>materialCategory(result['category']??'')=='가구'&&key==jsonEncode([result['공간'],c,result['부위']])));if(!scopes.any((s)=>slotKey(s)==slotKey(result)))scopes.add(result);});
  }
  List<Map<String,String>> activeSlots(String room) =>
    <String,Map<String,String>>{if(rooms.contains(room)) for(final s in defaultSlots(room)) slotKey(s):s,for(final s in scopes.where((s)=>s['공간']==room)) slotKey(s):s}.values.where((s)=>!isExcluded(s)).toList();
  Widget progressSummary(String label,List<Map<String,String>> slots){
    final selected=rows.where((r)=>(r['id']??'').isNotEmpty).map(slotKey).toSet();
    final count=slots.where((s)=>selected.contains(slotKey(s))).length;
    final total=slots.length;
    final ratio=total==0?0.0:count/total;
    return Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(label,style:const TextStyle(fontWeight:FontWeight.w600))),Text(total==0?'대상 없음':'$count/$total 선정 · ${total-count} 미선정 · ${(ratio*100).round()}%')]),
      const SizedBox(height:6),
      LinearProgressIndicator(value:ratio,color:teal,backgroundColor:const Color(0xffEAF0EE)),
    ]));
  }
  Widget spaceView(){
    final names=<String>{...rooms,if(rows.any((r)=>!rooms.contains(r['공간'])))'미지정'}.toList();
    final room=names.contains(selectedRoom)?selectedRoom:(names.isEmpty?'':names.first);
    final slots=activeSlots(room);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[const Expanded(child:Text('공간 구성',style:TextStyle(fontWeight:FontWeight.bold))),TextButton(onPressed:addRoom,child:const Text('+ 공간 추가')),TextButton(onPressed:manageRooms,child:const Text('공간 편집'))]),
      if(rooms.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('견적 공간 분석을 실행하여 필요한 공간과 선정 항목을 구성하세요.')),
      progressSummary('전체 마감재 선정 현황',rooms.expand(activeSlots).toList()),
      Wrap(spacing:6,runSpacing:6,children:[for(final n in names) OutlinedButton(style:OutlinedButton.styleFrom(backgroundColor:n==room?const Color(0xffEAF0EE):Colors.white),onPressed:()=>setState(()=>selectedRoom=n),child:Text(n))]),
      const Divider(height:24),
      if(room.isNotEmpty)Row(children:[Expanded(child:Text(room,style:const TextStyle(fontWeight:FontWeight.bold))),if(rooms.contains(room)&&!rows.any((r)=>r['공간']==room))TextButton(onPressed:()=>renameRoom(room),child:const Text('공간명 변경')),if(rooms.contains(room))TextButton(onPressed:()=>addSlot(room),child:const Text('+ 마감재 추가'))]),
      if(rooms.contains(room))progressSummary('공간별 선정 현황',slots),
      for(final slot in slots) Builder(builder:(context){
        final matches=rows.where((r)=>slotKey(r)==slotKey(slot));
        return ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text("${materialCategory(slot['category']??'')} · ${slot['부위']}"),subtitle:Text(matches.isEmpty?'미선정':[matches.first['품목']??'선정 완료',if((matches.first['작업내용']??'').isNotEmpty) '작업: ${matches.first['작업내용']}',if((matches.first['특이사항']??'').isNotEmpty) '특이사항: ${matches.first['특이사항']}'].join('\n')),trailing:Row(mainAxisSize:MainAxisSize.min,children:[if(matches.isNotEmpty) TextButton(onPressed:()=>editWorkMemo(matches.first),child:const Text('작업 메모')),OutlinedButton(onPressed:()=>selectSlot(slot),child:Text(matches.isEmpty?'제품 선택':'변경')),TextButton(onPressed:matches.isNotEmpty?null:()=>setState(()=>widget.draft.excludedSlots.add(slotKey(slot))),child:const Text('제외'))]));
      }),
      for(final r in rows.where((r)=>(rooms.contains(r['공간'])?r['공간']:'미지정')==room && !slots.any((s)=>slotKey(s)==slotKey(r))))
        ListTile(dense:true,title:Text(r['품목']??''),subtitle:Text([materialCategory(r['category']??''),if((r['작업내용']??'').isNotEmpty) r['작업내용']!,if((r['특이사항']??'').isNotEmpty) r['특이사항']!].join('\n')),trailing:TextButton(onPressed:()=>editWorkMemo(r),child:const Text('작업 메모'))),
      if(rooms.contains(room))const Text('선정 제품, 공간 구성, 추가·제외 및 분석 항목은 저장 버튼으로 함께 저장됩니다.',style:TextStyle(fontSize:12)),
    ]);
  }
  static const teal = Color(0xff285B51);
  String get category => materialCategory(widget.draft.category);
  set category(String value) => widget.draft.category = value;
  List<Map<String,String>> get rows => widget.draft.rows;
  List<String> get rooms => widget.draft.rooms;
  bool get structured => category == '도배지' || category == '바닥재' || category == '타일';
  List<String> get tileRooms=>rooms.where((r)=>r.contains('욕실')||r=='베란다'||r=='현관'||r=='주방'||r=='발코니').toList();
  List<String> get applicableRooms => category=='타일'?tileRooms:rooms;
  Future<void> manageRooms() async {
    final choices=<String>{...MaterialDraft.defaultRooms,...rooms,...scopes.map((s)=>s['공간']!),...rows.map((r)=>r['공간']).whereType<String>()};
    final active=rooms.toSet();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:const Text('공간 포함 / 제외'),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const Text('선정 제품이 있는 공간은 제품 보호를 위해 제외할 수 없습니다.'),
        for(final room in choices) CheckboxListTile(title:Text(room),value:active.contains(room),onChanged:rows.any((r)=>r['공간']==room)?null:(v)=>refresh((){if(v==true){active.add(room);}else{active.remove(room);}})),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('적용'))],
    )));
    if(!mounted||ok!=true)return;
    setState((){rooms..clear()..addAll(choices.where(active.contains));scopes.removeWhere((s)=>!rooms.contains(s['공간']));});
  }
  Future<void> renameRoom(String room) async{
    if(rows.any((r)=>r['공간']==room))return;
    var name=room;
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('공간명 변경'),
      content:TextFormField(initialValue:room,maxLength:30,onChanged:(v)=>name=v.trim()),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,name),child:const Text('변경'))]));
    if(!mounted||value==null||value.isEmpty||value==room||value=='미지정')return;
    if(rooms.contains(value)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('이미 등록된 공간입니다.')));return;}
    setState((){
      final index=rooms.indexOf(room);
      if(index<0)return;
      rooms[index]=value;
      for(final slot in scopes.where((s)=>s['공간']==room)){slot['공간']=value;}
      final keys=widget.draft.excludedSlots.toList();
      for(final key in keys){
        try{
          final decoded=jsonDecode(key);
          if(decoded is List&&decoded.length==3&&decoded.first==room){
            widget.draft.excludedSlots.remove(key);
            widget.draft.excludedSlots.add(jsonEncode([value,decoded[1],decoded[2]]));
          }
        }catch(_){}
      }
      if(selectedRoom==room)selectedRoom=value;
    });
  }
  Future<void> addRoom() async {
    String name = '';
    final result = await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('공간 추가'),content:TextField(autofocus:true,maxLength:30,onChanged:(v)=>name=v.trim()),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,name),child:const Text('추가'))]));
    if(!mounted || result==null || result.isEmpty) return;
    if(rooms.contains(result)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('이미 등록된 공간입니다.')));return;}
    setState(()=>rooms.add(result));
  }
  Future<void> assign(Map<String,String> product, [Map<String,String>? old]) async {
    final parts = category=='도배지'?['벽','천장']:category=='타일'?['벽','바닥']:['바닥'];
    final selected = <String>{if(old!=null && applicableRooms.contains(old['공간'])) old['공간']!};
    final surfaces = <String>{old?['부위']??parts.first};
    final result = await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:Text('${product['품목']} 적용 공간',style:const TextStyle(fontSize:16)),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        TextButton(onPressed:()=>refresh((){if(selected.length==applicableRooms.length){selected.clear();}else{selected.addAll(applicableRooms);}}),child:const Text('전체 선택 / 해제')),
        Wrap(children:[for(final room in applicableRooms) SizedBox(width:190,child:CheckboxListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(room),value:selected.contains(room),onChanged:(v)=>refresh((){if(v==true){selected.add(room);}else{selected.remove(room);}})))]),
        const Divider(),
        Wrap(children:[for(final part in parts) SizedBox(width:130,child:CheckboxListTile(dense:true,title:Text(part),value:surfaces.contains(part),onChanged:(v)=>refresh((){if(v==true){surfaces.add(part);}else{surfaces.remove(part);}})))]),
        const Text('이미 선정된 공간·부위는 확인 후 교체합니다.',style:TextStyle(fontSize:12)),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),FilledButton(onPressed:selected.isEmpty||surfaces.isEmpty?null:()=>Navigator.pop(ctx,true),child:const Text('적용'))])));
    if(!mounted || result!=true)return;
    if(category=='타일' && selected.contains('주방') && surfaces.contains('바닥')){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('주방은 벽 타일만 적용할 수 있습니다.')));return;}
    final conflicts=rows.where((r)=>r!=old&&r['category']==category&&selected.contains(r['공간'])&&surfaces.contains(r['부위'])).toList();
    if(conflicts.isNotEmpty){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('기존 제품 교체'),content:Text('${conflicts.length}개 기존 선정 항목을 교체하시겠습니까?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('교체'))]));
      if(!mounted||ok!=true)return;
    }
    setState((){
      final previousBySlot = {
        for(final row in rows.where((r)=>r==old||conflicts.contains(r)))
          slotKey(row):row,
      };
      rows.removeWhere((r)=>r==old||conflicts.contains(r));
      for(final room in selected){
        for(final part in surfaces){
          final slot={'category':category,'공간':room,'부위':part};
          final previous=previousBySlot[slotKey(slot)];
          final selection={...product};
          if(previous!=null){
            for(final field in ['작업내용','특이사항','시공 특이사항']){
              selection.remove(field);
            }
            selection.addAll(workNotes(previous));
          }
          rows.add({...selection,...slot,'적용 위치':'$room · $part'});
        }
      }
    });
  }

  Future<void> edit([Map<String,String>? old]) async {
    if (old == null) {
      final product = await pickMaterial(context, category);
      if (!mounted || product == null) return;
      if(structured){await assign(product);return;}
      setState(() => rows.add({...product,'category':category}));
      return;
    }
    final fields = structured ? ['시공 특이사항'] : ['적용 위치','시공 특이사항'];
    final values = {...old};
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String,String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text('$category 자재 수정', style: const TextStyle(fontSize:16)),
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
          FilledButton(onPressed:(){if(form.currentState!.validate()) Navigator.pop(ctx, {...values,'category':old['category']??category});},child:const Text('적용')),
        ],
      ),
    );
    if (!mounted || result == null) return;
    setState(() { rows[rows.indexOf(old)]=result; });
  }

  void preview() {
    final requiredSlots = rooms.expand(activeSlots).toList();
    showDialog<void>(context:context,builder:(_)=>MaterialProposalDialog(
      projectName: widget.projectName,
      revision: widget.draft.revision,
      dirty: dirty,
      rooms: List<String>.from(rooms),
      slots: requiredSlots.map((s)=>Map<String,String>.from(s)).toList(),
      rows: rows.map((r)=>Map<String,String>.from(r)).toList(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if(busy)return const Center(child:CircularProgressIndicator());
    if(loadError!=null)return Column(children:[Text(loadError!),TextButton(onPressed:loadSaved,child:const Text('다시 시도'))]);
    final visible = rows.where((r)=>materialCategory(r['category']??'')==category).toList();
    return Container(
      padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(6),border:Border.all(color:const Color(0xffDDE5E3))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          const Expanded(child:Text('마감재 관리',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
          OutlinedButton(onPressed:widget.projectId.isEmpty?null:analyze,child:const Text('견적 공간 분석')),
          const SizedBox(width:8),
          FilledButton(onPressed:dirty?save:null,child:const Text('저장')),
          const SizedBox(width:8),
          OutlinedButton(onPressed:rows.isEmpty&&rooms.expand(activeSlots).isEmpty?null:preview,child:const Text('제안서 미리보기')),
          const SizedBox(width:8),
          if(!spaceMode) FilledButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add,size:16),label:const Text('제품 검색 / 추가'),style:FilledButton.styleFrom(backgroundColor:teal)),
        ]),
        const SizedBox(height:8),
        Text(dirty?'미저장 변경 사항이 있습니다. 저장 후 화면을 이동하세요.':'저장된 마감재 내역',style:TextStyle(fontSize:13,color:dirty?Colors.brown:teal)),
        if(estimateHint!=null)Padding(padding:const EdgeInsets.only(top:4),child:Text(estimateHint!,style:const TextStyle(fontSize:12))),
        const SizedBox(height:12),
        Wrap(spacing:8,children:[OutlinedButton(onPressed:()=>setState(()=>spaceMode=true),child:const Text('공간별 보기')),OutlinedButton(onPressed:()=>setState(()=>spaceMode=false),child:const Text('자재별 보기'))]),
        const SizedBox(height:12),
        if(spaceMode) spaceView() else ...[
        Wrap(spacing:6,runSpacing:6,children:[for(final c in categories) OutlinedButton(
          style:OutlinedButton.styleFrom(backgroundColor:c==category?const Color(0xffEAF0EE):Colors.white,foregroundColor:teal,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6))),
          onPressed:()=>{if(category!=c) setState(()=>category=c)},child:Text(c))]),
        const SizedBox(height:12),
        if(category=='타일') ...[
          const Text('타일 적용 공간',style:TextStyle(fontWeight:FontWeight.bold)),
          const SizedBox(height:6),
          Wrap(spacing:6,runSpacing:4,children:[for(final room in tileRooms) Chip(label:Text(room),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)))]),
        ] else ...[
        Row(children:[const Expanded(child:Text('공간 구성',style:TextStyle(fontWeight:FontWeight.bold))),TextButton(onPressed:addRoom,child:const Text('+ 공간 추가'))]),
        Wrap(spacing:6,runSpacing:4,children:[for(final room in rooms) InputChip(label:Text(room),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),onDeleted:rows.any((r)=>r['공간']==room)?null:()=>setState((){rooms.remove(room);scopes.removeWhere((s)=>s['공간']==room);}))]),
        const SizedBox(height:12),
        ],
        const Divider(height:24),
        Text('전체 선정: ${rows.length}개 · 도배 벽: ${rooms.where((room)=>rows.any((r)=>r['category']=='도배지'&&r['공간']==room&&r['부위']=='벽')).length}/${rooms.length} 공간 · 바닥: ${rooms.where((room)=>rows.any((r)=>r['category']=='바닥재'&&r['공간']==room&&r['부위']=='바닥')).length}/${rooms.length} 공간',style:const TextStyle(fontSize:13)),
        const SizedBox(height:8),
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
                if(structured) TextButton(onPressed:()=>assign(r,r),child:const Text('공간 변경')),
                TextButton(onPressed:()=>edit(r),child:const Text('수정')),
                TextButton(onPressed:()=>setState(()=>rows.remove(r)),child:const Text('제외')),
              ]),
            ]),
          )),
        ])),
        ],
      ]),
    );
  }
}
