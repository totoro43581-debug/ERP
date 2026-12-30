import 'package:flutter/material.dart';
import '../../../service/erp_store.dart';
import '../../../service/estimate_material_analyzer.dart';
import '../../../service/trade_catalog.dart';

class EstimateSpaceSource {
  final List<MaterialScope> scopes;
  final bool testMode;
  const EstimateSpaceSource(this.scopes,{this.testMode=false});
}

/// Use the immutable contract snapshot first, then only an exactly linked
/// contract estimate. Never choose another customer's or latest draft estimate.
Future<EstimateSpaceSource> loadEstimateSpaceSource(String projectId) async{
  final project=(await ErpStore.instance.collection('receptions').doc(projectId).get()).data();
  if(project==null||project['isDeleted']==true)throw StateError('프로젝트 정보를 확인하세요.');
  final id=(project['contractEstimate']??'').toString().trim();
  final snapshot=project['contractEstimateSnapshot'];
  Map? estimate;
  var testMode=false;
  if(id.isNotEmpty&&snapshot is Map&&snapshot['estimateId']?.toString()==id&&snapshot['estimate'] is Map){
    estimate=snapshot['estimate'] as Map;
  }
  if(estimate==null&&id.isNotEmpty){
    final linked=(await ErpStore.instance.collection('estimates').doc(id).get()).data();
    if(linked!=null&&linked['receptionId']?.toString()==projectId&&linked['isDeleted']!=true&&linked['isTestEstimate']!=true){
      estimate=linked;
    }
  }
  // Preserve the previously approved isolated test fixture, never override a real contract.
  if(estimate==null&&projectId=='008f9d92-a801-4e73-9687-5ea9d6a6e2a1'){
    final test=(await ErpStore.instance.collection('estimates').doc('729e2e8c-3f37-4d67-9125-43012f4d6e98').get()).data();
    if(test!=null&&test['isTestEstimate']==true&&test['isDeleted']!=true&&test['receptionId']==projectId){
      estimate=test;testMode=true;
    }
  }
  if(estimate==null)throw StateError('연결된 계약 견적서가 없습니다. 계약 정보를 확인하세요.');
  final raw=estimate['estimateLines'];
  if(raw is! List||raw.any((v)=>v is! Map))throw StateError('계약 견적 항목을 확인할 수 없습니다.');
  await TradeCatalog.load();
  return EstimateSpaceSource(EstimateMaterialAnalyzer.analyze(raw.map((v)=>Map<String,dynamic>.from(v as Map)),rules:TradeCatalog.itemRules),testMode:testMode);
}

