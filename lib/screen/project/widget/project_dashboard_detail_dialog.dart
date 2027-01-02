import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_dashboard.dart';
import 'package:hoho/service/project_settlement.dart';
import 'package:hoho/service/site_photo_repository.dart';
import 'package:hoho/service/project_overview_repository.dart';
import 'project_settlement_tab.dart';

class ProjectDashboardDetailDialog extends StatefulWidget{
  final String projectId,title,section;
  final Future<Map<String,dynamic>> Function(String,String,int)? loader;
  const ProjectDashboardDetailDialog({super.key,required this.projectId,required this.title,required this.section,this.loader});
  @override State<ProjectDashboardDetailDialog> createState()=>_ProjectDashboardDetailDialogState();
}
class _ProjectDashboardDetailDialogState extends State<ProjectDashboardDetailDialog>{
  int page=0;
  late Future<Map<String,dynamic>> _future;
  final fmt=NumberFormat('#,##0.###');
  Future<Map<String,dynamic>> load()=>widget.loader?.call(widget.projectId,widget.section,page)??ProjectDashboardRepository().detail(widget.projectId,widget.section,page);
  @override void initState(){super.initState();_future=load();}
  void go(int next){page=next;final f=load();setState((){_future=f;});}
  String val(dynamic v)=>v==null||v.toString().trim().isEmpty?'—':v.toString();
  String won(dynamic v){final n=num.tryParse(val(v));return n==null?'—':'${fmt.format(n)}원';}
  String join(List<dynamic> parts)=>parts.where((v)=>v!=null&&v.toString().trim().isNotEmpty).join(' · ');
  Widget item(String title,String subtitle,{Widget? trailing})=>ListTile(
    dense:true,contentPadding:const EdgeInsets.symmetric(horizontal:4),title:Text(title),subtitle:subtitle.isEmpty?null:Text(subtitle),trailing:trailing);
  Widget row(Map<String,dynamic> r){
    switch(widget.section){
      case 'schedule':
        final status=r['testVendor']==true?'테스트 업체':r['approvedVendor']==true?'승인 업체':'업체 확인 필요';
        return item(join([r['category'],r['itemName']]),join([r['startDate'],r['endDate'],r['vendorName'],status]));
      case 'material':
        return item(join([r['room'],r['category'],r['part']]),join([r['name'],r['work'],r['note']]));
      case 'order':
        return item(join([r['room'],r['part'],r['name']]),join([r['vendorName'],r['quantity'],r['unit'],r['itemName'],r['memo']]));
      case 'expense':
        final status=r['expense_date']==null?'날짜 미확정':r['paid']==true?'지급 완료':'미지급';
        return item(join([r['category'],r['vendor_name']]),join([r['expense_date'],status,r['memo']]),trailing:Text(won(r['supply'])));
      default:
        return item(join([r['trade'],r['kind']=='photo'?'현장 사진':'현장 메모']),join([r['createdAt'],r['memo']]),
          trailing:r['kind']=='photo'?TextButton(onPressed:()=>photo(val(r['path'])),child:const Text('사진 보기')):null);
    }
  }
  Future<void> photo(String path)async{
    if(path=='—')return;
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('현장 사진'),content:SizedBox(width:680,height:420,child:FutureBuilder<String>(
        future:SitePhotoRepository().url(path),builder:(context,s){
          if(s.hasError)return const Center(child:Text('사진 조회 실패'));
          if(!s.hasData)return const Center(child:CircularProgressIndicator());
          return InteractiveViewer(child:Image.network(s.data!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Center(child:Text('사진 조회 실패'))));
        })),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))]));
  }
  Widget content(Map<String,dynamic> data){
    if(widget.section=='contract'||widget.section=='settlement'){
      final f=ProjectSettlement(Map<String,dynamic>.from(data['finance'] as Map));
      if(widget.section=='settlement')return SingleChildScrollView(child:ProjectSettlementTab(projectId:widget.projectId,loader:(_)async=>f));
      return ListView(children:[
        item('계약금액 (VAT 포함)',won(f.validContract?f.total:null)),
        item('입금 확인액',won(f.received)),item('미수금',won(f.receivable)),
        item('연결 견적 합계',won(f.estimateGross)),
        if(!f.estimateMatchesContract)const Text('견적과 계약금액 차이 · 공종별 실행 차이는 견적 기준으로 표시'),
        const Divider(),
        for(final p in f.payments)item(ProjectOverviewRepository.paymentLabels[p.stage]??p.stage,join([p.date,p.checked?'입금 확인':'미확인']),trailing:Text(won(p.total))),
      ]);
    }
    final rows=ProjectSettlement.maps(data['rows']);
    final count=ProjectSettlement.money(data['count'])??0;
    final rooms=data['rooms'];
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(widget.section=='expense')const Text('공급가액 (VAT 별도) · 테스트 지출 제외'),
      if(rooms is List&&rooms.isNotEmpty)Padding(padding:const EdgeInsets.all(4),child:Text('저장 공간: ${rooms.join(', ')}')),
      Expanded(child:rows.isEmpty?const Center(child:Text('저장된 내역이 없습니다.')):ListView.separated(itemCount:rows.length,separatorBuilder:(_,i)=>const Divider(height:1),itemBuilder:(_,i)=>row(rows[i]))),
      Row(children:[Text('총 $count건'),const Spacer(),IconButton(onPressed:page>0?()=>go(page-1):null,icon:const Icon(Icons.chevron_left)),Text('${page+1}'),IconButton(onPressed:(page+1)*50<count?()=>go(page+1):null,icon:const Icon(Icons.chevron_right))]),
    ]);
  }
  @override Widget build(BuildContext context){
    final size=MediaQuery.sizeOf(context);
    return AlertDialog(title:Text('${widget.title} 상세'),content:SizedBox(width:760,height:(size.height*0.65).clamp(180.0,620.0).toDouble(),
      child:FutureBuilder<Map<String,dynamic>>(future:_future,builder:(context,s){
        if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
        if(s.hasError||!s.hasData)return Center(child:TextButton(onPressed:()=>go(page),child:const Text('조회 실패 · 다시 시도')));
        return content(s.data!);
      })),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기'))]);
  }
}
