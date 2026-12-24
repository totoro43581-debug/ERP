import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class ExpenseDraft {
  String category = '', vendor = '', supply = '', included = '', memo = '';
  String vendorId = '';
  DateTime? date;
  String get includedText {
    final amount = int.tryParse(supply);
    if (amount == null) return '—';
    final whole = amount + amount ~/ 10;
    final fraction = amount % 10;
    return NumberFormat('#,##0').format(whole) + (fraction == 0 ? '' : '.$fraction');
  }
  bool get isEmpty => category.isEmpty && vendor.isEmpty && supply.isEmpty &&
      included.isEmpty && memo.isEmpty && date == null;
}

class ExpenseInputRow extends StatelessWidget {
  final ExpenseDraft draft;
  final List<double> widths;
  final List<({String id, String name, String category})> vendors;
  final VoidCallback onAdd, onRemove, onChanged;
  final bool canRemove;
  const ExpenseInputRow({super.key, required this.draft, required this.widths,
    required this.onAdd, required this.onRemove, required this.onChanged,
    required this.canRemove, required this.vendors});

  Widget _field(String initial, String hint, ValueChanged<String> change, {bool amount = false}) =>
    TextFormField(initialValue: initial, style: const TextStyle(fontSize: 13),
      keyboardType: amount ? TextInputType.number : TextInputType.text,
      inputFormatters: amount ? [FilteringTextInputFormatter.digitsOnly] : null,
      onChanged: (v) { change(v); onChanged(); },
      decoration: InputDecoration(hintText: hint, isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: Color(0xFFDDE5E3)))));

  Widget _action(IconData icon, Color color, VoidCallback? tap, String label) =>
    IconButton(onPressed: tap, tooltip: label, icon: Icon(icon, size: 16, color: tap == null ? Colors.grey : color),
      padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 26, height: 30));

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _action(Icons.add, const Color(0xFF285B51), onAdd, '행 추가'),
        _action(Icons.remove, const Color(0xFFB84040), canRemove ? onRemove : null, '행 삭제'),
      ]),
      Text(draft.category.isEmpty ? '—' : draft.category, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
      DropdownButtonHideUnderline(child: DropdownButton<String>(
        isExpanded: true, isDense: true,
        value: vendors.any((v) => v.id == draft.vendorId) ? draft.vendorId : null,
        hint: const Text('업체 선택', style: TextStyle(fontSize: 13)),
        items: [for (final v in vendors) DropdownMenuItem(value: v.id,
          child: Text(v.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)))],
        onChanged: vendors.isEmpty ? null : (id) {
          final v = vendors.firstWhere((v) => v.id == id);
          draft.vendorId = v.id; draft.vendor = v.name; draft.category = v.category;
          onChanged();
        },
      )),
      _field(draft.supply, '별도', (v) => draft.supply = v, amount: true),
      Text(draft.includedText, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
      _field(draft.memo, '세부사항', (v) => draft.memo = v),
      OutlinedButton(onPressed: () async {
        final date = await showDatePicker(context: context, initialDate: draft.date ?? DateTime.now(),
          firstDate: DateTime(1900), lastDate: DateTime(2200));
        if (date != null && context.mounted) { draft.date = date; onChanged(); }
      }, style: OutlinedButton.styleFrom(padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
        child: Text(draft.date?.toIso8601String().split('T').first ?? '날짜', style: const TextStyle(fontSize: 12))),
    ];
    return Container(height: 42, decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFDDE5E3)))),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          SizedBox(width: widths[i], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: cells[i])),
      ]));
  }
}
