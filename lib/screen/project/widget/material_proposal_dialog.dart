import 'dart:convert';
import 'package:flutter/material.dart';
import 'material_product_picker.dart';

/// Read-only proposal from the same project selection snapshot used for saving.
class MaterialProposalDialog extends StatelessWidget {
  final String projectName;
  final int revision;
  final bool dirty;
  final List<String> rooms;
  final List<Map<String,String>> slots;
  final List<Map<String,String>> rows;

  const MaterialProposalDialog({super.key, required this.projectName,
    required this.revision, required this.dirty, required this.rooms,
    required this.slots, required this.rows});

  static const teal=Color(0xff285B51);
  static String keyOf(Map<String,String> row) =>
      jsonEncode([row['공간'],row['category'],row['부위']]);
  static bool realProduct(Map<String,String> row) =>
      (row['id']??'').trim().isNotEmpty &&
      !(row['제품명 / 모델번호']??'').startsWith('TEST-');
  static String value(Map<String,String> row,String field,String fallback) {
    final text=(row[field]??'').trim();
    return text.isEmpty?fallback:text;
  }

  @override
  Widget build(BuildContext context) {
    final bySlot=<String,List<Map<String,String>>>{};
    for(final row in rows) {
      (bySlot[keyOf(row)]??=[]).add(row);
    }
    final required={for(final slot in slots) keyOf(slot):slot};
    final selected=required.keys.where((k)=>
      (bySlot[k]??const <Map<String,String>>[]).any(realProduct)).length;
    final pending=required.length-selected;
    final outside=rows.where((r)=>!required.containsKey(keyOf(r))).toList();
    final testCount=rows.where((r)=>!realProduct(r)).length;
    final children=<Widget>[
      Text(projectName.trim().isEmpty?'프로젝트 마감재':projectName,
        style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:teal)),
      const SizedBox(height:6),
      Text(dirty?'미저장 변경 포함 · 검토용 초안':
        revision==0?'아직 저장되지 않은 구성 · 검토용 초안':
        '저장본 v$revision · 검토용 초안',style:TextStyle(
          color:dirty||revision==0?Colors.brown:teal,fontWeight:FontWeight.w600)),
      const SizedBox(height:12),
      Container(
        padding:const EdgeInsets.all(12),
        decoration:BoxDecoration(color:const Color(0xffEAF0EE),
          borderRadius:BorderRadius.circular(6)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('선정 $selected / ${required.length} · 미선정 $pending · 구성 외 ${outside.length}',
            style:const TextStyle(fontWeight:FontWeight.w600)),
          const SizedBox(height:8),
          LinearProgressIndicator(value:required.isEmpty?0.0:selected/required.length,
            color:teal,backgroundColor:Colors.white),
          if(testCount>0) Text('테스트 제품 $testCount개 포함 · 확정 자료로 사용하지 마세요.',
            style:const TextStyle(color:Colors.brown,fontSize:13)),
          if(pending>0) const Text('미선정 항목은 제품 확인이 필요합니다.',
            style:TextStyle(fontSize:13)),
        ]),
      ),
    ];
    for(final room in rooms.toSet()){
      final roomSlots=required.values.where((s)=>s['공간']==room).toList();
      if(roomSlots.isEmpty)continue;
      final roomSelected=roomSlots.where((s)=>
          (bySlot[keyOf(s)]??const <Map<String,String>>[]).any(realProduct)).length;
      children.add(sectionTitle('$room · $roomSelected/${roomSlots.length} 선정'));
      for(final slot in roomSlots){
        final matches=bySlot[keyOf(slot)]??const <Map<String,String>>[];
        if(matches.isEmpty){
          children.add(productCard(slot,pending:true));
        }else{
          for(final row in matches){
            children.add(productCard(row));
          }
        }
      }
    }
    if(outside.isNotEmpty){
      children.add(sectionTitle('구성 외 / 위치 확인 필요'));
      children.add(const Text('기존 선정 제품 보존을 위해 표시합니다. 적용 범위를 확인하세요.',
        style:TextStyle(fontSize:13,color:Colors.brown)));
      for(final row in outside){
        children.add(productCard(row,outside:true));
      }
    }
    if(required.isEmpty&&outside.isEmpty){
      children.add(const Padding(padding:EdgeInsets.all(16),
        child:Text('제안할 마감재 항목이 없습니다.')));
    }
    children.add(const Padding(padding:EdgeInsets.only(top:16),
      child:Text('※ 이미지와 실제 제품의 색상·질감은 다를 수 있습니다. 최종 제품 및 시공 범위는 담당자와 확인하세요.',
        style:TextStyle(fontSize:12,color:Color(0xff66736F)))));
    return AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:const Text('동그라미하우스 · 마감재 제안 초안'),
      content:SizedBox(width:760,height:560,child:ListView(children:children)),
      actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기'))],
    );
  }

  Widget sectionTitle(String title)=>Padding(
    padding:const EdgeInsets.only(top:18,bottom:8),
    child:Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:teal)),
  );

  Widget productCard(Map<String,String> row,{bool pending=false,bool outside=false}){
    final kind=value(row,'category','분류 미지정');
    final part=value(row,'부위','부위 미지정');
    final heading=outside?"${value(row,'공간','공간 미지정')} · $kind · $part":"$kind · $part";
    return Container(
      margin:const EdgeInsets.only(bottom:8),
      padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(border:Border.all(color:const Color(0xffDDE5E3)),
        borderRadius:BorderRadius.circular(6),color:Colors.white),
      child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(!pending) ...[
          SizedBox(width:100,height:76,child:ClipRRect(
            borderRadius:BorderRadius.circular(4),
            child:MaterialSamplePreview(product:row,height:76))),
          const SizedBox(width:12),
        ],
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(heading,style:const TextStyle(fontSize:13,color:Color(0xff66736F))),
          const SizedBox(height:4),
          Text(pending?'미선정':value(row,'품목','제품명 미등록'),
            style:TextStyle(fontWeight:FontWeight.w600,color:pending?Colors.brown:teal)),
          if(!pending) ...[
            if(!realProduct(row)) const Text('테스트 제품 · 미확정',
              style:TextStyle(color:Colors.brown,fontSize:12)),
            if(row['active']=='false') const Text('사용 중지 제품 · 확인 필요',
              style:TextStyle(color:Colors.brown,fontSize:12)),
            for(final field in ['제조사','제품명 / 모델번호','규격','적용 위치',
                '작업내용','특이사항','시공 특이사항'])
              if((row[field]??'').trim().isNotEmpty)
                Padding(padding:const EdgeInsets.only(top:3),
                  child:Text('$field: ${row[field]}',style:const TextStyle(fontSize:13))),
          ],
        ])),
      ]),
    );
  }
}
