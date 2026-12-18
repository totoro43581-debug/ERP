import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'estimate_amount.dart';

class EstimateLineEditor extends StatefulWidget {
  final EstimateLine line;
  final bool customerMode;
  final VoidCallback changed, remove;
  final bool isAdditional;

  const EstimateLineEditor(
      {super.key,
      required this.line,
      this.customerMode = false,
      required this.changed,
      required this.remove,
      this.isAdditional = false});

  @override
  State<EstimateLineEditor> createState() => _LineState();
}

class _LineState extends State<EstimateLineEditor> {
  EstimateLine get line => widget.line;
  late final qty = TextEditingController(text: line.quantity.toString());
  @override
  void dispose() {
    qty.dispose();
    super.dispose();
  }

  void step(int delta) {
    final n =
        ((line.quantity + delta) * 1000).round().clamp(0, 999999999) / 1000;
    line.quantity = n == n.truncate() ? n.truncate() : n;
    qty.text = line.quantity.toString();
    widget.changed();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.customerMode) {
      return Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xffdceeff)))),
          child: Row(children: [
            Expanded(
                child: Text(line.name,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Text(won(line.amount),
                style: const TextStyle(fontWeight: FontWeight.bold))
          ]));
    }

    final custom = line.custom;
    Widget input(String hint, String value, ValueChanged<String> update,
            {bool numeric = false}) =>
        TextFormField(
            initialValue: value,
            keyboardType: numeric ? TextInputType.number : TextInputType.text,
            inputFormatters: numeric
                ? [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9)
                  ]
                : null,
            decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                contentPadding: const EdgeInsets.all(9),
                border: const OutlineInputBorder()),
            onChanged: (s) {
              update(s);
              widget.changed();
            });

    final name = custom
        ? Row(children: [
            IconButton(
                tooltip: '추가 행 삭제',
                onPressed: widget.remove,
                icon: const Icon(Icons.remove_circle_outline)),
            Expanded(child: input('소분류', line.name, (s) => line.name = s))
          ])
        : Row(children: [
            if (widget.isAdditional) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(4)),
                child: const Text('추가사항', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
            Expanded(
              child: Text(
                line.name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: widget.isAdditional ? const Color(0xFF2563EB) : Colors.black87,
                ),
              ),
            ),
          ]);

    final unit = custom
        ? input('단위', line.unit, (s) => line.unit = s)
        : Text(line.unit.isEmpty ? '—' : line.unit);
    final price = custom
        ? input('단가', line.price == 0 ? '' : line.price.toString(),
            (s) => line.price = int.tryParse(s) ?? 0,
            numeric: true)
        : Text(won(line.price), textAlign: TextAlign.right);
    final amount = Text(won(line.amount),
        textAlign: TextAlign.right,
        style: TextStyle(fontWeight: FontWeight.bold, color: widget.isAdditional ? const Color(0xFF2563EB) : Colors.black87));
    final quantity = SizedBox(
        width: 154,
        child: Row(children: [
          IconButton(
              tooltip: '수량 감소',
              onPressed: line.quantity > 0 ? () => step(-1) : null,
              icon: const Icon(Icons.remove, size: 18)),
          Expanded(
              child: TextField(
                  controller: qty,
                  textAlign: TextAlign.center,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      isDense: true,
                      hintText: '0',
                      contentPadding: EdgeInsets.symmetric(vertical: 9),
                      border: OutlineInputBorder()),
                  onTap: () => qty.selection = TextSelection(
                      baseOffset: 0, extentOffset: qty.text.length),
                  inputFormatters: [
                    TextInputFormatter.withFunction((a, b) =>
                        RegExp(r'^\d{0,6}(\.\d{0,3})?$').hasMatch(b.text)
                            ? b
                            : a)
                  ],
                  onChanged: (s) {
                    line.quantity = num.tryParse(s) ?? 0;
                    widget.changed();
                  })),
          IconButton(
              tooltip: '수량 증가',
              onPressed: () => step(1),
              icon: const Icon(Icons.add, size: 18))
        ]));

    return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
            color: widget.isAdditional ? const Color(0xFFEFF6FF) : null,
            border: Border(
              bottom: const BorderSide(color: Color(0xffdceeff)),
              left: widget.isAdditional ? const BorderSide(color: Color(0xFF2563EB), width: 3.5) : BorderSide.none,
            )),
        child: LayoutBuilder(
            builder: (_, box) => box.maxWidth >= 660
                ? estimateColumns(name, unit, price, quantity, amount)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        name,
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(child: unit),
                          const SizedBox(width: 10),
                          Expanded(child: price)
                        ]),
                        Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [quantity, amount])
                      ])));
  }
}

Widget estimateColumns(Widget name, Widget unit, Widget price, Widget quantity,
        Widget amount) =>
    Row(children: [
      Expanded(flex: 4, child: name),
      const SizedBox(width: 8),
      Expanded(flex: 3, child: unit),
      const SizedBox(width: 8),
      Expanded(flex: 2, child: price),
      SizedBox(width: 154, child: quantity),
      Expanded(flex: 2, child: amount)
    ]);
