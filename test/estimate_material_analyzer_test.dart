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
  test('unknown trade remains visible for review',(){
    expect(analyze('신규 공정','품목').single.status,MaterialScopeStatus.review);
  });
}
