import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../service/project_material_repository.dart';

/// First stage of procurement: saved material selections only.
/// No purchase order, quantity, supplier, or financial record is created.
class ProjectOrderTab extends StatefulWidget {
  final String projectId;
  final Future<Map<String,dynamic>> Function(String)? loadMaterials;
  const ProjectOrderTab({super.key, required this.projectId, this.loadMaterials});

  @override
  State<ProjectOrderTab> createState()=>_ProjectOrderTabState();
}

class _ProjectOrderTabState extends State<ProjectOrderTab> {
  static const teal=Color(0xff285B51);
  static const border=Color(0xffDDE5E3);
  late Future<Map<String,dynamic>> _source;

  Future<Map<String,dynamic>> _load() async {
    if(widget.projectId.trim().isEmpty) throw StateError('프로젝트 식별 정보 없음');
    return await (widget.loadMaterials?.call(widget.projectId) ??
      ProjectMaterialRepository().load(widget.projectId));
  }

  @override
  void initState(){
    super.initState();
    _source=_load();
  }

  @override
  void didUpdateWidget(covariant ProjectOrderTab oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.projectId!=widget.projectId) _source=_load();
  }

  void _refresh()=>setState(()=>_source=_load());

  String _field(Map<String,String> row,String key,[String fallback='-']){
    final text=(row[key]??'').trim();
    return text.isEmpty?fallback:text;
  }

  String _slotKey(Map<String,String> row)=>
    jsonEncode([row['공간'],row['category'],row['부위']]);

  bool _real(Map<String,String> row)=>
    (row['id']??'').trim().isNotEmpty &&
    !(row['제품명 / 모델번호']??'').startsWith('TEST-');

  @override
  Widget build(BuildContext context){
    return Container(
      padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(6),
        border:Border.all(color:border)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          const Expanded(child:Text('발주 관리',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold))),
          OutlinedButton(onPressed:_refresh,child:const Text('저장된 마감재 새로고침')),
        ]),
        const SizedBox(height:8),
        const Text('저장된 마감재를 기준으로 발주 후보를 확인합니다. 실제 발주는 아직 생성되지 않습니다.',
          style:TextStyle(fontSize:13,color:Color(0xff66736F))),
        const SizedBox(height:12),
        FutureBuilder<Map<String,dynamic>>(future:_source,builder:(context,snapshot){
          if(snapshot.connectionState!=ConnectionState.done){
            return const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()));
          }
          if(snapshot.hasError||!snapshot.hasData){
            return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(widget.projectId.trim().isEmpty?'프로젝트 식별 정보가 없습니다.':'저장된 마감재를 불러오지 못했습니다.'),
              if(widget.projectId.trim().isNotEmpty) TextButton(onPressed:_refresh,child:const Text('다시 시도')),
            ]);
          }
          final data=snapshot.data!;
          final revision=(data['revision'] as num?)?.toInt()??0;
          if(revision<=0){
            return const Padding(padding:EdgeInsets.symmetric(vertical:24),
              child:Text('저장된 마감재가 없습니다. 마감재 탭에서 제품을 선정하고 저장해 주세요.'));
          }
          final rows=(data['rows'] as List? ?? const [])
              .map((r)=>Map<String,String>.from(r as Map)).toList();
          final rooms=List<String>.from(data['rooms'] as List? ?? const []);
          final excluded=Set<String>.from(data['excluded_slots'] as List? ?? const []);
          final scopes=(data['material_scopes'] as List? ?? const [])
              .map((r)=>Map<String,String>.from(r as Map)).toList();
          final namedRooms=<String>{for(final room in rooms)
            if(room=='거실·주방') ...['거실','주방'] else room};
          final scopeKeys=scopes.map(_slotKey).toSet();
          String? issue(Map<String,String> row){
            if(!_real(row))return '테스트 제품';
            if(row['active']=='false')return '사용 중지 제품';
            if(excluded.contains(_slotKey(row)))return '제외된 선정 항목';
            if(!namedRooms.contains(row['공간']))return '적용 공간 확인 필요';
            if((row['부위']??'').trim().isEmpty)return '시공 부위 확인 필요';
            if((row['category']??'').trim().isEmpty)return '분류 확인 필요';
            return null;
          }
          final candidates=rows.where((r)=>issue(r)==null).toList();
          final review=rows.where((r)=>issue(r)!=null).toList();
          final categories=candidates.map((r)=>r['category']!).toSet().toList()..sort();
          return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Container(padding:const EdgeInsets.all(12),
              decoration:BoxDecoration(color:const Color(0xffEAF0EE),borderRadius:BorderRadius.circular(6)),
              child:Text('마감재 저장본 v$revision · 발주 후보 ${candidates.length}건 · 확인 필요 ${review.length}건',
                style:const TextStyle(fontWeight:FontWeight.w600,color:teal))),
            if(rows.isEmpty) const Padding(padding:EdgeInsets.symmetric(vertical:20),
              child:Text('선정된 제품이 없습니다.')),
            for(final category in categories) ...[
              _heading(category),
              for(final row in candidates.where((r)=>r['category']==category))
                _line(row,scopeKeys.contains(_slotKey(row))?'분석/추가 구성':'선정 제품'),
            ],
            if(review.isNotEmpty) ...[
              _heading('확인 필요'),
              const Text('아래 제품은 바로 발주할 수 없는 후보입니다. 원본 마감재를 확인해 주세요.',
                style:TextStyle(fontSize:13,color:Color(0xff66736F))),
              for(final row in review)_line(row,issue(row)!),
            ],
            const SizedBox(height:8),
            const Text('후보 건수는 선정 위치의 개수이며 실제 발주 수량과 다릅니다.',
              style:TextStyle(fontSize:12,color:Color(0xff66736F))),
          ]);
        }),
      ]),
    );
  }

  Widget _heading(String text)=>Padding(padding:const EdgeInsets.only(top:16,bottom:6),
    child:Text(text,style:const TextStyle(fontSize:15,fontWeight:FontWeight.bold,color:teal)));

  Widget _line(Map<String,String> row,String status)=>Container(
    margin:const EdgeInsets.only(bottom:6),padding:const EdgeInsets.all(10),
    decoration:BoxDecoration(border:Border.all(color:border),borderRadius:BorderRadius.circular(6)),
    child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(_field(row,'품목','제품명 미등록'),style:const TextStyle(fontWeight:FontWeight.w600)),
        Text("${_field(row,'공간','공간 미지정')} · ${_field(row,'부위','부위 미지정')}",
          style:const TextStyle(fontSize:13)),
        for(final key in ['제조사','제품명 / 모델번호','규격','적용 위치','작업내용','특이사항','시공 특이사항'])
          if((row[key]??'').trim().isNotEmpty)
            Text('$key: ${row[key]}',style:const TextStyle(fontSize:13)),
      ])),
      const SizedBox(width:8),
      Text(status,style:const TextStyle(fontSize:12,color:Color(0xff66736F))),
    ]),
  );
}
