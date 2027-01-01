/// Read-only classification of estimate lines. Unspecified rooms require review.
enum MaterialScopeStatus { suggested, review, excluded }

class MaterialScope {
  final String code, group, name, category, part;
  final List<String> spaces;
  final MaterialScopeStatus status;
  const MaterialScope(this.code,this.group,this.name,this.category,this.part,this.spaces,this.status);
}

class MaterialSpacePlan {
  final List<String> rooms;
  final List<Map<String,String>> slots;
  const MaterialSpacePlan(this.rooms,this.slots);
}

/// Old library/product snapshots may still use the separate kitchen category.
/// Keep their stored identity; use this alias for grouping and presentation.
String materialCategory(String value)=>const {'주방','주방가구','신발장','붙박이장'}.contains(value)?'가구':value;

class EstimateMaterialAnalyzer {
  static List<List<MaterialScope>> grouped(Iterable<MaterialScope> scopes) {
    final groups=<String,List<MaterialScope>>{};
    for(final s in scopes) {
      if(s.status==MaterialScopeStatus.excluded) continue;
      final key=[s.category,s.part,s.status.name,...s.spaces].join('\u001f');
      (groups[key]??=<MaterialScope>[]).add(s);
    }
    return groups.values.toList();
  }

  /// Detect named spaces only. Never infer bedroom counts from area or quantity.
  static List<String> namedSpaces(String value) {
    var text=value.replaceAll(RegExp(r'\s+'),'');
    final result=<String>{};
    for(final room in ['거실 욕실','안방 욕실']){
      final compact=room.replaceAll(' ','');
      if(text.contains(compact)){result.add(room);text=text.replaceAll(compact,'');}
    }
    for(final room in ['현관','거실','주방','안방','복도','베란다','다용도실','드레스룸','작은방','큰방','서재','팬트리','발코니']){
      if(text.contains(room))result.add(room);
    }
    for(final match in RegExp(r'(?:침실|방)([1-9][0-9]*)(?![0-9]|개|칸)').allMatches(text)){
      result.add('방${match.group(1)}');
    }
    return result.toList();
  }

  static List<String> suggestedRooms(Iterable<MaterialScope> scopes)=>
    {for(final s in scopes)if(s.status!=MaterialScopeStatus.excluded)...s.spaces}.toList();

  static MaterialSpacePlan automaticPlan(Iterable<MaterialScope> scopes){
    return MaterialSpacePlan(suggestedRooms(scopes),[
      for(final group in grouped(scopes))
        if(group.first.status==MaterialScopeStatus.suggested&&group.first.category.isNotEmpty)
          for(final room in group.first.spaces)
            {'공간':room,'category':group.first.category,'부위':group.first.part},
    ]);
  }

  static List<(String,String)> materialEntries(Map rule){
    final raw=rule['materials'];
    if(raw is List)return [
      for(final e in raw.whereType<Map>())
        if((e['category']??'').toString().isNotEmpty&&(e['part']??'').toString().isNotEmpty)
          (materialCategory(e['category'].toString()),e['part'].toString()),
    ];
    final category=materialCategory((rule['category']??'').toString());
    final part=(rule['part']??'').toString();
    return category.isEmpty?[]:[(category,part)];
  }

  static List<MaterialScope> analyze(Iterable<Map<String,dynamic>> lines,{Map<String,dynamic> rules=const {}}) {
    final result = <MaterialScope>[];
    for(final line in lines) {
      final code = (line['code'] ?? '').toString();
      final group = (line['group'] ?? '').toString();
      final name = (line['name'] ?? '').toString();
      final g = group.replaceAll(RegExp(r'\s+'),'');
      final explicit=namedSpaces('$group $name ${line['space']??''} ${line['room']??''}');
      MaterialScope scope(String category,String part,List<String> spaces,MaterialScopeStatus status) =>
        MaterialScope(code,group,name,category,part,List.unmodifiable(spaces),status);
      const review = MaterialScopeStatus.review;
      const suggested = MaterialScopeStatus.suggested;
      const excluded = MaterialScopeStatus.excluded;
      final status=explicit.isEmpty?review:suggested;
      if(line['isExcluded']==true || line['isExcluded']=='true'){
        result.add(scope('','',[],excluded));
        continue;
      }
      final rule=rules[code];
      if(rule is Map){
        final mode=rule['mode'];
        if(mode=='none'){
          result.add(scope('','',[],excluded));
          continue;
        }
        if(mode=='fixed'||mode=='choose'){
          final rooms=mode=='fixed'?List<String>.from(rule['rooms'] as List):explicit;
          final entries=materialEntries(rule);
          final state=mode=='fixed'&&rooms.isNotEmpty?suggested:review;
          if(entries.isEmpty){result.add(scope('','',rooms,state));}
          else{for(final (category,part) in entries){result.add(scope(category,part,rooms,state));}}
          continue;
        }
      }
      if(g.contains('철거') || g.contains('보양') || g.endsWith('서비스') ||
          g.contains('폐기물') || g.contains('청소')) {
        result.add(scope('','',[],excluded));
      } else if(g=='중문') {
        result.add(scope('중문','중문',['현관'],suggested));
      } else if(g=='가구'||g.startsWith('주방가구')||g=='주방'||g=='신발장'||g=='붙박이장'||g=='일반가구') {
        final shoe=g=='신발장'||name.contains('신발장');
        final closet=g=='붙박이장'||name.contains('붙박이장');
        final kitchen=g.startsWith('주방가구')||g=='주방'||name.contains('싱크대')||name.contains('싱크볼')||name.contains('주방가구');
        final rooms=shoe?['현관']:kitchen?['주방']:explicit;
        final part=shoe?'신발장':closet?'붙박이장':name.contains('후드')?'후드':name.trim().isEmpty?'가구':name;
        result.add(scope('가구',part,rooms,rooms.isEmpty?review:suggested));
      } else if(g=='도배'||g=='도배지') {
        result.add(scope('도배지','벽·천장',explicit,status));
      } else if(g=='바닥'||g=='바닥재'||g=='바닥시공') {
        result.add(scope('바닥재','바닥',explicit,status));
      } else if(g=='주방/현관타일') {
        result.add(scope('타일','벽',['주방'],review));
        result.add(scope('타일','바닥',['현관'],review));
      } else if(g=='거실욕실' || g=='안방욕실') {
        final room=g=='거실욕실'?'거실 욕실':'안방 욕실';
        if(name.contains('타일')){
          result.add(scope('타일','벽',[room],review));
          result.add(scope('타일','바닥',[room],review));
        }else{
          result.add(scope(room,name,[room],suggested));
        }
      } else if(g.contains('필름')) {
        result.add(scope('필름',name,explicit,status));
      } else if(g.contains('조명')) {
        result.add(scope('조명',name,explicit,status));
      } else if(g=='베란다타일') {
        result.add(scope('타일','바닥',['베란다'],suggested));
      } else if(g.contains('타일')) {
        result.add(scope('타일',name,explicit,status));
      } else {
        result.add(scope('기타',name,explicit,review));
      }
    }
    return result;
  }
}
