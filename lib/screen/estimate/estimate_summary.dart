import 'package:flutter/material.dart';
import 'estimate_amount.dart';

class EstimateSummary extends StatelessWidget {
  final EstimateDraft draft;
  const EstimateSummary(this.draft, {super.key});
  @override
  Widget build(BuildContext context) => Container(
      decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0xffdceeff)))),
      child: ListView(padding: const EdgeInsets.all(18), children: [
        const Text('공종별 견적금액',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        for (final (i, key) in draft.groups.keys.indexed)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Expanded(
                    child: Text('${i + 1}. $key',
                        style: const TextStyle(fontSize: 13))),
                const SizedBox(width: 8),
                Text(won(draft.subtotal(key)),
                    style: TextStyle(
                        fontWeight: draft.subtotal(key) > 0
                            ? FontWeight.bold
                            : FontWeight.normal))
              ]))
      ]));
}
