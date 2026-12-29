/// Read-only classification of estimate lines. Suggestions require user review.
enum MaterialScopeStatus { suggested, review, excluded }

class MaterialScope {
  final String code, group, name, category, part;
  final List<String> spaces;
  final MaterialScopeStatus status;
  const MaterialScope(this.code,this.group,this.name,this.category,this.part,this.spaces,this.status);
}

class EstimateMaterialAnalyzer {
  /// Group equivalent selection requirements, not individual product options.
  static List<List<MaterialScope>> grouped(Iterable<MaterialScope> scopes) {
    final groups=<String,List<MaterialScope>>{};
    for(final s in scopes) {
      if(s.status==MaterialScopeStatus.excluded) continue;
      final key=[s.category,s.part,s.status.name,...s.spaces].join('\u001f');
      (groups[key]??=<MaterialScope>[]).add(s);
    }
    return groups.values.toList();
  }

  static List<MaterialScope> analyze(Iterable<Map<String,dynamic>> lines) {
    final result = <MaterialScope>[];
    for(final line in lines) {
      final code = (line['code'] ?? '').toString();
      final group = (line['group'] ?? '').toString();
      final name = (line['name'] ?? '').toString();
      final g = group.replaceAll(RegExp(r'\s+'),'');
      MaterialScope scope(String category,String part,List<String> spaces,MaterialScopeStatus status) =>
        MaterialScope(code,group,name,category,part,List.unmodifiable(spaces),status);
      const review = MaterialScopeStatus.review;
      const suggested = MaterialScopeStatus.suggested;
      const excluded = MaterialScopeStatus.excluded;
      if(line['isExcluded']==true || line['isExcluded']=='true' ||
          g.contains('철거') || g.contains('보양') || g=='안심서비스' ||
          g.contains('폐기물') || g.contains('청소')) {
        result.add(scope('','',[],excluded));
      } else if(g=='중문') {
        result.add(scope('중문','중문',['현관'],suggested));
      } else if(g=='가구' && name.contains('신발장')) {
        result.add(scope('가구','신발장',['현관'],suggested));
      } else if(g=='가구') {
        result.add(scope('가구',name,[],review));
      } else if(g=='도배') {
        result.add(scope('도배지','벽·천장',[],review));
      } else if(g=='바닥') {
        result.add(scope('바닥재','바닥',[],review));
      } else if(g=='주방/현관타일') {
        result.add(scope('타일','벽',['주방'],review));
        result.add(scope('타일','바닥',['현관'],review));
      } else if(g=='거실욕실' || g=='안방욕실') {
        final room=g=='거실욕실'?'거실 욕실':'안방 욕실';
        result.add(scope(room,name,[room],review));
        if(name.contains('타일')) {
          result.add(scope('타일','벽',[room],review));
          result.add(scope('타일','바닥',[room],review));
        }
      } else if(g.startsWith('주방가구')) {
        result.add(scope('주방',name.contains('후드')?'후드':name,['주방'],suggested));
      } else if(g.contains('필름')) {
        result.add(scope('필름',name,[],review));
      } else if(g.contains('조명')) {
        result.add(scope('조명',name,[],review));
      } else if(g=='베란다타일') {
        result.add(scope('타일','바닥',['베란다'],suggested));
      } else if(g.contains('타일')) {
        result.add(scope('타일',name,[],review));
      } else {
        result.add(scope('기타',name,[],review));
      }
    }
    return result;
  }
}
