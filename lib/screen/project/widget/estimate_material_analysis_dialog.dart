import 'package:flutter/material.dart';
import '../../../service/erp_store.dart';
import '../../../service/estimate_material_analyzer.dart';

Future<List<Map<String,String>>?> showEstimateMaterialAnalysis(BuildContext context,String projectId,List<String> rooms) async {
  try {
    final project=(await ErpStore.instance.collection('receptions').doc(projectId).get()).data();
    if(!context.mounted)return null;
    final id=(project?['contractEstimate']??'').toString();
    final snapshot=project?['contractEstimateSnapshot'];
    Map? estimate;
    var testMode=false;
    if(projectId=='008f9d92-a801-4e73-9687-5ea9d6a6e2a1'){
      final test=(await ErpStore.instance.collection('estimates').doc('729e2e8c-3f37-4d67-9125-43012f4d6e98').get()).data();
      if(test!=null && test['isTestEstimate']==true && test['isDeleted']!=true && test['receptionId']==projectId){
        estimate=test;
        testMode=true;
      }
    }
    if(estimate==null && id.isNotEmpty && snapshot is Map && snapshot['estimateId']?.toString()==id && snapshot['estimate'] is Map){
      estimate=snapshot['estimate'] as Map;
    }
    if(estimate==null)throw StateError('확정 계약 견적서 스냅샷이 없습니다. 계약 정보를 확인하세요.');
    final raw=estimate['estimateLines'];
    if(raw is! List || raw.any((v)=>v is! Map)) {
      throw StateError('계약 견적 항목을 확인할 수 없습니다.');
    }
    final scopes=EstimateMaterialAnalyzer.analyze(raw.map((v)=>Map<String,dynamic>.from(v as Map)));
    if(!context.mounted)return null;
    return await showDialog<List<Map<String,String>>>(context:context,builder:(_)=>_ScopeDialog(scopes:scopes,rooms:rooms,testMode:testMode));
  } catch(e) {
    if(context.mounted) await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('견적 공간 분석'),
      content:Text(e is StateError?e.message.toString():'계약 견적서를 불러오지 못했습니다.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    ));
    return null;
  }
}

class _ScopeDialog extends StatefulWidget {
  final List<MaterialScope> scopes;
  final List<String> rooms;
  final bool testMode;
  const _ScopeDialog({required this.scopes,required this.rooms,required this.testMode});
  @override
  State<_ScopeDialog> createState()=>_ScopeDialogState();
}
class _ScopeDialogState extends State<_ScopeDialog> {
  late final groups=EstimateMaterialAnalyzer.grouped(widget.scopes);
  late final List<MaterialScope> scopes=groups.map((g)=>g.first).toList();
  late final List<Set<String>> selected=scopes.map((s)=>s.spaces.toSet()).toList();
  late final List<String> rooms=<String>{'현관','거실','주방','안방','방1','방2','방3','복도','거실 욕실','안방 욕실','베란다',...widget.rooms.where((r)=>r!='거실·주방'),...scopes.expand((s)=>s.spaces)}.toList();
  final confirmed=<int>{};
  final touched=<int>{};
  bool showAutomatic=false;
  List<String> allowed(MaterialScope s) {
    if(s.spaces.isNotEmpty && s.status==MaterialScopeStatus.suggested)return s.spaces;
    if(s.category=='도배지'||s.category=='바닥재')return rooms.where((r)=>!r.contains('욕실')&&r!='베란다').toList();
    return rooms;
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:Text(widget.testMode?'견적 공간 분석 · 9차 더미':'견적 공간 분석 · 검토'),
    content:SizedBox(width:680,height:480,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('통합 선정 항목 ${scopes.length}개 · 자동 지정 ${scopes.where((s)=>s.status==MaterialScopeStatus.suggested).length}개 · 확인 필요 ${scopes.where((s)=>s.status==MaterialScopeStatus.review).length}개'),
      CheckboxListTile(dense:true,contentPadding:EdgeInsets.zero,title:const Text('자동 지정 항목도 표시'),value:showAutomatic,onChanged:(v)=>setState(()=>showAutomatic=v??false)),
      const Text('공간을 선택하면 바로 적용 대상에 포함됩니다. 미지정 항목은 추후 확인하세요.',style:TextStyle(fontSize:13)),
      const Divider(),
      Expanded(child:ListView.builder(itemCount:scopes.length,itemBuilder:(context,i){
        final s=scopes[i];
        if(!showAutomatic&&s.status==MaterialScopeStatus.suggested)return const SizedBox.shrink();
        return Padding(padding:const EdgeInsets.only(bottom:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${s.category} · ${s.part} (관련 품목 ${groups[i].length}개)',style:const TextStyle(fontWeight:FontWeight.bold)),
          Text('${s.category} / ${s.part} · ${(confirmed.contains(i)||(touched.contains(i)&&selected[i].isNotEmpty))?'선택 완료':s.status==MaterialScopeStatus.suggested?'자동 제안':'확인 필요'}'),
          Wrap(spacing:6,runSpacing:4,children:[
            for(final room in allowed(s)) FilterChip(label:Text(room),selected:selected[i].contains(room),onSelected:(v)=>setState((){if(v){selected[i].add(room);}else{selected[i].remove(room);}touched.add(i);confirmed.remove(i);})),
          ]),
          TextButton(onPressed:selected[i].isEmpty?null:()=>setState(()=>confirmed.add(i)),child:const Text('공간 확인')),
          const Divider(),
        ]));
      })),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(context,[for(var i=0;i<scopes.length;i++) if(confirmed.contains(i)||touched.contains(i)||scopes[i].status==MaterialScopeStatus.suggested) for(final room in selected[i]) {'공간':room,'category':scopes[i].category,'부위':scopes[i].part}]),child:const Text('선택 항목 적용'))],
  );
}
