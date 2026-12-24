import 'package:flutter/material.dart';

class ProjectExpenseTabContent extends StatelessWidget {
  const ProjectExpenseTabContent({super.key});

  static const _teal = Color(0xFF285B51);
  static const _border = Color(0xFFDDE5E3);
  static const _columns = <(String, double)>[
    ('번호', 32), ('시공품목', 110), ('업체 / 일용직', 140),
    ('정리날짜', 95), ('공급가액', 110), ('부가세', 90),
    ('합계금액', 110), ('출금', 48), ('신고', 48),
    ('지급일', 95), ('비고', 150),
  ];

  Widget _summary(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F8F7),
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13)),
      const SizedBox(height: 4),
      const Text('—', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: _teal)),
    ]),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,
      border: Border.all(color: _border), borderRadius: BorderRadius.circular(6)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('지출내역', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        FilledButton.icon(
          onPressed: null,
          style: FilledButton.styleFrom(minimumSize: const Size(90, 30),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
          icon: const Icon(Icons.add, size: 16), label: const Text('지출 등록')),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _summary('지출 합계')),
        const SizedBox(width: 8),
        Expanded(child: _summary('출금 합계')),
        const SizedBox(width: 8),
        Expanded(child: _summary('미출금 합계')),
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
