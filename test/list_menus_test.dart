import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hoho/screen/reception/reception_list_screen_web.dart';
import 'package:hoho/screen/consultation/consultation_list_screen_web.dart';
import 'package:hoho/screen/estimate/estimate_list_screen_web.dart';
import 'package:hoho/screen/project/project_list_screen_web.dart';

void main() {
  testWidgets('네 메뉴의 숨은 열과 가로 스크롤 검사', (tester) async {
    final db = await Supabase.initialize(
        url: 'https://test.invalid',
        publishableKey: 'sb_publishable_mock',
        authOptions: const FlutterAuthClientOptions(
            persistSession: false,
            autoRefreshToken: false,
            detectSessionInUri: false),
        httpClient: MockClient((request) async => http.Response(
            jsonEncode([
              {
                'id': 'x',
                'payload': {
                  'customerName': 'Alice',
                  'project': 'ABC',
                  'managerName': 'Kim',
                  'status': 'contract',
                  'memo': 'secret',
                  'area1': '32',
                  'startDate': {'_hoho_date': '2026-12-01T08:00:00Z'},
                  'estimateTitle': 'Interior'
                }
              }
            ]),
            200,
            request: request,
            headers: {'content-type': 'application/json'})));
    addTearDown(db.dispose);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final menu in [
      const ReceptionListScreenWeb(),
      const ConsultationListScreenWeb(),
      const EstimateListScreenWeb(),
      const ProjectListScreenWeb()
    ]) {
      await tester.binding.setSurfaceSize(const Size(390, 800));
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: menu)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('숨은 열 펼치기'));
      await tester.pumpAndSettle();
      if (menu is EstimateListScreenWeb) {
        expect(find.text('32'), findsOneWidget);
        expect(find.text('2026-12-01'), findsOneWidget);
      }
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('secret'), findsNothing);
      expect(
          find.byWidgetPredicate((w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal),
          findsNothing);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(1920, 900));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.add_circle_outline), findsNothing);
      expect(find.byIcon(Icons.remove_circle_outline), findsNothing);
      if (menu is EstimateListScreenWeb) {
        expect(find.text('32'), findsOneWidget);
        expect(find.text('2026-12-01'), findsOneWidget);
      }
      expect(find.text('Alice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
