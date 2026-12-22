import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'estimate_amount.dart';

class EstimateLineEditor extends StatefulWidget {
  final EstimateLine line;
  final bool customerMode;
  final VoidCallback changed, remove;
  final bool isAdditional;
  final VoidCallback? onFolderTap;
  final bool folderOpen;

  const EstimateLineEditor(
      {super.key,
      required this.line,
      this.customerMode = false,
      required this.changed,
      required this.remove,
      this.isAdditional = false,
      this.onFolderTap,
      this.folderOpen = false});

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
    final n = ((line.quantity + delta) * 1000).round().clamp(0, 999999999) / 1000;
    line.quantity = n == n.truncate() ? n.truncate() : n;
    line.syncStatus();
    qty.text = line.quantity.toString();
    widget.changed();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveAdditional = widget.line.isAdditional || widget.isAdditional;
    final isExc = widget.line.isExcluded;
    final locked = isExc && line.baseQuantity == null;

    // 3-state badge: 기본 / 추가 / 제외
    String badgeText = '기본';
    Color badgeColor = Colors.grey[200]!;
    Color badgeTextColor = Colors.grey[700]!;
    if (isExc) {
      badgeText = '제외';
      badgeColor = Colors.red[100]!;
      badgeTextColor = Colors.red[800]!;
    } else if (effectiveAdditional) {
      badgeText = '추가';
      badgeColor = const Color(0xff285b51);
      badgeTextColor = Colors.white;
    }

