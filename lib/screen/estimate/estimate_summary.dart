import 'package:flutter/material.dart';
import 'estimate_amount.dart';

class EstimateSummary extends StatelessWidget {
  final EstimateDraft draft;
  final bool customerMode;
  const EstimateSummary(this.draft, {super.key, this.customerMode = false});
  @override
  Widget build(BuildContext context) {
    final selected = draft.groups.entries.indexed
        .where((pair) => pair.$2.value.any((l) => l.quantity > 0 || l.deltaAmount != 0 && l.baseQuantity != null));
    return DecoratedBox(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(left: BorderSide(color: Color(0xffdde5e3)))),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
              color: const Color(0xff285b51),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text.rich(TextSpan(
                        text: '총 견적금액 ',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold),
                        children: [
                          TextSpan(
                              text: '(공급가액+세액)',
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.normal))
                        ])),
                    const SizedBox(height: 6),
                    Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(won(draft.total),
                                style: const TextStyle(
                                    fontSize: 28,
                                    color: Color(0xffffffff),
                                    fontWeight: FontWeight.w900))))
                  ])),
          Expanded(
              child: ListView(
                  primary: false,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  children: [
                const Text('공간별 견적합계',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const Divider(height: 14, color: Colors.black26),
                if (selected.isEmpty) const Text('수량을 입력하면 여기에 품목별 금액이 표시됩니다.'),
                for (final (i, group) in selected) ...[
                  Row(children: [
                    Flexible(
                        child: Container(
                            decoration: BoxDecoration(
                                color: const Color(0xffeaf0ee),
                                borderRadius: BorderRadius.circular(4)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            child: Text('${i + 1}. ${group.key}',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold)))),
                    const SizedBox(width: 8),
                    Text(won(draft.subtotal(group.key)),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))
                  ]),
                  const SizedBox(height: 6),
                  for (final line in group.value)
                    if (line.quantity > 0 || line.baseQuantity != null && line.deltaAmount != 0)
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 2, horizontal: 4),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: Text(
                                        line.name.trim().isEmpty
                                            ? '직접 입력'
                                            : line.name,
                                        style: const TextStyle(fontSize: 11))),
                                const SizedBox(width: 8),
                                Text(won(line.amount) + line.deltaLabel,
                                    style: const TextStyle(fontSize: 11))
                              ])),
                  const Divider(height: 14, color: Color(0xffdde5e3))
                ]
              ])),
          const ColoredBox(
              color: Color(0xffdde5e3),
              child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('실측 후 정확한 견적 산출이 가능합니다.',
                      style: TextStyle(fontSize: 12))))
        ]));
  }
}
