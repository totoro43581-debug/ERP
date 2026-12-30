import '../../../service/estimate_material_analyzer.dart';
import 'dart:convert';
import 'dart:html' as html;
import '../../../service/material_repository.dart';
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
      jsonEncode([row['공간'],materialCategory(row['category']??''),row['부위']]);
  static bool realProduct(Map<String,String> row) =>
      (row['id']??'').trim().isNotEmpty &&
      !(row['제품명 / 모델번호']??'').startsWith('TEST-');
  static String value(Map<String,String> row,String field,String fallback) {
    final text=(row[field]??'').trim();
    return text.isEmpty?fallback:text;
  }

  bool get canPrint => !dirty && revision>0;
  String get statusLabel => dirty?'미저장 변경 포함 · 검토용 초안':
      revision==0?'아직 저장되지 않은 구성 · 검토용 초안':
      '저장본 v$revision · 검토용 초안';

  Map<String,List<Map<String,String>>> get bySlot {
    final result=<String,List<Map<String,String>>>{};
    for(final row in rows) {
      (result[keyOf(row)]??=[]).add(row);
    }
    return result;
  }

  Map<String,Map<String,String>> get requiredSlots =>
      {for(final slot in slots) keyOf(slot):slot};

  String printHtml({Map<String,String> imageUrls=const {}}) {
    final esc=const HtmlEscape().convert;
    final grouped=bySlot;
    final required=requiredSlots;
    final selected=required.keys.where((k)=>
      (grouped[k]??const <Map<String,String>>[]).any(realProduct)).length;
    final outside=rows.where((r)=>!required.containsKey(keyOf(r))).toList();
    final testCount=rows.where((r)=>!realProduct(r)).length;
    final body=StringBuffer();
    String card(Map<String,String> row,{bool pending=false,bool outside=false}) {
      final kind=materialCategory(value(row,'category','분류 미지정'));
      final part=value(row,'부위','부위 미지정');
      final heading=outside?"${value(row,'공간','공간 미지정')} · $kind · $part":"$kind · $part";
      final info=StringBuffer();
      if(!pending){
        if(!realProduct(row))info.write('<p class="warn">테스트 제품 · 미확정</p>');
        if(row['active']=='false')info.write('<p class="warn">사용 중지 제품 · 확인 필요</p>');
        for(final field in ['제조사','제품명 / 모델번호','규격','적용 위치',
            '작업내용','특이사항','시공 특이사항']){
          if((row[field]??'').trim().isNotEmpty){
            info.write('<p><b>${esc(field)}</b> ${esc(row[field]!)}</p>');
          }
        }
      }
      final uri=Uri.tryParse(imageUrls[row['imagePath']]??'');
      final image=pending?'':!realProduct(row)||uri==null||uri.scheme!='https'||uri.host.isEmpty
        ?'<div class="image fallback">${(row['imagePath']??'').isEmpty?'이미지 미등록':'이미지 확인 필요'}</div>'
        :'<div class="image"><img src="${esc(uri.toString())}" alt="제품 이미지" referrerpolicy="no-referrer"></div>';
      return '<article>$image<div class="info"><div class="kind">${esc(heading)}</div>'
        '<h3 class="${pending?'warn':''}">${esc(pending?'미선정':value(row,'품목','제품명 미등록'))}</h3>'
        '$info</div></article>';
    }
    for(final room in rooms.toSet()){
      final roomSlots=required.values.where((s)=>s['공간']==room).toList();
      if(roomSlots.isEmpty)continue;
      final roomSelected=roomSlots.where((s)=>
        (grouped[keyOf(s)]??const <Map<String,String>>[]).any(realProduct)).length;
      body.write('<section><h2>${esc(room)} · $roomSelected/${roomSlots.length} 선정</h2>');
      for(final slot in roomSlots){
        final matches=grouped[keyOf(slot)]??const <Map<String,String>>[];
        if(matches.isEmpty){
          body.write(card(slot,pending:true));
        }else{
          for(final row in matches)body.write(card(row));
        }
      }
      body.write('</section>');
    }
    if(outside.isNotEmpty){
      body.write('<section><h2>구성 외 / 위치 확인 필요</h2>'
        '<p class="warn">기존 선정 제품 보존을 위해 표시합니다. 적용 범위를 확인하세요.</p>');
      for(final row in outside)body.write(card(row,outside:true));
      body.write('</section>');
    }
    if(required.isEmpty&&outside.isEmpty)body.write('<p>제안할 마감재 항목이 없습니다.</p>');
    final name=projectName.trim().isEmpty?'프로젝트 마감재':projectName;
    final date=DateTime.now().toLocal().toIso8601String().split('T').first;
    final title=esc('$name 마감재 제안서');
    return '''
<!doctype html><html lang="ko"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="no-referrer">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src https:; style-src 'unsafe-inline'; script-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<title>$title</title><style>
@page{size:A4;margin:13mm 14mm}
*{box-sizing:border-box}body{font-family:Pretendard,'Malgun Gothic','Noto Sans KR',sans-serif;color:#202826;margin:0;background:#fff;font-size:12px;line-height:1.5;overflow-wrap:anywhere}
main{max-width:850px;margin:auto;padding:20px}
header{border-bottom:3px solid #285B51;padding-bottom:12px}
.brand{color:#285B51;font-weight:bold;letter-spacing:1px}h1{font-size:25px;margin:5px 0;color:#285B51}h2{font-size:17px;color:#285B51;margin:18px 0 8px;border-bottom:1px solid #DDE5E3;padding-bottom:5px;break-after:avoid;page-break-after:avoid}h3{font-size:14px;margin:2px 0 5px}
.meta,.kind{color:#66736F}.summary{margin:14px 0;padding:10px;background:#EAF0EE;border:1px solid #DDE5E3;font-weight:bold}.warn{color:#87501a}
article{display:flex;gap:12px;padding:9px;margin:0 0 7px;border:1px solid #DDE5E3;border-radius:4px;break-inside:avoid;page-break-inside:avoid}
.image{width:105px;height:78px;flex:none;display:flex;align-items:center;justify-content:center;background:#F5F8F7;color:#66736F;font-size:11px;text-align:center}.image img{width:100%;height:100%;object-fit:contain}.info{min-width:0;flex:1}p{margin:3px 0;white-space:pre-wrap}footer{border-top:1px solid #DDE5E3;padding-top:9px;margin-top:18px;color:#66736F;font-size:11px}
.toolbar{position:sticky;top:0;padding:10px;background:#EAF0EE;text-align:center}button{padding:7px 16px;color:white;background:#285B51;border:0;border-radius:4px;cursor:pointer}button:disabled{opacity:.5}
@media print{.toolbar{display:none}main{padding:0;max-width:none}body{-webkit-print-color-adjust:exact;print-color-adjust:exact}}
</style></head><body>
<div class="toolbar"><button id="print" disabled>인쇄 / PDF 저장</button> <span id="message">이미지 확인 중…</span></div>
<main><header><div class="brand">동그라미하우스</div><h1>마감재 제안서</h1><div>${esc(name)}</div>
<div class="meta">${esc(statusLabel)} · 출력일 $date</div></header>
<div class="summary">선정 $selected / ${required.length} · 미선정 ${required.length-selected} · 구성 외 ${outside.length}
${testCount>0?'<p class="warn">테스트 제품 $testCount개 포함 · 확정 자료로 사용하지 마세요.</p>':''}</div>
$body
<footer>※ 이미지와 실제 제품의 색상·질감은 다를 수 있습니다. 최종 제품 및 시공 범위는 담당자와 확인하세요.</footer></main>
<script>
const button=document.getElementById('print'), message=document.getElementById('message');
function ready(){
  for(const img of document.images){
    if(!img.complete || !img.naturalWidth){
      const parent=img.parentElement; parent.textContent='이미지 확인 필요'; parent.classList.add('fallback');
    }
  }
  button.disabled=false; message.textContent='Chrome 인쇄 창에서 PDF로 저장을 선택하세요.';
}
button.addEventListener('click',()=>window.print());
if(document.readyState==='complete') ready(); else window.addEventListener('load',ready,{once:true});
setTimeout(ready,15000);
</script></body></html>
''';
  }

  Future<void> openPrint(BuildContext context) async {
    if(!canPrint)return;
    html.WindowBase? popup;
    try {
      // Open synchronously while the click still has browser user activation.
      final target=html.window.open('about:blank','_blank');
      popup=target;
      if(target.closed==true)throw StateError('popup blocked');
      final paths=rows.where(realProduct).map((r)=>r['imagePath']??'')
        .where((p)=>p.isNotEmpty).toSet();
      final urls=<String,String>{};
      final repo=paths.isEmpty?null:MaterialRepository();
      // Bound concurrent signing requests; reuse one URL per stored image.
      final list=paths.toList();
      for(var i=0;i<list.length;i+=8){
        await Future.wait(list.skip(i).take(8).map((path) async {
          try{
            urls[path]=await repo!.imageUrl(path,thumbnail:true)
              .timeout(const Duration(seconds:10));
          }catch(_){ /* HTML uses a visible missing-image placeholder. */ }
        }));
      }
      if(target.closed==true)return;
      final url=html.Url.createObjectUrlFromBlob(html.Blob([printHtml(imageUrls:urls)],'text/html;charset=utf-8'));
      try{
        target.location.href=url;
      }catch(_){
        html.Url.revokeObjectUrl(url);
        rethrow;
      }
      Future<void>.delayed(const Duration(minutes:2),()=>html.Url.revokeObjectUrl(url));
    }catch(_){
      try{popup?.close();}catch(_){}
      if(context.mounted){
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:Text('제안서 출력 창을 열지 못했습니다. Chrome 팝업 허용 여부를 확인해 주세요.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bySlot=this.bySlot;
    final required=requiredSlots;
    final selected=required.keys.where((k)=>
      (bySlot[k]??const <Map<String,String>>[]).any(realProduct)).length;
    final pending=required.length-selected;
    final outside=rows.where((r)=>!required.containsKey(keyOf(r))).toList();
    final testCount=rows.where((r)=>!realProduct(r)).length;
    final children=<Widget>[
      Text(projectName.trim().isEmpty?'프로젝트 마감재':projectName,
        style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:teal)),
      const SizedBox(height:6),
      Text(statusLabel,style:TextStyle(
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
      actions:[
        if(!canPrint) const Text('저장 후 PDF 출력 가능',style:TextStyle(fontSize:12,color:Colors.brown)),
        TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기')),
        FilledButton(onPressed:canPrint?()=>openPrint(context):null,child:const Text('인쇄 / PDF 저장')),
      ],
    );
  }

  Widget sectionTitle(String title)=>Padding(
    padding:const EdgeInsets.only(top:18,bottom:8),
    child:Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:teal)),
  );

  Widget productCard(Map<String,String> row,{bool pending=false,bool outside=false}){
    final kind=materialCategory(value(row,'category','분류 미지정'));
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
