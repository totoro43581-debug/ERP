import 'package:hoho/screen/reception/reception_list_screen_web.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hoho/screen/reception/reception_register_screen_web.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/service/reception_queries.dart';

void main() {
  testWidgets('빠른 접수 누락 안내, 중복 확인, 신규 저장 및 기존 DB 조회', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1550, 4200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final writes = <Map>[];
    int reads = 0;
    final db = await Supabase.initialize(
        url: 'https://example.supabase.co',
        publishableKey: 'test',
        authOptions: const FlutterAuthClientOptions(
            persistSession: false, autoRefreshToken: false, detectSessionInUri: false),
        httpClient: MockClient((r) async {
          final body = jsonDecode(r.body);
          dynamic out = [];
          if (r.url.path.endsWith('hoho_write')) {
            writes.add(body['actions'][0]['data']);
            out = ['new'];
          } else if (r.url.path.endsWith('hoho_reception_query')) {
            return http.Response('{"code":"PGRST202","message":"missing"}', 404,
                request: r, headers: {'content-type': 'application/json'});
          } else if (body['kind'] == 'receptions') {
            reads++;
            out = [
              for (int i = 0; i < 32; i++)
                {
                  'id': 'r$i',
                  'payload': {
                    'phone1': i == 0 ? '010-1234-5678' : '',
                    'customerName': 'test',
                    'type': '주거공간',
                    'area': '$i',
                    'branch': '월성',
                    'isVendor': i == 31,
                    'createdAtIso': '2026-01-02T23:00:00'
                  }
                }
            ];
          } else
            expect(body['kind'], 'users');
          return http.Response.bytes(utf8.encode(jsonEncode(out)), 200,
              request: r, headers: {'content-type': 'application/json; charset=utf-8'});
        }));
    addTearDown(db.dispose);
    await tester.pumpWidget(MaterialApp(
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: ReceptionRegisterScreenWeb(onCancel: () {}))));
    await tester.pumpAndSettle();
    const fields = [
      '접수유형',
      '유형',
      '고객연락처',
      '프로젝트명',
      '주소',
      '평수',
      '공실여부',
      '시공예정일',
      '입주예정일',
      '상담요청',
      '상담방법',
      '상담예약일',
      '고객명'
    ];
    double last = -1;
    for (final name in fields) {
      final row = find.byKey(ValueKey('reception-field-$name'));
      expect(row, findsOneWidget);
      final top = tester.getTopLeft(row).dy;
      expect(top, greaterThan(last));
      last = top;
    }
    for (final name in ['연락 상태', '간편지역', '지점', '예산 (원)', '시공 범위', '확장 여부']) {
      expect(find.text(name), findsNothing);
    }
    expect(tester.getSize(find.byKey(const ValueKey('reception-request'))).height, greaterThanOrEqualTo(220));
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tap('접수등록');
    expect(find.textContaining('고객명을 입력'), findsOneWidget);
    await tap('확인');
    for (final field in tester.widgetList<TextField>(find.byType(TextField)).toList()) {
      final hint = field.decoration?.hintText ?? '';
      if (hint == '고객명') field.controller!.text = 'test';
      if (hint.startsWith('고객연락처')) field.controller!.text = '01012345678';
      if (field.controller!.text.startsWith('공실여부:')) field.controller!.text = '주방 문의';
    }
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();
    expect(reads, 1);
    await tap('접수등록');
    await tap('돌아가기');
    expect(writes, isEmpty);
    await tap('접수등록');
    await tap('신규 접수 계속');
    expect(writes.length, 1);
    expect(writes.single['reservationDateTime'], isNull);
    expect(writes.single['contactState'], '신규접수');
    expect(
        writes.single.keys,
        containsAll([
          'receptionSource',
          'type',
          'phone1',
          'phone2',
          'project',
          'address1',
          'address2',
          'area',
          'emptyStatus',
          'constructStart',
          'constructEnd',
          'moveInDate',
          'memo',
          'consultMethod',
          'reservationDateTime',
          'customerName'
        ]));
    expect(writes.single['memo'], '주방 문의');
    await tester.pumpWidget(const SizedBox.shrink());
    final query = ReceptionQueries();
    final options = {
      'q': '',
      'space': '주거',
      'branch': '월성',
      'from': '2026-01-02',
      'to': '2026-01-02',
      'queue': 2,
      'today': '2026-01-02',
      'sort': 'area',
      'asc': false,
      'limit': 25,
      'offset': 0
    };
    final one = await query.page(options);
    expect(one['counts'][0], 31);
    expect(one['rows'].length, 25);
    expect(one['rows'].first['area'], '30');
    final two = await query.page({...options, 'offset': 25});
    expect(two['rows'].length, 6);
    expect((await query.page({...options, 'from': '2026-01-03'}))['rows'], isEmpty);
    expect(reads, 2);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ReceptionListScreenWeb())));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.tap(find.byTooltip('다음 페이지'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tap('상업');
    await tester.pumpAndSettle();
    expect(find.byTooltip('다음 페이지'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
