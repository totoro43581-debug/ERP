@TestOn('browser')
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/estimate/estimate_form_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_amount.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('PDF 24개 공종과 412개 품목 검산', () {
    final draft = EstimateDraft();
    expect(draft.groups.length, 24);
    expect(draft.total, 0);
    final lines = draft.groups.values.expand((v) => v);
    expect(lines.map((v) => v.code).toSet().length, 412);
    for (final line in lines) {
      line.quantity = line.code == '23-004' ? 445 : 1;
    }
    expect(draft.total, 252167139);
    expect(EstimateDraft(draft.toMap()['estimateLines']).total, draft.total);
  });
  testWidgets('품목 수량, 직접 입력, 저장 및 재조회', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1250, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final record = <String, dynamic>{'customerName': 'Test'};
    final db = await Supabase.initialize(
        url: 'https://test.invalid',
        publishableKey: 'sb_publishable_mock',
        authOptions: const FlutterAuthClientOptions(
            persistSession: false,
            autoRefreshToken: false,
            detectSessionInUri: false),
        httpClient: MockClient((r) async {
          if (jsonDecode(r.body)['kind'] == 'users') {
            return http.Response(
                jsonEncode([
                  {
                    'id': 'm',
                    'payload': {'displayName': 'Manager', 'isActive': true}
                  }
                ]),
                200,
                request: r,
                headers: {'content-type': 'application/json'});
          }
          final write = r.url.path.endsWith('hoho_write');
          if (write) record.addAll(jsonDecode(r.body)['actions'][0]['data']);
          return http.Response.bytes(
              utf8.encode(jsonEncode(write
                  ? ['x']
                  : [
                      {'id': 'x', 'payload': record}
                    ])),
              200,
              request: r,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }));
    addTearDown(db.dispose);
    Future<void> open() async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: EstimateFormScreenWeb(
                  key: UniqueKey(), estimateId: 'x', onBack: () {}))));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('공간별 견적합계'), findsOneWidget);
    expect(find.text('담당 매니저명'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manager').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'UBR');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('수량 증가'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('직접 입력 행 추가'));
    await tester.pumpAndSettle();
    final custom = find.byWidgetPredicate((w)=>w is TextField && ['소분류','단위','단가'].contains(w.decoration?.hintText));
    await tester.enterText(custom.at(0), '추가 작업');
    await tester.enterText(custom.at(1), 'm');
    await tester.enterText(custom.at(2), '20000');
    await tester.enterText(find.byType(TextField).last, '1.5');
    await tester.pumpAndSettle();
    expect(find.text('1,000,000원'), findsWidgets);
    await tester.tap(find.text('견적 저장'));
    await tester.pumpAndSettle();
    expect(record['managerUid'], 'm');
    expect(record['managerName'], 'Manager');
    expect(find.text('추가 작업'), findsWidgets);
    expect(record['estimateTotal'], 1000000);
    await tester.binding.setSurfaceSize(const Size(390, 800));
    await open();
    expect(find.text('1,000,000원'), findsWidgets);
    await tester.tap(find.widgetWithText(TextButton, '1,000,000원'));
    await tester.pumpAndSettle();
    expect(find.text('공간별 견적합계'), findsOneWidget);
    Navigator.of(tester.element(find.text('공간별 견적합계'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. 철거').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
