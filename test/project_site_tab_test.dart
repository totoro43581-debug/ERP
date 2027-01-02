import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/project/widget/project_site_tab.dart';
import 'package:hoho/service/site_photo_repository.dart';

class FakeSite implements SitePhotoRepository {
  final saved=<Map<String,dynamic>>[
    {'trade':'필름','memo':'기존 현장 기록','created_at':'2026-12-29T00:00:00Z'},
  ];
  Map<String,dynamic>? plan;
  @override
  Future<Map<String,dynamic>> estimateTrades(String project) async => plan??{
    'source':'linked','trades':[{'trade':'철거','items':2},{'trade':'방수','items':1},{'trade':'주방가구(현장 미팅 이후 변동될 수 있습니다)','items':1}]
  };
  @override
  Future<Map<String,List<Map<String,dynamic>>>> memoPreviews(String project) async{
    final grouped=<String,List<Map<String,dynamic>>>{};
    for(final row in saved.reversed){(grouped[row['trade'].toString()]??=[]).add(row);}
    return grouped;
  }
  @override
  Future<Map<String,List<Map<String,dynamic>>>> photoPreviews(String project) async=>{};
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
  testWidgets('photo viewer fits portrait and landscape without a fixed white canvas',(tester) async{
    tester.view.physicalSize=const Size(1000,700);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> open(double ratio) async{
      await tester.pumpWidget(MaterialApp(
        home:Scaffold(
          body:Builder(builder:(context){
            return TextButton(
              onPressed:()=>showDialog<void>(
                context:context,barrierColor:Colors.black87,
                builder:(_)=>SitePhotoViewer(
                  image:AspectRatio(aspectRatio:ratio,child:const ColoredBox(color:Colors.blue)),
                ),
              ),
              child:const Text('사진'),
            );
          }),
        ),
      ));
      await tester.tap(find.text('사진'));
      await tester.pumpAndSettle();
    }
    await open(0.75);
    final portrait=tester.getSize(find.byKey(const ValueKey('site-photo-zoom')));
    expect(portrait.width/portrait.height,closeTo(0.75,0.01));
    expect(portrait.width,lessThan(600));
    expect(portrait.height,lessThanOrEqualTo(652));
    expect(tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,Colors.transparent);
    await tester.tap(find.byTooltip('사진 닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(SitePhotoViewer),findsNothing);
    await open(1.5);
    final landscape=tester.getSize(find.byKey(const ValueKey('site-photo-zoom')));
    expect(landscape.width/landscape.height,closeTo(1.5,0.01));
    expect(landscape.width,lessThanOrEqualTo(952));
    expect(tester.takeException(),isNull);
    await tester.tap(find.byTooltip('사진 닫기'));
    await tester.pumpAndSettle();
  });

  testWidgets('all estimate and recorded trades show without selecting; memo saved to correct trade',(tester) async{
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
    expect(find.text('방수'),findsOneWidget);
    expect(find.text('주방가구'),findsOneWidget);
    expect(find.text('기존 현장 기록'),findsOneWidget);
    expect(find.text('철거 (2)'),findsNothing);
    expect(find.byType(ChoiceChip),findsNothing);
    expect(find.byKey(const ValueKey('site-wide-layout')),findsOneWidget);
    final waterproof=find.byKey(const ValueKey('site-trade:방수'));
    final demolition=find.byKey(const ValueKey('site-trade:철거'));
    expect(tester.getTopLeft(demolition).dy,tester.getTopLeft(waterproof).dy);
    expect(tester.getTopLeft(demolition).dx,lessThan(tester.getTopLeft(waterproof).dx));
    final waterproofInput=find.descendant(of:waterproof,matching:find.byType(TextField));
    final demolitionInput=find.descendant(of:demolition,matching:find.byType(TextField));
    await tester.enterText(demolitionInput,'아직 저장하지 않은 철거 메모');
    await tester.enterText(waterproofInput,'욕실 방수 확인');
    await tester.tap(find.byTooltip('방수 메모 저장'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(demolitionInput).controller!.text,'아직 저장하지 않은 철거 메모');
    expect(tester.widget<TextField>(waterproofInput).controller!.text,isEmpty);
    expect(find.text('욕실 방수 확인'),findsOneWidget);
    expect(repo.saved.last['trade'],'방수');
    expect(find.descendant(of:find.byKey(const ValueKey('site-trade:철거')),matching:find.text('욕실 방수 확인')),findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('욕실 방수 확인'),findsOneWidget);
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
  testWidgets('mapped site trades retain code keys and legacy records after label change',(tester) async{
    final repo=FakeSite();
    repo.plan={
      'source':'snapshot','catalog_revision':3,
      'trade_catalog':[
        {'code':'02','name':'철거','active':true},
        {'code':'11','name':'욕실','active':true},
        {'code':'13','name':'필름','active':true},
      ],
      'trades':[
        {'trade':'trade:02','trade_code':'02','items':1,'estimate_items':[
          {'code':'01-011','group':'철거','name':'보일러 바닥철거'}]},
        {'trade':'trade:11','trade_code':'11','items':1,'estimate_items':[
          {'code':'09-012','group':'거실욕실','name':'바닥타일 철거'}]},
      ],
    };
    tester.view.physicalSize=const Size(1400,1000);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:ProjectSiteTab(projectId:'p',repository:repo)))));
    await tester.pumpAndSettle();
    final bath=find.byKey(const ValueKey('site-trade:trade:11'));
    expect(bath,findsOneWidget);
    expect(find.byKey(const ValueKey('site-trade:trade:02')),findsOneWidget);
    expect(find.text('기존 현장 기록'),findsOneWidget);
    expect(find.text('기존 공정 기록'),findsOneWidget);
    await tester.tap(find.descendant(of:bath,matching:find.text('계약 품목 1건')));
    await tester.pumpAndSettle();
    expect(find.text('바닥타일 철거'),findsOneWidget);
    expect(find.text('보일러 바닥철거'),findsNothing);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of:bath,matching:find.byType(TextField)),'욕실 철거 완료');
    await tester.tap(find.byTooltip('욕실 메모 저장'));
    await tester.pumpAndSettle();
    expect(repo.saved.last['trade'],'trade:11');
    (repo.plan!['trade_catalog'] as List)[1]['name']='욕실공사';
    await tester.tap(find.text('새로고침'));
    await tester.pumpAndSettle();
    expect(bath,findsOneWidget);
    expect(find.text('욕실공사'),findsOneWidget);
    expect(find.text('욕실 철거 완료'),findsOneWidget);
    expect(find.text('기존 현장 기록'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

}
