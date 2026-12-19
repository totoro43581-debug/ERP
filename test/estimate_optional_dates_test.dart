@TestOn("browser")
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/estimate/estimate_register_screen_web.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('예정일을 모두 생략하고 견적 저장', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map? saved;
    final db = await Supabase.initialize(
        url: 'https://test.invalid',
        publishableKey: 'sb_publishable_mock',
        authOptions: const FlutterAuthClientOptions(
            persistSession: false,
            autoRefreshToken: false,
            detectSessionInUri: false),
        httpClient: MockClient((r) async {
          if (r.url.path.endsWith('hoho_write')) {
            saved = jsonDecode(r.body)['actions'][0]['data'];
          }
          return http.Response('["id"]', 200,
              request: r, headers: {'content-type': 'application/json'});
        }));
    addTearDown(db.dispose);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: EstimateRegisterScreenWeb(onCancel: () {}))));
    await tester.pumpAndSettle();
    for(final width in [320.0,390.0,1200.0]){
      await tester.binding.setSurfaceSize(Size(width,1000));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
    }
    final fields = find.byType(TextField);
    final save = find.widgetWithText(ElevatedButton, '저장하기');
    expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
    await tester.enterText(fields.at(0), 'test');
    await tester.enterText(fields.at(1), '01012345678');
    await tester.enterText(fields.at(2), '32');
    await tester.enterText(fields.at(6), '주소');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved?['customerName'], 'test');
    expect(saved!['startDate'], isNull);
    expect(saved!['endDate'], isNull);
  });
}
