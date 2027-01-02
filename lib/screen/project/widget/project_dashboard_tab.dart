import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_dashboard.dart';
import 'project_dashboard_detail_dialog.dart';

class ProjectDashboardTab extends StatefulWidget{
  final String projectId;
  final Future<Map<String,dynamic>> Function(String,String,int)? detailLoader;
  final Future<ProjectDashboard> Function(String)? loader;
  const ProjectDashboardTab({super.key,required this.projectId,this.detailLoader,this.loader});
  @override State<ProjectDashboardTab> createState()=>_ProjectDashboardTabState();
}
class _ProjectDashboardTabState extends State<ProjectDashboardTab>{
  late Future<ProjectDashboard> _future;
  static const teal=Color(0xff285B51),line=Color(0xffDDE5E3),muted=Color(0xff66736F);
  Future<ProjectDashboard> _load()=>widget.loader?.call(widget.projectId)??ProjectDashboardRepository().load(widget.projectId);
  @override void initState(){super.initState();_future=_load();}
  @override void didUpdateWidget(covariant ProjectDashboardTab old){super.didUpdateWidget(old);if(old.projectId!=widget.projectId)_future=_load();}
  void refresh(){final next=_load();setState((){_future=next;});}
  final money=NumberFormat('#,##0');
  String won(num? n)=>n==null?'—':'${money.format(n)}원';
  String count(int? n,String unit)=>n==null?'—':'$n$unit';
  Widget note(String text)=>Text(text,style:const TextStyle(fontSize:12,color:muted));
  Widget metric(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
    Expanded(child:Text(label,style:const TextStyle(fontSize:13))),
    Flexible(child:Text(value,textAlign:TextAlign.right,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w600))),
  ]));
  Widget panel(String label,IconData icon,int tab,List<Widget> children)=>Container(
    padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:Colors.white,border:Border.all(color:line),borderRadius:BorderRadius.circular(8)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[Icon(icon,color:teal,size:17),const SizedBox(width:6),Expanded(child:Text(label,style:const TextStyle(fontSize:15,fontWeight:FontWeight.w600))),
        TextButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>ProjectDashboardDetailDialog(projectId:widget.projectId,title:label,section:const {0:'schedule',3:'contract',5:'material',6:'order',7:'site',8:'expense',10:'settlement'}[tab]!,loader:widget.detailLoader)),child:const Text('상세 보기'))]),
      const Divider(height:1,color:line),const SizedBox(height:4),...children,
    ]));
  Widget grid(List<Widget> cards)=>LayoutBuilder(builder:(context,c){
    final cols=c.maxWidth>=960?3:c.maxWidth>=560?2:1;
    final w=(c.maxWidth-10*(cols-1))/cols;
    return Wrap(spacing:10,runSpacing:10,children:[for(final card in cards)SizedBox(width:w,child:card)]);
  });
  Widget body(ProjectDashboard d){
    if(d.isTestProject)return note('테스트 프로젝트는 운영 종합현황에서 제외됩니다.');
    final f=d.finance;
    final material=d.section('material');
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      note('저장된 DB 기준 · 상태: ${d.status} · 미저장 입력은 포함하지 않습니다.'),
      const SizedBox(height:8),
      if(!f.validContract)note('계약금액 확인 필요 · 임의 금액을 표시하지 않습니다.')
      else if(!f.validPlan)note('결제 차수 합계 확인 필요 · 수금 및 미수금은 미산정 상태입니다.'),
      if(f.excludedTestCount>0)note('테스트 지출 ${f.excludedTestCount}건 제외'),
      grid([
        panel('계약 및 수금',Icons.description_outlined,3,[
          metric('계약금액 (포함)',won(f.validContract?f.total:null)),
          metric('입금 확인액',won(f.received)),metric('미수금',won(f.receivable)),
          note(f.source=='snapshot'?'확정 견적 연결':f.source=='linked'?'연결 견적 기준':'연결 견적 확인 필요'),
        ]),
        panel('지출 및 지급',Icons.payments_outlined,8,[
          metric('저장 지출',count(f.count,'건')),
          metric('실행가 (포함)',won(f.expenseTotal)),metric('미지급',won(f.unpaid)),metric('날짜 미확정',won(f.undated)),
        ]),
        panel('잠정 정산',Icons.bar_chart,10,[
          metric('실행가 (별도)',won(f.execution)),metric('현재 마진 (별도)',won(f.margin)),metric('마진율',f.contractDisplayMarginRate==null?'—':'${f.contractDisplayMarginRate!.toStringAsFixed(2)}%'),
          note('등록된 실행가 기준 · 최종 정산 아님'),
        ]),
      ]),
      const SizedBox(height:12),
      if(!d.hasOperations)note('현장 및 운영 상세 조회 권한이 없습니다.')
      else grid([
        panel('일정 및 업체 배정',Icons.calendar_today_outlined,0,[
          metric('저장 일정',count(d.count('schedule','count'),'건')),
          metric('실제 승인 업체 배정',count(d.count('schedule','assigned'),'건')),
          metric('업체 확인 필요',count(d.count('schedule','needsVendor'),'건')),
          metric('테스트 업체 배정',count(d.count('schedule','testAssigned'),'건')),
        ]),
        panel('마감재',Icons.layers_outlined,5,[
          if(material==null)note('저장된 마감재 구성 없음')
          else ...[
            metric('저장 버전',count(d.count('material','revision'),'')),
            metric('저장 공간',count(d.count('material','rooms'),'개')),
            metric('선정 제품 행',count(d.count('material','selectedRows'),'건')),
            metric('별도 구성 항목',count(d.count('material','configuredScopes'),'건')),
          ],
        ]),
        panel('발주',Icons.inventory_2_outlined,6,[
          metric('실제 발주 등록',count(d.count('orders','count'),'건')),
          metric('견적 품목 연결',count(d.count('orders','linkedItems'),'건')),
          metric('지출 연결된 발주',count(d.count('orders','linkedExpenses'),'건')),
          if((d.count('orders','testCount')??0)>0)note('테스트 업체 발주 ${d.count('orders','testCount')}건 제외'),
        ]),
        panel('현장 기록',Icons.camera_alt_outlined,7,[
          metric('저장 사진',count(d.count('site','photos'),'건')),metric('저장 메모',count(d.count('site','memos'),'건')),
          note('등록 건수이며 실제 공사 완료율이 아닙니다.'),
        ]),
      ]),
    ]);
  }
  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[const Expanded(child:Text('프로젝트 종합현황',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600))),
      OutlinedButton.icon(onPressed:refresh,icon:const Icon(Icons.refresh,size:16),label:const Text('새로고침'))]),
    const SizedBox(height:8),
    FutureBuilder<ProjectDashboard>(future:_future,builder:(context,snapshot){
      if(snapshot.connectionState!=ConnectionState.done)return const LinearProgressIndicator();
      if(snapshot.hasError||!snapshot.hasData)return Column(children:[note('종합현황 조회 실패 · 권한 및 연결 상태를 확인하세요.'),TextButton(onPressed:refresh,child:const Text('다시 시도'))]);
      try{return body(snapshot.data!);}catch(_){return note('저장된 데이터 형식을 확인하세요.');}
    }),
  ]);
}
