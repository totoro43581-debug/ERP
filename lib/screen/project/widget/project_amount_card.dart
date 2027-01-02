import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_settlement.dart';

class ProjectAmountCard extends StatelessWidget {
  final Map<String,dynamic> projectData;
  const ProjectAmountCard({super.key,required this.projectData});

  @override
  Widget build(BuildContext context){
    final supply=ProjectSettlement.money(projectData['payTotalSupply']);
    final vat=ProjectSettlement.money(projectData['payTotalVat']);
    final total=ProjectSettlement.money(projectData['payTotalSum']);
    final valid=supply!=null&&vat!=null&&total!=null&&total>0&&supply+vat==total;
    return Container(
      padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(6),border:Border.all(color:const Color(0xffDDE5E3))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('프로젝트 계약금액 (VAT 포함)',style:TextStyle(fontSize:13,color:Color(0xff66736F))),
        const SizedBox(height:6),
        Text(valid?'${NumberFormat('#,##0').format(total)}원':'계약금액 확인 필요',
          style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
        if(!valid)const Text('계약 탭에서 저장된 공급가·부가세·합계를 확인하세요.',style:TextStyle(fontSize:12,color:Color(0xff66736F))),
      ]),
    );
  }
}
