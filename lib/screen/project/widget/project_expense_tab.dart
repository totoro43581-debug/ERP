import 'package:flutter/material.dart';

class ProjectExpenseTabContent extends StatelessWidget {
  const ProjectExpenseTabContent({super.key});

  static const _teal = Color(0xFF285B51);
  static const _border = Color(0xFFDDE5E3);
  static const _columns = <(String, double)>[
    ('소분류', 120), ('업체 / 일용직', 120),
    ('금액(별도)', 100), ('금액(포함)', 100),
    ('세부사항', 130), ('날짜', 90),
  ];

  Widget _summary() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: _teal, borderRadius: BorderRadius.circular(5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final label in ['고객가 (VAT 별도)', '실행가 (VAT 별도)', '현재 마진 (VAT 별도)', '마진율'])
        Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
          const Text('—', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        ])),
    ]),
  );

  Widget _reference() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _summary(),
    const SizedBox(height: 12),
    Container(padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _border), borderRadius: BorderRadius.circular(5)),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('고객 견적내역', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        SizedBox(height: 12),
        Text('계약 견적서 연동 예정', style: TextStyle(fontSize: 13, color: Color(0xFF66736F))),
      ])),
  ]);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    if (constraints.maxWidth < 1000) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _expenseList(), const SizedBox(height: 12), _reference(),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 7, child: _expenseList()),
      const SizedBox(width: 12),
      Expanded(flex: 3, child: _reference()),
    ]);
  });

  Widget _expenseList() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,
      border: Border.all(color: _border), borderRadius: BorderRadius.circular(6)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('실행금액 정리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        const Text('—', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _teal)),
        const SizedBox(width: 12),
        FilledButton.icon(
          onPressed: null,
          style: FilledButton.styleFrom(minimumSize: const Size(90, 30),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
          icon: const Icon(Icons.add, size: 16), label: const Text('지출 등록')),
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        final total = _columns.fold<double>(0, (sum, c) => sum + c.$2);
        final width = constraints.maxWidth > total ? constraints.maxWidth : total;
        return SingleChildScrollView(scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, child: Column(children: [
            Row(children: [
              for (final c in _columns)
                Container(width: c.$2 * width / total, height: 34,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: const BoxDecoration(color: _teal,
                    border: Border(right: BorderSide(color: Color(0xFF829994)))),
                  child: Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
            Container(height: 76, alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: _border)),
              child: const Text('지출 등록 및 저장 기능 연결 예정', style: TextStyle(fontSize: 13, color: Color(0xFF66736F)))),
          ])));
      }),
    ]),
  );
}