    final statusToggle = InkWell(
      onTap: () {
        setState(() {
          if (line.baseQuantity != null) {
            line.quantity = (line.quantity + (line.isAdditional ? -1 : 1)).clamp(0, 999999.999);
            line.syncStatus();
          } else if (!line.isAdditional && !line.isExcluded) {
            line.isAdditional = true;
            line.quantity = (line.quantity + 1).clamp(0, 999999.999);
          } else if (line.isAdditional && !line.isExcluded) {
            line.isAdditional = false;
            line.quantity = (line.quantity - 1).clamp(0, 999999.999);
            // A remaining quantity must still be included in the estimate.
            line.isExcluded = line.quantity == 0;
          } else {
            line.isAdditional = false;
            line.isExcluded = false;
            line.quantity = (line.quantity + 1).clamp(0, 999999.999);
          }
          final rounded = (line.quantity * 1000).round() / 1000;
          line.quantity = rounded == rounded.truncate() ? rounded.truncate() : rounded;
          qty.text = line.quantity.toString();
        });
        widget.changed();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: badgeColor,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: badgeTextColor.withValues(alpha: 0.4)),
        ),
        child: Text(
          badgeText,
          style: TextStyle(
            fontSize: 9,
            color: badgeTextColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    if (widget.customerMode) {
      if (locked) return const SizedBox.shrink();
      return Container(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
          decoration: BoxDecoration(
              color: effectiveAdditional ? const Color(0xffeaf0ee) : null,
              border: const Border(bottom: BorderSide(color: Color(0xffdde5e3)))),
          child: Row(children: [
            if (effectiveAdditional) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                margin: const EdgeInsets.only(right: 6),
                decoration:
                    BoxDecoration(color: const Color(0xff285b51), borderRadius: BorderRadius.circular(4)),
                child: const Text('추가',
                    style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
            Expanded(
                flex: 3,
                child: Text(line.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: effectiveAdditional ? const Color(0xff285b51) : Colors.black87))),
            Expanded(
                flex: 2,
                child: Text(line.description, style: const TextStyle(fontSize: 12, color: Colors.grey))),
            SizedBox(
                width: 80, child: Text(line.unit.isEmpty ? '—' : line.unit, textAlign: TextAlign.center)),
            Text(won(line.amount),
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: effectiveAdditional ? const Color(0xff285b51) : Colors.black87))
          ]));
    }

    Widget input(String hint, String value, ValueChanged<String> update, {bool numeric = false}) =>
        TextFormField(
            initialValue: value,
            style: const TextStyle(fontSize: 12),
            enabled: !locked,
            keyboardType: numeric ? TextInputType.number : TextInputType.text,
            inputFormatters: numeric
                ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)]
                : null,
            decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                border: const OutlineInputBorder()),
            onChanged: (s) {
              update(s);
              widget.changed();
            });

    final custom = line.custom;

    final name = Row(children: [
      if (custom) ...[
        IconButton(
            tooltip: '추가 행 삭제', onPressed: widget.remove, icon: const Icon(Icons.remove_circle_outline)),
      ],
      if (widget.onFolderTap != null)
        InkWell(onTap: widget.onFolderTap, child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Icon(widget.folderOpen ? Icons.expand_more : Icons.chevron_right, size: 18, color: const Color(0xff285b51)),
        )),
      statusToggle,
      Expanded(
        child: custom
            ? input('소분류', line.name, (s) => line.name = s)
            : InkWell(
                onTap: widget.onFolderTap,
                child: Text(
                line.name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  decoration: isExc ? TextDecoration.lineThrough : null,
                  color:
                      isExc ? Colors.grey : (effectiveAdditional ? const Color(0xff285b51) : Colors.black87),
                ),
              )),
      ),
    ]);

    final description = input('설명', line.description, (s) => line.description = s);
    final unit = custom
        ? input('단위', line.unit, (s) => line.unit = s)
        : Text(line.unit.isEmpty ? '—' : line.unit, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12));
    final price = custom
        ? input('단가', line.price == 0 ? '' : line.price.toString(), (s) => line.price = int.tryParse(s) ?? 0,
            numeric: true)
        : Text(won(line.price), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12));

    final isNeg = line.amount < 0 || line.price < 0;
    final amountColor = isNeg
        ? const Color(0xFFDC2626)
        : (isExc ? Colors.grey : (effectiveAdditional ? const Color(0xff285b51) : Colors.black87));

    final amount = Text(won(line.amount) + line.deltaLabel,
        textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: amountColor));

    final quantity = SizedBox(
        width: 140,
        child: Row(children: [
          IconButton(
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              tooltip: '수량 감소',
              onPressed: !locked && line.quantity > 0 ? () => step(-1) : null,
              icon: const Icon(Icons.remove, size: 18)),
          Expanded(
              child: TextField(
                  controller: qty,
                  style: const TextStyle(fontSize: 12),
                  enabled: !locked,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      isDense: true,
                      hintText: '0',
                      contentPadding: EdgeInsets.symmetric(vertical: 5),
                      border: OutlineInputBorder()),
                  onTap: () => qty.selection = TextSelection(baseOffset: 0, extentOffset: qty.text.length),
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                        (a, b) => RegExp(r'^\d{0,6}(\.\d{0,3})?$').hasMatch(b.text) ? b : a)
                  ],
                  onChanged: (s) {
                    line.quantity = num.tryParse(s) ?? 0;
                    line.syncStatus();
                    widget.changed();
                  })),
          IconButton(
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              tooltip: '수량 증가',
              onPressed: !locked ? () => step(1) : null,
              icon: const Icon(Icons.add, size: 18))
        ]));

    return Container(
        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
        decoration: BoxDecoration(
            color: isExc ? Colors.grey[100] : (effectiveAdditional ? const Color(0xffeaf0ee) : (widget.onFolderTap != null ? const Color(0xffeaf0ee) : null)),
            border: Border(
              bottom: const BorderSide(color: Color(0xffdde5e3)),
              left: isExc
                  ? const BorderSide(color: Colors.grey, width: 3.5)
                  : (effectiveAdditional
                      ? const BorderSide(color: Color(0xff285b51), width: 3.5)
                      : BorderSide.none),
            )),
        child: LayoutBuilder(builder: (_, box) {
          if (box.maxWidth < 740) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              name,
              const SizedBox(height: 6),
              description,
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: unit),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: price)
              ]),
              const SizedBox(height: 4),
              Row(children: [
                quantity,
                const SizedBox(width: 6),
                Expanded(
                    child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(fit: BoxFit.scaleDown, child: amount)))
              ])
            ]);
          }
          return Row(children: [
            Expanded(flex: 3, child: name),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: description),
            const SizedBox(width: 8),
            SizedBox(width: 80, child: unit),
            const SizedBox(width: 8),
            SizedBox(width: 100, child: price),
            const SizedBox(width: 8),
            quantity,
            const SizedBox(width: 8),
            SizedBox(width: 100, child: amount),
          ]);
        }));
  }
}
