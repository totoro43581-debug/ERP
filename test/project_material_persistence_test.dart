import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/project/widget/project_material_tab.dart';
import 'package:hoho/screen/project/widget/project_order_tab.dart';
import 'package:hoho/screen/project/widget/material_proposal_dialog.dart';
import 'package:hoho/service/project_material_repository.dart';
import 'package:hoho/service/estimate_material_analyzer.dart';
import 'package:hoho/screen/project/widget/estimate_material_analysis_dialog.dart';

class FakeMaterials implements ProjectMaterialRepository {
  Map<String,dynamic> data = {
    'revision': 1,
    'rooms': ['현관'],
    'rows': [
      {'id':'existing','공간':'현관','category':'중문','부위':'중문',
       '품목':'기존 중문','작업내용':'문틀 전체','특이사항':'보존 메모'}
    ],
    'material_scopes': [],
    'excluded_slots': [],
  };
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  bool fail = false;
  int saves = 0;

  Map<String,dynamic> copy(Map<String,dynamic> value) =>
      Map<String,dynamic>.from(jsonDecode(jsonEncode(value)) as Map);

  @override
  Future<Map<String,dynamic>> load(String projectId) async => copy(data);

  @override
  Future<int> save(String projectId, int revision,
      List<Map<String,String>> rows, List<String> rooms, {
      required List<Map<String,String>> scopes,
      required List<String> excludedSlots,
    }) async {
    saves++;
    if (fail) throw StateError('save failed');
    if (revision != data['revision']) throw StateError('revision conflict');
    data = copy({'revision':revision+1,'rows':rows,'rooms':rooms,
      'material_scopes':scopes,'excluded_slots':excludedSlots});
    return revision+1;
  }
}

