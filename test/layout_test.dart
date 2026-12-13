import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/layout/main_layout.dart';
import 'package:hoho/features/reception/reception_page.dart';

void main() {
  testWidgets('메뉴 이동 후 입력 유지 및 중복 저장 방지', (tester) async {
    final customer = TextEditingController();
    final project = TextEditingController();
    addTearDown(customer.dispose);
    addTearDown(project.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MainLayout(
          name: '직원',
          logout: () {},
          reception: (_) => ReceptionPage(
            customer: customer,
            project: project,
            rows: const [],
            message: '',
            save: null,
            refresh: null,
          ),
        ),
      ),
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    customer.text = '가상 고객';
    await tester.tap(find.text('상담'));
    await tester.pump();
    expect(find.byType(ReceptionPage), findsNothing);
    await tester.tap(find.text('접수'));
    await tester.pump();
    expect(find.text('가상 고객'), findsOneWidget);
  });
}
