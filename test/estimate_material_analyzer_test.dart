import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/service/estimate_material_analyzer.dart';

void main() {
  List<MaterialScope> analyze(String group,String name,{bool excluded=false}) =>
    EstimateMaterialAnalyzer.analyze([{'code':'1','group':group,'name':name,'isExcluded':excluded}]);
  test('entry door suggests entrance',(){
    final s=analyze('중문','비대칭 양개 도어').single;
    expect(s.spaces,['현관']);
    expect(s.status,MaterialScopeStatus.suggested);
  });
  test('area based wallpaper requires review',(){
    final s=analyze('도배','24~29평').single;
    expect(s.spaces,isEmpty);
    expect(s.status,MaterialScopeStatus.review);
  });
  test('excluded items and demolition do not create selections',(){
    expect(analyze('중문','도어',excluded:true).single.status,MaterialScopeStatus.excluded);
    expect(analyze('바닥철거','강마루').single.status,MaterialScopeStatus.excluded);
  });
  test('combined tile scope requires confirmation for both locations',(){
    final s=analyze('주방/현관타일','24평미만');
    expect(s.map((x)=>x.spaces.single),['주방','현관']);
    expect(s.every((x)=>x.status==MaterialScopeStatus.review),isTrue);
  });
  test('explicit rooms are derived without inventing bedrooms or bathrooms',(){
    final scopes=EstimateMaterialAnalyzer.analyze([
      {'group':'거실욕실','name':'양변기'},
      {'group':'도배','name':'안방 및 방2'},
      {'group':'중문','name':'중문'},
      {'group':'안방욕실','name':'타일','isExcluded':true},
      {'group':'바닥','name':'32평'},
    ]);
    final plan=EstimateMaterialAnalyzer.automaticPlan(scopes);
    expect(plan.rooms.toSet(),{'거실 욕실','안방','방2','현관'});
    expect(plan.rooms, isNot(contains('안방 욕실')));
    expect(plan.rooms, isNot(contains('방1')));
    expect(EstimateMaterialAnalyzer.namedSpaces('침실3개 도배'),isEmpty);
    expect(plan.slots.any((s)=>s['category']=='바닥재'),isFalse);
  });
  test('shoe cabinet, wardrobe and kitchen belong to furniture',(){
    expect(analyze('가구','신발장').single.category,'가구');
    expect(analyze('가구','신발장').single.spaces,['현관']);
    expect(analyze('가구','붙박이장').single.spaces,isEmpty);
    expect(analyze('가구','안방 붙박이장').single.spaces,['안방']);
    final kitchen=analyze('주방가구(현장 미팅 이후 변동될 수 있습니다)','후드').single;
    expect(kitchen.category,'가구');
    expect(kitchen.spaces,['주방']);
    expect(materialCategory('주방'),'가구');
  });
  test('saved item rules override defaults by stable code and do not revive excluded lines',(){
    final rules={
      '07-003':{'mode':'fixed','rooms':['드레스룸'],'category':'가구','part':'수납장'},
      '07-001':{'mode':'choose','rooms':[],'category':'가구','part':'붙박이장'},
      '08-001':{'mode':'none','rooms':[],'category':'','part':''},
      '01-003':{'mode':'fixed','rooms':['거실'],'category':'','part':''},
    };
    final scopes=EstimateMaterialAnalyzer.analyze([
      {'code':'07-003','group':'가구','name':'신발장'},
      {'code':'07-001','group':'가구','name':'붙박이장'},
      {'code':'08-001','group':'주방가구','name':'EP마감'},
      {'code':'01-003','group':'철거','name':'거실확장'},
      {'code':'07-003','group':'가구','name':'신발장','isExcluded':true},
    ],rules:rules);
    final plan=EstimateMaterialAnalyzer.automaticPlan(scopes);
    expect(plan.rooms.toSet(),{'드레스룸','거실'});
    expect(plan.slots,[{'공간':'드레스룸','category':'가구','부위':'수납장'}]);
    expect(scopes[1].status,MaterialScopeStatus.review);
    expect(scopes[2].status,MaterialScopeStatus.excluded);
    expect(scopes.last.status,MaterialScopeStatus.excluded);
  });
  test('unknown trade remains visible for review',(){
    expect(analyze('신규 공정','품목').single.status,MaterialScopeStatus.review);
  });
}
