import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hoho/screen/reception/reception_register_screen_web.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('상담 배정 필수, 현장 및 디자인 해제, 예정일 없이 저장', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1500, 4200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map? saved;
    final db = await Supabase.initialize(
        url: 'https://example.supabase.co',
        publishableKey: 'test',
        authOptions: const FlutterAuthClientOptions(
            persistSession: false, autoRefreshToken: false, detectSessionInUri: false),
        httpClient: MockClient((r) async {
          final body = jsonDecode(r.body);
          final user = body['kind'] == 'users';
          final write = r.url.path.endsWith('hoho_write');
          if (write) {
            saved = body['actions'][0]['data'];
            expect(body['actions'][1]['data']['event'], 'receptionChange');
          }
          return http.Response.bytes(
              utf8.encode(jsonEncode(write
                  ? ['r']
                  : [
                      {
                        'id': user ? 'u' : 'r',
                        'payload': user
                            ? {'name': '직원'}
                            : {
                                'receptionSource': '채널톡',
                                'type': '주거공간',
                                'phone1': '01012345678',
                                'region': '대구/경북',
                                'branch': '월성',
                                'project': 'test',
                                'address1': '대구',
                                'address2': '101',
                                'area': '32',
                                'emptyStatus': '공실',
                                'consultMethod': '전화상담',
                                'reservationDateTime': '2026-12-15T14:30:00',
                                'memo': 'test',
                                'customerName': 'test',
                                'siteMainId': 'u',
                                'siteSubId': 'u',
                                'designerId': 'u'
                              }
                      }
                    ])),
              200,
              request: r,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }));
    addTearDown(db.dispose);
    await tester.pumpWidget(MaterialApp(
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: ReceptionRegisterScreenWeb(onCancel: () {}, editingDocId: 'r'))));
    await tester.pumpAndSettle();
    expect(find.text('연락 상태'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, '수정완료');
    await tester.tap(find.text('상담').first);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('상담/계약담당자를 지정'), findsOneWidget);
    expect(saved, isNull);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    final fields = find.byType(DropdownButtonFormField<String>);
    expect(fields, findsNWidgets(4));
    for (int i = 0; i < 4; i++) {
      final button = tester.widget<DropdownButton<String>>(find.descendant(
          of: fields.at(i), matching: find.byWidgetPredicate((w) => w is DropdownButton<String>)));
      expect(button.items!.map((e) => e.value), ['', 'u']);
      if (i != 0) expect(button.value, 'u');
      button.onChanged!(i == 0 ? 'u' : '');
      await tester.pumpAndSettle();
    }
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(const SizedBox.shrink());
    for (final key in ['region', 'branch', 'budgetWon', 'workScope', 'expansion']) {
      expect(saved!.containsKey(key), isFalse);
    }
    expect(saved?['managerId'], 'u');
    for (final k in [
      'siteMainId',
      'siteMainName',
      'siteSubId',
      'siteSubName',
      'designerId',
      'designerName',
      'constructStart',
      'constructEnd',
      'moveInDate'
    ]) {
      expect(saved!.containsKey(k), isTrue);
      expect(saved![k], isNull);
    }
  });
}
