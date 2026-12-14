import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/reception/reception_grid.dart';

void main() {
  testWidgets('접수 목록 폭별 행 펼침과 전환', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [390.0, 800.0, 1078.0, 1321.0, 1920.0]) {
      await tester.binding.setSurfaceSize(Size(width, 900));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: ReceptionGrid(
                      width: width,
                      selected: const {},
                      onSelect: (_, __) {},
                      entries: [
                        for (final id in ['A', 'B'])
                          (
                            id: id,
                            data: <String, dynamic>{},
                            values: {
                              '고객명': id,
                              '메모': 'memo$id',
                              '프로젝트명': '프로젝트' * 18
                            }
                          )
                      ])))));
      await tester.pumpAndSettle();
      if (width == 1078) expect(find.text('상담예약일'), findsOneWidget);
      final y = tester.getTopLeft(find.text('B')).dy;
      await tester.tap(find.byTooltip('상세 펼치기').first);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.getTopLeft(find.text('memoA')).dy,
          lessThan(tester.getTopLeft(find.text('B')).dy));
      expect(tester.getTopLeft(find.text('B')).dy, greaterThan(y));
      await tester.tap(find.byTooltip('상세 펼치기'));
      await tester.pumpAndSettle();
      expect(find.text('memoA'), findsNothing);
      expect(find.text('memoB'), findsOneWidget);
      await tester.tap(find.byTooltip('상세 접기'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('B')).dy, y);
      expect(tester.takeException(), isNull);
    }
  });
}
