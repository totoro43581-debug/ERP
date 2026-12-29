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
        projectId:'test-project', repository:repo, categoryLoader:() async => [],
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
