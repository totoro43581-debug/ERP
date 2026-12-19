import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/estimate/estimate_line_editor.dart';
import 'package:hoho/screen/estimate/estimate_amount.dart';

void main() {
  testWidgets('견적 직접 입력 행에서 화면 폭을 바꿔도 수량과 금액 유지', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final line = EstimateLine(null, '시공', '평', 20000);
    await tester.binding.setSurfaceSize(const Size(280, 700));
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: EstimateLineEditor(line: line, changed: () {}, remove: () {}))));
    await tester.tap(find.byTooltip('수량 증가'));
    for (final w in [320.0, 760.0, 1280.0, 390.0]) {
      await tester.binding.setSurfaceSize(Size(w, 700));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(line.amount, 20000);
    }
  });
}
