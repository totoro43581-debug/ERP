import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/project/widget/project_material_tab.dart';
import 'package:hoho/service/project_material_repository.dart';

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
    expect(inDialog('선정 1 / 5 · 미선정 4 · 구성 외 0'),findsOneWidget);
    expect(repo.saves,0);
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
