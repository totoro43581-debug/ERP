import 'package:flutter/material.dart';

Future<Set<String>?> showTradeSelection(BuildContext context,{
  required String title,
  required Map<String,String?> owners,
  required Set<String> initial,
}) {
  final selected=Set<String>.of(initial);
  String query='';
  bool unlinked=false;
  return showDialog<Set<String>>(context:context,builder:(ctx)=>StatefulBuilder(
    builder:(ctx,refresh){
      final items=owners.keys.where((v)=>(v.contains(query)||(owners[v]??'').contains(query))&&(!unlinked||owners[v]==null)).toList()..sort();
      return AlertDialog(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
        title:Text(title,style:const TextStyle(fontSize:16)),
        content:SizedBox(width:480,height:360,child:Column(children:[
          TextField(onChanged:(v)=>refresh(()=>query=v.trim()),decoration:const InputDecoration(isDense:true,prefixIcon:Icon(Icons.search,size:18),hintText:'항목 검색',border:OutlineInputBorder())),
          Row(children:[Checkbox(value:unlinked,onChanged:(v)=>refresh(()=>unlinked=v??false)),const Text('미연결 항목만 보기'),const Spacer(),Text('${selected.length}개 선택')]),
          const Divider(height:1),
          Expanded(child:ListView.builder(itemCount:items.length,itemBuilder:(c,i){
            final value=items[i];
            return SizedBox(height:38,child:Row(children:[
              Checkbox(value:selected.contains(value),onChanged:(v)=>refresh((){if(v==true){selected.add(value);}else{selected.remove(value);}})),
              Expanded(child:Text(value,style:const TextStyle(fontSize:13))),
              Text(owners[value]??'미연결',style:const TextStyle(fontSize:12,color:Color(0xFF66736F))),
            ]));
          })),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,selected),child:const Text('적용'))],
      );
    }));
}
