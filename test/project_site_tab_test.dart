import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/project/widget/project_site_tab.dart';
import 'package:hoho/service/site_photo_repository.dart';

class FakeSite implements SitePhotoRepository {
  final saved=<Map<String,dynamic>>[];
  @override
  Future<Map<String,dynamic>> estimateTrades(String project) async => {
    'source':'linked','trades':[{'trade':'철거','items':2},{'trade':'방수','items':1},{'trade':'주방가구(현장 미팅 이후 변동될 수 있습니다)','items':1}]
  };
  @override
  Future<List<Map<String,dynamic>>> load(String project,String trade,int offset) async=>[];
  @override
  Future<List<Map<String,dynamic>>> memos(String project,String trade) async =>
    saved.where((row)=>row['trade']==trade).toList();
  @override
  Future<void> addMemo(String project,String trade,String memo) async {
    saved.add({'trade':trade,'memo':memo,'created_at':'2026-12-29T00:00:00Z'});
  }
  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}

void main(){
  testWidgets('estimate trades select independent site memos and restore saved history',(tester) async{
    final repo=FakeSite();
    tester.view.physicalSize=const Size(1400,1000);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget app()=>MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:ProjectSiteTab(projectId:'p',repository:repo))));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('철거'),findsOneWidget);
    expect(find.byKey(const ValueKey('site-wide-layout')),findsOneWidget);
    expect(tester.getTopLeft(find.text('현장 메모')).dx,lessThan(tester.getTopLeft(find.text('현장 사진')).dx));
    expect((tester.getTopLeft(find.text('현장 메모')).dy-tester.getTopLeft(find.text('현장 사진')).dy).abs(),lessThan(16));
    expect(find.text('철거 (2)'),findsNothing);
    expect(find.text('주방가구'),findsOneWidget);
    expect(find.text('주방가구(현장 미팅 이후 변동될 수 있습니다)'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.tap(find.text('방수'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('메모 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'욕실 방수 확인');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('욕실 방수 확인'),findsOneWidget);
    expect(repo.saved.single['trade'],'방수');
    await tester.tap(find.text('철거'));
    await tester.pumpAndSettle();
    expect(find.text('욕실 방수 확인'),findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('방수'));
    await tester.pumpAndSettle();
    expect(find.text('욕실 방수 확인'),findsOneWidget);
    expect(find.text('현장 사진'),findsOneWidget);
    await tester.tap(find.text('욕실 방수 확인'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(540,900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('site-narrow-layout')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