Future<MaterialSpacePlan?> showEstimateMaterialAnalysis(BuildContext context,String projectId,List<String> rooms,{
  Set<String> protectedRooms=const {},
  Set<String> previousScopeRooms=const {},
  Future<EstimateSpaceSource> Function(String)? sourceLoader,
}) async{
  try{
    final source=await (sourceLoader??loadEstimateSpaceSource)(projectId);
    if(!context.mounted)return null;
    return await showDialog<MaterialSpacePlan>(context:context,builder:(_)=>_ScopeDialog(
      scopes:source.scopes,rooms:rooms,protectedRooms:protectedRooms,previousScopeRooms:previousScopeRooms,testMode:source.testMode));
  }catch(e){
    if(context.mounted)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('견적 공간 분석'),
      content:Text(e is StateError?e.message.toString():'계약 견적서를 불러오지 못했습니다.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))]));
    return null;
  }
}

class _ScopeDialog extends StatefulWidget {
  final List<MaterialScope> scopes;
  final List<String> rooms;
  final Set<String> protectedRooms,previousScopeRooms;
  final bool testMode;
  const _ScopeDialog({required this.scopes,required this.rooms,required this.protectedRooms,required this.previousScopeRooms,required this.testMode});
  @override State<_ScopeDialog> createState()=>_ScopeDialogState();
}
class _ScopeDialogState extends State<_ScopeDialog>{
  late final groups=EstimateMaterialAnalyzer.grouped(widget.scopes);
  late final scopes=groups.map((g)=>g.first).toList();
  late final inferred=EstimateMaterialAnalyzer.suggestedRooms(widget.scopes).toSet();
  late final rooms=<String>{...inferred,...widget.rooms,...widget.protectedRooms};
  late final active=<String>{...inferred,...widget.protectedRooms,...widget.previousScopeRooms.where(rooms.contains)};
  late final selected=scopes.map((s)=>s.spaces.toSet()).toList();
  final confirmed=<int>{};
  final touched=<int>{};
  bool showAutomatic=false;
  Future<void> addRoom() async{
    var name='';
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('공간 추가'),
      content:TextField(maxLength:30,autofocus:true,onChanged:(v)=>name=v.trim()),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,name),child:const Text('추가'))]));
    if(!mounted||value==null||value.isEmpty||value=='미지정')return;
    setState((){rooms.add(value);active.add(value);});
  }
  List<String> allowed(MaterialScope s){
    if(s.spaces.isNotEmpty&&s.status==MaterialScopeStatus.suggested)return s.spaces.where(active.contains).toList();
    if(s.category=='도배지'||s.category=='바닥재')return active.where((r)=>!r.contains('욕실')&&r!='베란다').toList();
    return active.toList();
  }
  @override Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.testMode?'견적 공간 분석 · 9차 더미':'견적 공간 분석 · 검토'),
    content:SizedBox(width:680,height:500,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Expanded(child:Text('프로젝트 공간 구성',style:TextStyle(fontWeight:FontWeight.w600))),
        TextButton(onPressed:addRoom,child:const Text('+ 공간 추가'))]),
      const Text('견적에 명시된 공간과 기존 선정·분석 공간을 우선 선택합니다. 나머지 공간은 확인 후 포함하거나 추가하세요.',style:TextStyle(fontSize:12)),
      ConstrainedBox(constraints:const BoxConstraints(maxHeight:100),child:SingleChildScrollView(child:Wrap(spacing:4,runSpacing:3,children:[
        for(final room in rooms)FilterChip(label:Text(room),selected:active.contains(room),
          onSelected:widget.protectedRooms.contains(room)?null:(v)=>setState((){if(v){active.add(room);}else{active.remove(room);}})),
      ]))),
      const Divider(height:12),
      Text('선정 항목 ${scopes.length}개 · 확인 필요 ${scopes.where((s)=>s.status==MaterialScopeStatus.review).length}개',style:const TextStyle(fontSize:13)),
      CheckboxListTile(dense:true,contentPadding:EdgeInsets.zero,title:const Text('자동 지정 항목도 표시'),value:showAutomatic,onChanged:(v)=>setState(()=>showAutomatic=v??false)),
      const Text('선정 제품이 있는 공간은 제외할 수 없습니다. 미지정 항목은 추후 확인하세요.',style:TextStyle(fontSize:12)),
      Expanded(child:ListView.builder(itemCount:scopes.length,itemBuilder:(context,i){
        final s=scopes[i];
        if(!showAutomatic&&s.status==MaterialScopeStatus.suggested)return const SizedBox.shrink();
        return Padding(padding:const EdgeInsets.only(bottom:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(s.category.isEmpty?'공간만 지정 · ${s.name}':'${s.category} · ${s.part}',style:const TextStyle(fontWeight:FontWeight.bold)),
          Text((confirmed.contains(i)||touched.contains(i))?'선택 확인':s.status==MaterialScopeStatus.suggested?'자동 제안':'공간 확인 필요',style:const TextStyle(fontSize:12)),
          Wrap(spacing:4,runSpacing:3,children:[
            for(final room in allowed(s))FilterChip(label:Text(room),selected:selected[i].contains(room),
              onSelected:(v)=>setState((){if(v){selected[i].add(room);}else{selected[i].remove(room);}touched.add(i);confirmed.remove(i);})),
          ]),
          TextButton(onPressed:selected[i].intersection(active).isEmpty?null:()=>setState(()=>confirmed.add(i)),child:const Text('공간 확인')),
          const Divider(height:12),
        ]));
      })),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('취소')),
      FilledButton(onPressed:()=>Navigator.pop(context,MaterialSpacePlan(rooms.where(active.contains).toList(),[
        for(var i=0;i<scopes.length;i++)
          if(scopes[i].category.isNotEmpty&&(confirmed.contains(i)||touched.contains(i)||scopes[i].status==MaterialScopeStatus.suggested))
            for(final room in selected[i].where(active.contains))
              {'공간':room,'category':scopes[i].category,'부위':scopes[i].part},
      ])),child:const Text('선택 항목 적용'))],
  );
}
