@TestOn('browser')
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hoho/screen/home/home_screen_web.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('상담에서 견적을 작성하고 취소한 뒤 재진입 및 저장', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 1100));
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
          final body = jsonDecode(r.body);
          final write = r.url.path.endsWith('hoho_write');
          if (write) saved = body['actions'][0]['data'];
          final rows = body['kind'] == 'receptions'
              ? [
                  {
                    'id': 'r1',
                    'payload': {
                      'customerName': 'Alice',
                      'managerName': 'Kim',
                      'managerId': 'u1',
                      'area': '32평',
                      'address1': '서울',
                      'address2': '201호',
                      'phone1': '010-1234-5678',
                      'type': '상업공간',
                      'constructStart': '2026-12-15T00:00:00',
                      'memo': '비공개 메모'
                    }
                  }
                ]
              : body['kind'] == 'estimates'
                  ? [
                      {'id': 'e1', 'payload': saved}
                    ]
                  : [];
          return http.Response.bytes(
              utf8.encode(jsonEncode(write ? ['e1'] : rows)), 200,
              request: r,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }));
    addTearDown(db.dispose);
    await tester.pumpWidget(const MaterialApp(
        locale: Locale('ko'),
        supportedLocales: [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: HomeScreenWeb()));
    await tester.pumpAndSettle();
    Future<void> tap(String s) async {
      await tester.tap(find.text(s).first);
      await tester.pumpAndSettle();
    }

    await tap('상담 관리');
    await tap('Alice');
    await tap('텍스트 견적 생성');
    expect(find.text('서울 201호'), findsOneWidget);
    expect(find.text('32'), findsOneWidget);
    expect(find.text('2026-12-15'), findsOneWidget);
    await tap('취소');
    expect(saved, isNull);
    await tap('텍스트 견적 생성');
    await tap('저장하기');
    expect(saved?['receptionId'], 'r1');
    expect(saved?['managerUid'], 'u1');
    expect(saved?['managerName'], 'Kim');
    expect(saved?['spaceType'], '상업공간');
    expect(saved?['phone'], '01012345678');
    expect(saved?['endDate'], isNull);
    expect(saved!.containsKey('memo'), isFalse);
    expect(find.text('견적 저장'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