void main() {
  testWidgets('simple order registration passes saved material index and reloads stored record',(tester) async{
    final repo=FakeMaterials();
    repo.data['vendors']=[{'id':'vendor-1','name':'테스트 거래처'}];
    repo.data['orders']=[];
    Map<String,dynamic>? received;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:ProjectOrderTab(projectId:'test-project',loadMaterials:repo.load,
        registerOrder:(params) async{
          received=Map<String,dynamic>.from(params);
          repo.data['orders']=[{'product_id':'existing','room_name':'현관','category':'중문','part_name':'중문',
            'material':(repo.data['rows'] as List).first,'vendor_name':'테스트 거래처',
            'quantity':params['order_quantity'],'unit':params['order_unit'],'memo':params['order_memo']}];
        }),
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('발주 등록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(find.textContaining('거래처, 양수 수량'),findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 거래처').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'2.5');
    await tester.enterText(find.byType(TextFormField).at(1),'EA');
    await tester.enterText(find.byType(TextFormField).at(2),'납품 확인');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(received?['expected_revision'],1);
    expect(received?['source_index'],0);
    expect(received?['vendor_key'],'vendor-1');
    expect(received?['order_quantity'],2.5);
    expect(received?['estimate_code'],'');
    expect(received?['estimate_group'],'');
    expect(find.text('등록된 발주 내역 · 1건'),findsOneWidget);
    expect(find.text('등록 완료'),findsOneWidget);
    expect(find.text('발주 등록'),findsNothing);
    expect(repo.saves,0);
  });

  testWidgets('procurement narrows vendors for an exact contract material slot without assigning automatically',(tester) async{
    final repo=FakeMaterials();
    repo.data['vendors']=[
      {'id':'a','name':'중문 업체 A','category':'중문'},
      {'id':'b','name':'중문 업체 B','category':'중문'},
      {'id':'c','name':'철거 업체','category':'철거'},
    ];
    repo.data['estimate_lines']=[{'code':'05-001','group':'중문','name':'중문 설치'}];
    repo.data['source_estimate_id']='estimate-1';
    repo.data['trade_catalog']={
      'revision':3,'groups':[{'code':'09','name':'중문','aliases':['중문'],'active':true}],
      'item_rules':{'05-001':{'mode':'fixed','rooms':['현관'],'category':'중문','part':'중문','tradeCode':'09','vendorIds':['b']}},
    };
    var saves=0;
    Map<String,dynamic>? received;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:ProjectOrderTab(projectId:'test-project',loadMaterials:repo.load,registerOrder:(p)async{saves++;received=p;}),
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('발주 등록'));
    await tester.pumpAndSettle();
    expect(find.text('중문 설치 · 중문'),findsOneWidget);
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(find.textContaining('거래처, 양수 수량'),findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('중문 업체 A'),findsNothing);
    expect(find.text('철거 업체'),findsNothing);
    expect(find.text('중문 업체 B'),findsWidgets);
    await tester.tap(find.text('중문 업체 B').last);
    await tester.pumpAndSettle();
    expect(saves,0);
    await tester.enterText(find.byType(TextFormField).at(0),'1');
    await tester.enterText(find.byType(TextFormField).at(1),'EA');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(saves,1);
    expect(received?['estimate_code'],'05-001');
    expect(received?['estimate_group'],'중문');
    expect(received?['expected_catalog_revision'],3);
    expect(received?['expected_estimate_id'],'estimate-1');
    expect(tester.takeException(),isNull);
  });

  test('order matching never guesses another room or discards an ambiguous matching item',(){
    final source=<String,dynamic>{
      'estimate_lines':[
        {'code':'05-001','group':'중문','name':'중문 A'},
        {'code':'05-002','group':'중문','name':'중문 B'},
        {'code':'05-003','group':'중문','name':'중문 C'},
      ],
      'trade_catalog':{
        'groups':[{'code':'09','name':'중문','aliases':['중문'],'active':true}],
        'item_rules':{
          '05-001':{'mode':'fixed','rooms':['현관'],'category':'중문','part':'중문','vendorIds':['a']},
          '05-002':{'mode':'fixed','rooms':['안방'],'category':'중문','part':'중문','vendorIds':['b']},
          '05-003':{'mode':'choose','rooms':[],'category':'중문','part':'중문','vendorIds':['missing']},
        },
      },
    };
    final vendors=<Map<String,dynamic>>[
      {'id':'a','name':'A','category':'중문'},
      {'id':'b','name':'B','category':'중문'},
    ];
    final matches=orderVendorMatches({'공간':'현관','category':'중문','부위':'중문'},source,vendors);
    expect(matches.map((m)=>m.code),['05-001','05-003']);
    expect(matches.first.exact,isTrue);
    expect(matches.first.vendors.single['id'],'a');
    expect(matches.last.exact,isFalse);
    expect(matches.last.vendors,isEmpty);
    expect(orderVendorMatches({'공간':'현관','category':'필름','부위':'문틀'},source,vendors),isEmpty);
  });

  testWidgets('procurement reads saved material candidates without creating orders', (tester) async {
    final repo=FakeMaterials();
    repo.data['rows']=[
      {'id':'a','공간':'현관','category':'중문','부위':'중문','품목':'선정 중문','작업내용':'문틀 전체'},
      {'id':'b','공간':'현관','category':'타일','부위':'바닥','품목':'제외 타일'},
      {'공간':'현관','category':'조명','부위':'천장','품목':'샘플 조명'},
      {'id':'c','공간':'미지정','category':'필름','부위':'창틀','품목':'공간 미확정 필름'},
    ];
    repo.data['excluded_slots']=[jsonEncode(['현관','타일','바닥'])];
    var reads=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:ProjectOrderTab(projectId:'test-project',loadMaterials:(id) async{
        reads++;
        expect(id,'test-project');
        return repo.load(id);
      }),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('마감재 저장본 v1 · 발주 후보 1건 · 확인 필요 3건'),findsOneWidget);
    expect(find.text('선정 중문'),findsOneWidget);
    expect(find.text('작업내용: 문틀 전체'),findsOneWidget);
    expect(find.text('제외된 선정 항목'),findsOneWidget);
    expect(find.text('테스트 제품'),findsOneWidget);
    expect(find.text('적용 공간 확인 필요'),findsOneWidget);
    expect(repo.saves,0);
    repo.data['revision']=2;
    await tester.tap(find.text('저장된 마감재 새로고침'));
    await tester.pumpAndSettle();
    expect(find.text('마감재 저장본 v2 · 발주 후보 1건 · 확인 필요 3건'),findsOneWidget);
    expect(reads,2);
    expect(repo.saves,0);
  });

  test('print proposal uses escaped stored selections, pending slots and safe image URLs', () {
    final proposal=MaterialProposalDialog(projectName:'<현장> & 고객',revision:3,dirty:false,
      rooms:const ['현관'],
      slots:const [
        {'공간':'현관','category':'중문','부위':'중문'},
        {'공간':'현관','category':'가구','부위':'신발장'},
      ],
      rows:const [
        {'id':'a','공간':'현관','category':'중문','부위':'중문','품목':'화이트',
         '작업내용':'<script>alert(1)</script>','특이사항':'문틀 & 창틀','imagePath':'a.jpg'},
        {'id':'b','공간':'별도','category':'기타','부위':'손잡이','품목':'손잡이','imagePath':'b.jpg'},
      ]);
    final output=proposal.printHtml(imageUrls:{
      'a.jpg':'https://example.com/a.jpg?x=1&y=2',
      'b.jpg':'javascript:alert(2)',
    });
    expect(output,contains('&lt;현장&gt; &amp; 고객'));
    expect(output,contains('저장본 v3'));
    expect(output,contains('선정 1 / 2 · 미선정 1 · 구성 외 1'));
    expect(output,contains('현관 · 1/2 선정'));
    expect(output,contains('미선정'));
    expect(output,contains('구성 외 / 위치 확인 필요'));
    expect(output,contains('&lt;script&gt;alert(1)&lt;&#47;script&gt;'));
    expect(output,contains('문틀 &amp; 창틀'));
    expect(output,contains('https:'));
    expect(output,contains('x=1&amp;y=2'));
    expect(output,isNot(contains('javascript:alert(2)')));
    expect(output,contains('이미지 확인 필요'));
    expect(output,contains('@page{size:A4'));
    expect(output,contains('window.print()'));
  });

  Future<void> open(WidgetTester tester, FakeMaterials repo, MaterialDraft draft) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: ProjectMaterialTab(key: ObjectKey(draft), draft: draft,
        projectId:'test-project', projectName:'검증 프로젝트', repository:repo, categoryLoader:() async => [],
        analysisLoader:(context,id,rooms) async => [
          {'공간':'현관','category':'필름','부위':'창틀'},
        ]),
    ))));
    await tester.pumpAndSettle();
  }

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton,'저장'));

  testWidgets('analysis and exclusion persist on a fresh draft with existing notes',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeMaterials();
    final first = MaterialDraft();
    await open(tester,repo,first);
    expect(saveButton(tester).onPressed,isNull);
    expect(find.textContaining('보존 메모'),findsOneWidget);
    await tester.tap(find.text('견적 공간 분석'));
    await tester.pumpAndSettle();
    expect(find.text('필름 · 창틀'),findsOneWidget);
    expect(saveButton(tester).onPressed,isNotNull);
    final tile = find.ancestor(of:find.text('타일 · 바닥'),matching:find.byType(ListTile));
    await tester.tap(find.descendant(of:tile,matching:find.text('제외')));
    await tester.pumpAndSettle();
    expect(find.text('타일 · 바닥'),findsNothing);
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(repo.saves,1);
    expect(repo.data['revision'],2);
    expect(saveButton(tester).onPressed,isNull);
    final reopened = MaterialDraft();
    await open(tester,repo,reopened);
    expect(find.text('필름 · 창틀'),findsOneWidget);
    expect(find.text('타일 · 바닥'),findsNothing);
    expect(find.textContaining('보존 메모'),findsOneWidget);
    expect(reopened.rows.single['작업내용'],'문틀 전체');
    expect(reopened.rooms,['현관']);
    expect(reopened.revision,2);
    expect(saveButton(tester).onPressed,isNull);
  });

  testWidgets('reassigning a selected product preserves destination work notes',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeMaterials();
    repo.data['rooms'] = ['현관','거실'];
    repo.data['rows'] = [
      {'id':'source','공간':'현관','category':'도배지','부위':'벽',
       '품목':'기존 도배지','작업내용':'현관 작업','특이사항':'현관 메모',
       '시공 특이사항':'현관 시공'},
      {'id':'target','공간':'거실','category':'도배지','부위':'벽',
       '품목':'교체 대상','작업내용':'거실 작업','특이사항':'거실 메모'},
    ];
    final draft = MaterialDraft()..category='도배지';
    await open(tester,repo,draft);
    await tester.tap(find.text('자재별 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('공간 변경').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile,'거실'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'교체'));
    await tester.pumpAndSettle();
    expect(draft.rows.length,2);
    expect(draft.rows.every((r)=>r['id']=='source'),isTrue);
    final living=draft.rows.singleWhere((r)=>r['공간']=='거실');
    expect(living['작업내용'],'거실 작업');
    expect(living['특이사항'],'거실 메모');
    expect(living.containsKey('시공 특이사항'),isFalse);
    expect(draft.rows.singleWhere((r)=>r['공간']=='현관')['시공 특이사항'],'현관 시공');
    expect(draft.rows.singleWhere((r)=>r['공간']=='현관')['작업내용'],'현관 작업');
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    final reopened=MaterialDraft();
    await open(tester,repo,reopened);
    expect(reopened.rows.singleWhere((r)=>r['공간']=='거실')['특이사항'],'거실 메모');
    expect(saveButton(tester).onPressed,isNull);
  });

  testWidgets('proposal shows stored room selection, pending slots and work notes', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo=FakeMaterials();
    repo.data['excluded_slots']=[jsonEncode(['현관','타일','바닥'])];
    repo.data['material_scopes']=[{'공간':'현관','category':'특수 마감','부위':'손잡이'}];
    final row=(repo.data['rows'] as List).single as Map;
    row['규격']='900 x 2100';
    row['제품명 / 모델번호']='MODEL-01';
    final draft=MaterialDraft();
    await open(tester,repo,draft);
    await tester.tap(find.text('제안서 미리보기'));
    await tester.pumpAndSettle();
    final dialog=find.byType(AlertDialog);
    Finder inDialog(String value)=>find.descendant(of:dialog,matching:find.text(value));
    expect(inDialog('검증 프로젝트'),findsOneWidget);
    expect(inDialog('저장본 v1 · 검토용 초안'),findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'인쇄 / PDF 저장')).onPressed,isNotNull);
    expect(inDialog('선정 1 / 4 · 미선정 3 · 구성 외 0'),findsOneWidget);
    expect(inDialog('작업내용: 문틀 전체'),findsOneWidget);
    expect(inDialog('특이사항: 보존 메모'),findsOneWidget);
    expect(inDialog('규격: 900 x 2100'),findsOneWidget);
    expect(inDialog('타일 · 바닥'),findsNothing);
    expect(inDialog('특수 마감 · 손잡이'),findsOneWidget);
    expect(repo.saves,0);
    await tester.tap(inDialog('닫기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('견적 공간 분석'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('제안서 미리보기'));
    await tester.pumpAndSettle();
    expect(inDialog('미저장 변경 포함 · 검토용 초안'),findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'인쇄 / PDF 저장')).onPressed,isNull);
    expect(inDialog('선정 1 / 5 · 미선정 4 · 구성 외 0'),findsOneWidget);
    expect(repo.saves,0);
  });

  testWidgets('new project derives only named estimate rooms and saves configuration', (tester) async{
    tester.view.physicalSize=const Size(1400,1200);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo=FakeMaterials();
    repo.data={'revision':0,'rows':[],'rooms':[],'material_scopes':[],'excluded_slots':[]};
    var reads=0;
    Future<void> show(MaterialDraft draft) async{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
        ProjectMaterialTab(key:ObjectKey(draft),draft:draft,projectId:'p',repository:repo,
          categoryLoader:() async=>['주방','가구'],
          estimateSourceLoader:(_) async{
            reads++;
            return EstimateSpaceSource(EstimateMaterialAnalyzer.analyze([
              {'group':'주방가구','name':'싱크대'},
              {'group':'거실욕실','name':'양변기'},
              {'group':'도배','name':'32평'},
            ]));
          }),
      ))));
      await tester.pumpAndSettle();
    }
    final draft=MaterialDraft();
    await show(draft);
    expect(draft.rooms.toSet(),{'주방','거실 욕실'});
    expect(draft.rooms,isNot(contains('방1')));
    expect(draft.rooms,isNot(contains('안방 욕실')));
    expect(find.text('가구 · 싱크대'),findsOneWidget);
    expect(repo.saves,0);
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(repo.saves,1);
    final reopened=MaterialDraft();
    await show(reopened);
    expect(reads,1);
    expect(reopened.rooms,draft.rooms);
    expect(saveButton(tester).onPressed,isNull);
  });

  testWidgets('estimate review removes unused default rooms only on apply and keeps saved furniture', (tester) async{
    tester.view.physicalSize=const Size(1400,1200);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo=FakeMaterials();
    repo.data['rooms']=['주방','현관','방3','안방 욕실'];
    repo.data['rows']=[
      {'id':'old-kitchen','공간':'주방','category':'주방','부위':'싱크대','품목':'기존 주방 제품','작업내용':'기존 메모'},
    ];
    final draft=MaterialDraft();
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
      ProjectMaterialTab(draft:draft,projectId:'p',repository:repo,categoryLoader:() async=>['주방','가구'],
        estimateSourceLoader:(_) async=>EstimateSpaceSource(EstimateMaterialAnalyzer.analyze([
          {'group':'중문','name':'중문'},
          {'group':'거실욕실','name':'양변기'},
        ]))),
    ))));
    await tester.pumpAndSettle();
    expect(draft.rooms,contains('방3'));
    await tester.tap(find.text('견적 공간 분석'));
    await tester.pumpAndSettle();
    expect(draft.rooms,contains('방3'));
    await tester.tap(find.text('선택 항목 적용'));
    await tester.pumpAndSettle();
    expect(draft.rooms.toSet(),{'현관','거실 욕실','주방'});
    expect(draft.rows.single['category'],'주방');
    expect(draft.rows.single['작업내용'],'기존 메모');
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(repo.saves,1);
    expect((repo.data['rows'] as List).single['category'],'주방');
  });

  testWidgets('failed save retains analysis and permits retry', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeMaterials()..fail=true;
    final draft = MaterialDraft();
    await open(tester,repo,draft);
    await tester.tap(find.text('견적 공간 분석'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(draft.revision,1);
    expect(find.text('필름 · 창틀'),findsOneWidget);
    expect(saveButton(tester).onPressed,isNotNull);
    repo.fail=false;
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(repo.saves,2);
    expect(draft.revision,2);
    expect(saveButton(tester).onPressed,isNull);
  });
}
