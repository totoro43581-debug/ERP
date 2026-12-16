import 'package:flutter/material.dart';
import 'estimate_amount.dart';

class EstimateSummary extends StatelessWidget {
  final EstimateDraft draft;
  final bool customerMode;
  const EstimateSummary(this.draft, {super.key, this.customerMode = false});
  @override
  Widget build(BuildContext context) {
    final selected = draft.groups.entries.indexed
        .where((pair) => pair.$2.value.any((l) => l.quantity > 0));
    return DecoratedBox(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(left: BorderSide(color: Color(0xffdceeff)))),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
              color: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text.rich(TextSpan(
                        text: '총 견적금액 ',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                        children: [
                          TextSpan(
                              text: '(공급가액+세액)',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.normal))
                        ])),
                    const SizedBox(height: 6),
                    Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(won(draft.total),
                                style: const TextStyle(
                                    fontSize: 32,
                                    color: Color(0xffb7dfff),
                                    fontWeight: FontWeight.w900))))
                  ])),
          Expanded(
              child: ListView(
                  primary: false,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                  children: [
                const Text('공간별 견적합계',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Divider(height: 28, color: Colors.black26),
                if (selected.isEmpty) const Text('수량을 입력하면 여기에 품목별 금액이 표시됩니다.'),
                for (final (i, group) in selected) ...[
                  Row(children: [
                    Flexible(
                        child: Container(
                            decoration: BoxDecoration(
                                color: const Color(0xffdceeff),
                                borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            child: Text('${i + 1}. ${group.key}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)))),
                    const SizedBox(width: 8),
                    Text(won(draft.subtotal(group.key)),
                        style: const TextStyle(fontWeight: FontWeight.bold))
                  ]),
                  const SizedBox(height: 6),
                  for (final line in group.value)
                    if (line.quantity > 0)
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 3, horizontal: 4),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: Text(
                                        line.name.trim().isEmpty
                                            ? '직접 입력'
                                            : line.name,
                                        style: const TextStyle(fontSize: 13))),
                                const SizedBox(width: 8),
                                Text(won(line.amount),
                                    style: const TextStyle(fontSize: 13))
                              ])),
                  const Divider(height: 28, color: Color(0xffdceeff))
                ]
              ])),
          const ColoredBox(
              color: Color(0xffdceeff),
              child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('실측 후 정확한 견적 산출이 가능합니다.',
                      style: TextStyle(fontSize: 12))))
        ]));
  }
}
