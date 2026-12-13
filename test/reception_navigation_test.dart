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
  testWidgets('빈 접수 목록에서 등록을 누르면 입력 폼이 열리고 취소하면 목록으로 복귀', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1304, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = await Supabase.initialize(
      url: 'https://test.invalid',
      publishableKey: 'sb_publishable_mock',
      authOptions: const FlutterAuthClientOptions(
          persistSession: false,
          autoRefreshToken: false,
          detectSessionInUri: false),
      httpClient: MockClient((request) async => http.Response('[]', 200,
          headers: {'content-type': 'application/json'})),
    );
    addTearDown(db.dispose);
    await tester.pumpWidget(const MaterialApp(
        locale: Locale('ko'),
        supportedLocales: [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: HomeScreenWeb()));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionListScreenWeb), findsOneWidget);
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionRegisterScreenWeb), findsOneWidget);
    expect(find.byType(ReceptionListScreenWeb), findsNothing);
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
