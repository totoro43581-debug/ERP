import 'package:flutter/material.dart';
import '../../../service/erp_store.dart';
import '../../../service/estimate_material_analyzer.dart';

Future<void> showEstimateMaterialAnalysis(BuildContext context,String projectId,List<String> rooms) async {
  try {
    final project=(await ErpStore.instance.collection('receptions').doc(projectId).get()).data();
    if(!context.mounted)return;
    final id=(project?['contractEstimate']??'').toString();
    final snapshot=project?['contractEstimateSnapshot'];
    if(id.isEmpty || snapshot is! Map || snapshot['estimateId']?.toString()!=id || snapshot['estimate'] is! Map) {
      throw StateError('확정 계약 견적서 스냅샷이 없습니다. 계약 정보를 확인하세요.');
    }
    final estimate=snapshot['estimate'] as Map;
    final raw=estimate['estimateLines'];
    if(raw is! List || raw.any((v)=>v is! Map)) {
      throw StateError('계약 견적 항목을 확인할 수 없습니다.');
    }
    final scopes=EstimateMaterialAnalyzer.analyze(raw.map((v)=>Map<String,dynamic>.from(v as Map)));
    if(!context.mounted)return;
    await showDialog<void>(context:context,builder:(_)=>_ScopeDialog(scopes:scopes,rooms:rooms));
  } catch(e) {
    if(context.mounted) await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('견적 공간 분석'),
      content:Text(e is StateError?e.message.toString():'계약 견적서를 불러오지 못했습니다.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    ));
  }
}

class _ScopeDialog extends StatefulWidget {
  final List<MaterialScope> scopes;
  final List<String> rooms;
  const _ScopeDialog({required this.scopes,required this.rooms});
  @override
  State<_ScopeDialog> createState()=>_ScopeDialogState();
}
class _ScopeDialogState extends State<_ScopeDialog> {
  late final List<MaterialScope> scopes=widget.scopes.where((s)=>s.status!=MaterialScopeStatus.excluded).toList();
  late final List<Set<String>> selected=scopes.map((s)=>s.spaces.toSet()).toList();
  late final List<String> rooms=<String>{'현관','거실','주방','안방','방1','방2','방3','복도','거실 욕실','안방 욕실','베란다',...widget.rooms.where((r)=>r!='거실·주방'),...scopes.expand((s)=>s.spaces)}.toList();
  final confirmed=<int>{};
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:const Text('견적 공간 분석 · 검토'),
    content:SizedBox(width:680,height:480,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('분석 대상 ${scopes.length}개 · 제외 ${widget.scopes.length-scopes.length}개'),
      const Text('현재는 검토용입니다. 공간 선택은 저장되지 않습니다.',style:TextStyle(fontSize:13)),
      const Divider(),
      Expanded(child:ListView.builder(itemCount:scopes.length,itemBuilder:(context,i){
        final s=scopes[i];
        return Padding(padding:const EdgeInsets.only(bottom:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${s.group} · ${s.name}',style:const TextStyle(fontWeight:FontWeight.bold)),
          Text('${s.category} / ${s.part} · ${confirmed.contains(i)?'확인 완료':s.status==MaterialScopeStatus.suggested?'자동 제안':'확인 필요'}'),
          Wrap(spacing:6,runSpacing:4,children:[
            for(final room in rooms) FilterChip(label:Text(room),selected:selected[i].contains(room),onSelected:(v)=>setState((){if(v){selected[i].add(room);}else{selected[i].remove(room);}confirmed.remove(i);})),
          ]),
          TextButton(onPressed:selected[i].isEmpty?null:()=>setState(()=>confirmed.add(i)),child:const Text('공간 확인')),
          const Divider(),
        ]));
      })),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기'))],
  );
}
