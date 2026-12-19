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
                              '평수': 'area$id',
                              '접수일자': '26-12-13 17:04',
                              '상담예약일': '26-12-14 14:30',
                              '연락처': '010-0000-0000',
                              '메모': 'memo$id',
                              '프로젝트명': '프로젝트' * 18
                            }
                          )
                      ])))));
      await tester.pumpAndSettle();
      if (width == 1078) expect(find.text('상담예약일'), findsOneWidget);
      if (width >= 1321) {
        expect(find.byIcon(Icons.add_circle_outline), findsNothing);
        expect(find.text('areaA'), findsOneWidget);
        expect(tester.takeException(), isNull);
        continue;
      }
      final y = tester.getTopLeft(find.text('B')).dy;
      await tester.tap(find.byTooltip('숨은 열 펼치기').first);
      await tester.pumpAndSettle();
      expect(find.text('메모'), findsNothing);
      expect(find.text('memoA'), findsNothing);
      for (final key in ['상담예약일', '접수일자', '프로젝트명', '연락처', '평수']) {
        expect(find.text(key), findsOneWidget);
      }
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.getTopLeft(find.text('areaA')).dy,
          lessThan(tester.getTopLeft(find.text('B')).dy));
      expect(tester.getTopLeft(find.text('B')).dy, greaterThan(y));
      await tester.tap(find.byTooltip('숨은 열 펼치기'));
      await tester.pumpAndSettle();
      expect(find.text('areaA'), findsNothing);
      expect(find.text('areaB'), findsOneWidget);
      await tester.tap(find.byTooltip('숨은 열 접기'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('B')).dy, y);
      expect(tester.takeException(), isNull);
    }
  });
}
