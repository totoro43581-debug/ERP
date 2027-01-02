import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../service/project_settlement.dart';
import '../../../service/project_overview_repository.dart';

class ProjectSettlementTab extends StatefulWidget {
  final String projectId;
  final Future<ProjectSettlement> Function(String)? loader;
  const ProjectSettlementTab({super.key,required this.projectId,this.loader});
  @override State<ProjectSettlementTab> createState()=>_ProjectSettlementTabState();
}
class _ProjectSettlementTabState extends State<ProjectSettlementTab>{
  late Future<ProjectSettlement> _future;
  static const teal=Color(0xff285B51),line=Color(0xffDDE5E3),muted=Color(0xff66736F);
  final _money=NumberFormat('#,##0.###');
  Future<ProjectSettlement> _load()=>widget.loader?.call(widget.projectId)??ProjectSettlementRepository().load(widget.projectId);
  @override void initState(){super.initState();_future=_load();}
  @override void didUpdateWidget(covariant ProjectSettlementTab old){super.didUpdateWidget(old);if(old.projectId!=widget.projectId)_future=_load();}
  void _refresh(){final next=_load();setState((){_future=next;});}
  String won(num? n)=>n==null?'—':'${_money.format(n)}원';
  String percent(num? n)=>n==null?'—':'${n.toStringAsFixed(2)}%';
  Widget panel(String label,List<Widget> children)=>Container(
    padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:line),borderRadius:BorderRadius.circular(8)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(label,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600,color:teal)),const SizedBox(height:8),...children]));
  Widget metric(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
    Expanded(child:Text(label,style:const TextStyle(fontSize:13))),
    Flexible(child:Text(value,textAlign:TextAlign.right,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w600))),
  ]));
  Widget gridRow(List<String> cells,{bool header=false})=>Container(
    padding:const EdgeInsets.symmetric(vertical:8,horizontal:4),
    decoration:BoxDecoration(color:header?const Color(0xffEAF0EE):Colors.white,border:const Border(bottom:BorderSide(color:line))),
    child:Row(children:[for(final (i,v) in cells.indexed)Expanded(flex:i==0?3:2,child:Text(v,textAlign:i==0?TextAlign.left:TextAlign.right,
      style:TextStyle(fontSize:12,fontWeight:header?FontWeight.w600:FontWeight.normal)))]));
  Widget notice(String message)=>Padding(padding:const EdgeInsets.only(bottom:6),child:Text(message,style:const TextStyle(fontSize:13,color:muted)));
  Widget summary(ProjectSettlement s)=>LayoutBuilder(builder:(context,c){
    final cards=[
      panel('계약 · 수금 (VAT 포함)',[
        metric('계약금액',won(s.validContract?s.total:null)),
        metric('입금 확인액',won(s.received)),metric('미수금',won(s.receivable)),
        metric('수금 - 지급',won(s.cashBalance)),
      ]),
      panel('실행 · 지급 (VAT 포함)',[
        metric('등록 실행금액',won(s.expenseTotal)),metric('지급 완료',won(s.paid)),
        metric('미지급 (날짜 확정)',won(s.unpaid)),metric('날짜 미확정',won(s.undated)),
      ]),
      panel('잠정 수익 (VAT 별도)',[
        metric('고객 공급가',won(s.validContract?s.supply:null)),metric('등록 실행가',won(s.execution)),
        metric('현재 마진',won(s.margin)),metric('마진율',percent(s.rate)),
      ]),
    ];
    final cols=c.maxWidth>=870?3:c.maxWidth>=560?2:1;
    final w=(c.maxWidth-10*(cols-1))/cols;
    return Wrap(spacing:10,runSpacing:10,children:[for(final card in cards)SizedBox(width:w,child:card)]);
  });
  Widget body(ProjectSettlement s)=>s.isTestProject?panel('테스트 프로젝트',[notice('테스트 프로젝트는 실제 정산 집계에서 제외됩니다.')]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    notice('현재 프로젝트 DB 저장본 기준 · 테스트 지출 제외 · 잠정 정산'),
    if(s.excludedTestCount>0)notice('테스트 지출 ${s.excludedTestCount}건은 정산에서 제외했습니다.'),
    if(!s.validContract)notice('계약금액 누락 또는 공급가·부가세·합계 불일치: 수익을 계산하지 않습니다.')
    else if(!s.validPlan)notice('결제 차수와 계약 합계가 일치하지 않습니다. 수금 및 미수금은 표시하지 않습니다.'),
    if(s.source!='snapshot')notice(s.source=='linked'?'확정 견적 스냅샷 없음 · 연결 견적 기준입니다.':'연결 견적 없음 · 공종별 고객가는 표시하지 않습니다.'),
    if(!s.costTotalsValid||s.invalidPaidCount>0)notice('지급 상태 또는 합계 확인이 필요합니다.'),
    if(s.undatedCount>0)notice('날짜 미확정 지출 ${s.undatedCount}건은 실행가에 포함하되 확정 미지급금과 구분합니다.'),
    if(s.legacyCount>0)notice('기존 공종코드 없는 지출 ${s.legacyCount}건은 기존 분류로 참고 집계합니다.'),
    summary(s),const SizedBox(height:12),
    panel('차수별 입금 현황',[
      gridRow(['결제 차수','예정금액','입금 확인','예정일'],header:true),
      for(final p in s.payments)gridRow([ProjectOverviewRepository.paymentLabels[p.stage]??p.stage,won(p.total),p.total==0?'—':p.checked?'확인':'미확인',p.date.isEmpty?'—':p.date]),
    ]),const SizedBox(height:12),
    panel('공종별 견적 · 실행 비교 · VAT 별도',[
      if(!s.canCalculateTradeMargin)notice('연결 견적 품목 및 공종별 지출 합계를 확인해 주세요.')
      else ...[
        notice('실행 차이 = 실행가 - 고객가 · 차이율 = 실행 차이 / 고객가 × 100'),
        notice('실행가 0원이고 고객가가 있는 경우 차이율은 0%로 표시합니다(지출 미등록).'),
        notice('양수는 견적 대비 원가 초과, 음수는 원가 미달입니다. 미등록 비용은 포함되지 않으며 실제 이익률과 반대 방향입니다.'),
        if(!s.estimateMatchesContract) ...[
          notice('견적과 계약금액 차이 · 공종별 실행 차이는 견적 기준이며 실제 계약 이익은 상단에 별도 표시합니다.'),
          notice('연결 견적 합계 (VAT 포함): ${won(s.estimateGross)} / 계약금액: ${won(s.total)}'),
        ],
        gridRow(['공종','견적 공급가','실행가','실행 차이','차이율'],header:true),
        for(final t in s.trades)gridRow([t.label,won(t.customer),won(t.execution),won(t.executionDifference),percent(t.executionDifferenceRate)]),
        gridRow(['견적 기준 합계',won(s.estimateSupply),won(s.execution),won(s.estimateExecutionDifference),percent(s.estimateExecutionDifferenceRate)],header:true),
        if((s.contractDifference??0).abs()>0.000001)gridRow(['계약 - 견적 차이',won(s.contractDifference),'—','—','—']),
        if(s.validContract)gridRow(['계약 기준 합계',won(s.supply),won(s.execution),won(s.contractExecutionDifference),percent(s.contractExecutionDifferenceRate)],header:true),
        notice('견적 품목 VAT 포함 금액의 10/11을 공급가로 환산한 참고값입니다. 계약가 차이는 임의 배분하지 않습니다.'),
      ],
    ]),
  ]);
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[const Expanded(child:Text('프로젝트 정산',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
      OutlinedButton.icon(onPressed:_refresh,icon:const Icon(Icons.refresh,size:16),label:const Text('새로고침'))]),
    const SizedBox(height:8),
    FutureBuilder<ProjectSettlement>(future:_future,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
      if(snapshot.hasError||!snapshot.hasData)return panel('정산 조회 실패',[notice('프로젝트 접근 권한 및 저장 상태를 확인하세요.'),TextButton(onPressed:_refresh,child:const Text('다시 시도'))]);
      try{return body(snapshot.data!);}catch(_){return panel('정산 데이터 확인 필요',[notice('저장된 금액 형식 또는 합계를 확인하세요.'),TextButton(onPressed:_refresh,child:const Text('다시 시도'))]);}
    }),
  ]);
}
