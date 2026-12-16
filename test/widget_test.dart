import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoho/screen/login/login_screen_web.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

void main() {
  testWidgets('원본 로그인 폼과 이메일 저장 유지', (t) async {
    SharedPreferences.setMockInitialValues({'saved_email': 'demo@example.com'});
    await t.pumpWidget(const MaterialApp(home: LoginScreenWeb()));
    await t.pumpAndSettle();
    expect(find.text('로그인해 주세요.'), findsOneWidget);
    expect(find.text('demo@example.com'), findsOneWidget);
    expect(find.text('이메일 저장'), findsOneWidget);
    expect(find.text('로그인'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
  testWidgets('목록 스크롤바 연결', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WebListScaffold(
                limit: 25,
                onLimitChanged: (_) {},
                searchHint: '검색',
                onSearchChanged: (_) {},
                childTable: const SizedBox(height: 1800, width: 1100)))));
    await t.pumpAndSettle();
    final bar = t
        .widgetList<Scrollbar>(find.byType(Scrollbar))
        .firstWhere((s) => s.thumbVisibility == true);
    expect(bar.controller!.hasClients, isTrue);
    bar.controller!.jumpTo(50);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  test('상담 날짜, 납부 내역 보존', () {
    final date = DateTime(2026, 3, 1, 13);
    final data = decodeValue(jsonDecode(jsonEncode({
      'consultRounds': [
        {'date': Timestamp.fromDate(date)}
      ],
      'payTotalSum': 1234567
    })));
    expect(data['consultRounds'][0]['date'].toDate(), date);
    expect(data['payTotalSum'], 1234567);
  });
}
