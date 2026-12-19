import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:flutter/services.dart';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hoho/screen/home/home_screen_web.dart';
import 'package:hoho/screen/reception/reception_list_screen_web.dart';
import 'package:hoho/screen/reception/reception_register_screen_web.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('표 최소 너비와 등록 버튼 위치', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Padding(
                padding: const EdgeInsets.all(16),
                child: WebListScaffold(
                    limit: 25,
                    onLimitChanged: (_) {},
                    searchHint: '검색',
                    onSearchChanged: (_) {},
                    showRegisterButton: true,
                    onRegisterTap: () {},
                    childTable: DataTable(columns: const [
                      DataColumn(label: Text('번호')),
                      DataColumn(label: Text('고객명'))
                    ], rows: const [
                      DataRow(
                          cells: [DataCell(Text('1')), DataCell(Text('Alice'))])
                    ]))))));
    for (final width in [1321.0, 1920.0, 800.0, 390.0, 1304.0]) {
      await tester.binding.setSurfaceSize(Size(width, 850));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(DataTable)).width,
          greaterThanOrEqualTo(width - 36));
      expect(tester.getRect(find.text('등록')).right, lessThan(width));
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('목록 크기 조절과 Backspace, 등록, 주소 선택, 취소', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1304, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await Supabase.initialize(
      url: 'https://test.invalid',
      publishableKey: 'sb_publishable_mock',
      authOptions: const FlutterAuthClientOptions(
          persistSession: false,
          autoRefreshToken: false,
          detectSessionInUri: false),
      httpClient: MockClient((request) async => http.Response('[]', 200, request:request,
          headers: {'content-type': 'application/json'})),
    );
    addTearDown(db.dispose);
    await tester.pumpWidget(const MaterialApp(
        locale: Locale('ko'),
        supportedLocales: [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: HomeScreenWeb()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('접수 관리'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionListScreenWeb), findsOneWidget);
    for (final width in [1321.0, 1920.0, 800.0, 390.0, 1304.0]) {
      await tester.binding.setSurfaceSize(Size(width, 850));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('등록')).right, lessThan(width));
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, 'ERP');
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .focusNode
            .hasFocus,
        isTrue);
    expect(find.text("계속 작성"), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(find.text('계속 작성'), findsOneWidget);
    await tester.tap(find.text('돌아가기'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionListScreenWeb), findsOneWidget);
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionRegisterScreenWeb), findsOneWidget);
    expect(find.byType(ReceptionListScreenWeb), findsNothing);
    for (final width in [390.0,800.0,1304.0]) {
      await tester.binding.setSurfaceSize(Size(width,850));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    final address = find.byKey(const ValueKey('reception-address'));
    final field = tester.widget<TextField>(address);
    expect(field.readOnly, isTrue);
    field.controller!.text = '서울특별시 강남구 테헤란로 123';
    await tester.ensureVisible(address);
    await tester.pumpAndSettle();
    final start = tester.getTopLeft(address) + const Offset(14, 20);
    final mouse =
        await tester.startGesture(start, kind: PointerDeviceKind.mouse);
    await mouse.moveBy(const Offset(35, 0));
    await tester.pump();
    await mouse.moveBy(const Offset(95, 0));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(field.controller!.selection.isCollapsed, isFalse);
    await tester.ensureVisible(find.text('접수취소'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('접수취소'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionListScreenWeb), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
