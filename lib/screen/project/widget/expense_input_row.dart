import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/project_expense_repository.dart';

class ExpenseDraft {
  final id = ProjectExpenseRepository.newId();
  String category = '', vendor = '', supply = '', included = '', memo = '';
  String vendorId = '';
  DateTime? date;
  String dateInput = '';
  final int year = DateTime.now().year;

  void setDateInput(String value) {
    dateInput = value;
    date = null;
    final digits = value.replaceAll('/', '');
    if (!RegExp(r'^\d{4}
    final month = int.parse(digits.substring(0, 2));
    final day = int.parse(digits.substring(2));
    final candidate = DateTime(year, month, day);
    if (candidate.year == year && candidate.month == month && candidate.day == day) date = candidate;
  }
  String get includedText {
    final amount = int.tryParse(supply);
    if (amount == null) return '—';
    final whole = amount + amount ~/ 10;
    final fraction = amount % 10;
    return NumberFormat('#,##0').format(whole) + (fraction == 0 ? '' : '.$fraction');
  }
  bool get isEmpty => category.isEmpty && vendor.isEmpty && supply.isEmpty &&
      included.isEmpty && memo.isEmpty && dateInput.isEmpty && date == null;
}

class ExpenseInputRow extends StatefulWidget {
  final ExpenseDraft draft;
  final List<double> widths;
  final List<({String id, String name, String category})> vendors;
  final VoidCallback onAdd, onRemove, onChanged;
  final bool canRemove;
  const ExpenseInputRow({super.key, required this.draft, required this.widths,
    required this.onAdd, required this.onRemove, required this.onChanged,
    required this.canRemove, required this.vendors});

  @override
  State<ExpenseInputRow> createState() => _ExpenseInputRowState();
}

class _ExpenseInputRowState extends State<ExpenseInputRow> {
  ExpenseDraft get draft => widget.draft;
  List<double> get widths => widget.widths;
  List<({String id, String name, String category})> get vendors => widget.vendors;
  VoidCallback get onChanged => widget.onChanged;
  VoidCallback get onAdd => widget.onAdd;
  VoidCallback get onRemove => widget.onRemove;
  bool get canRemove => widget.canRemove;

  Widget _field(String initial, String hint, ValueChanged<String> change, {bool amount = false}) =>
    TextFormField(initialValue: amount && initial.isNotEmpty ? NumberFormat('#,##0').format(int.parse(initial)) : initial, style: const TextStyle(fontSize: 13),
      keyboardType: amount ? TextInputType.number : TextInputType.text,
      inputFormatters: amount ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')), const _ExpenseNumberFormatter()] : null,
      onChanged: (v) { change(amount ? v.replaceAll(',', '') : v); onChanged(); },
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
      LayoutBuilder(builder: (context, constraints) => DropdownMenu<String>(
        key: ValueKey(draft.vendorId),
        width: constraints.maxWidth,
        menuHeight: 280,
        enabled: vendors.isNotEmpty,
        initialSelection: vendors.any((v) => v.id == draft.vendorId) ? draft.vendorId : null,
        hintText: '업체 선택',
        enableFilter: true,
        requestFocusOnTap: true,
        textStyle: const TextStyle(fontSize: 13),
        inputDecorationTheme: InputDecorationTheme(
          isDense: true, constraints: const BoxConstraints.tightFor(height: 34),
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(5))),
        menuStyle: const MenuStyle(backgroundColor: WidgetStatePropertyAll(Colors.white)),
        filterCallback: (entries, query) {
          final q = query.trim().toLowerCase();
          return entries.where((entry) {
            final v = vendors.firstWhere((v) => v.id == entry.value);
            return '${v.name} ${v.category}'.toLowerCase().contains(q);
          }).toList();
        },
        dropdownMenuEntries: [for (final v in vendors)
          DropdownMenuEntry(value: v.id, label: v.name,
            labelWidget: Text('${v.name} · ${v.category}', style: const TextStyle(fontSize: 13)))],
        onSelected: (id) {
          if (id == null) return;
          final v = vendors.firstWhere((v) => v.id == id);
          draft.vendorId = v.id; draft.vendor = v.name; draft.category = v.category;
          onChanged();
        },
      )),
      _field(draft.supply, '별도', (v) => draft.supply = v, amount: true),
      Text(draft.includedText, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
      _field(draft.memo, '세부사항', (v) => draft.memo = v),
      Tooltip(message: '${draft.year}년 기준 월일 입력', child: TextFormField(
        initialValue: draft.dateInput,
        style: const TextStyle(fontSize: 13),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')), const _ExpenseDateFormatter()],
        onChanged: (v) { draft.setDateInput(v); onChanged(); },
        decoration: InputDecoration(hintText: 'MM/DD', isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFFDDE5E3))),
          enabledBorder: draft.dateInput.length == 5 && draft.date == null
            ? OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: const BorderSide(color: Color(0xFFB84040)))
            : null),
      )),
    ];
    return Container(height: 42, decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFDDE5E3)))),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          SizedBox(width: widths[i], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: cells[i])),
      ]));
  }
}

class _ExpenseNumberFormatter extends TextInputFormatter {
  const _ExpenseNumberFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(',', '');
    if (digits.isEmpty) return const TextEditingValue();
    final n = int.tryParse(digits);
    if (n == null || n > 900000000000000) return oldValue;
    final formatted = NumberFormat('#,##0').format(n);
    final end = newValue.selection.extentOffset.clamp(0, newValue.text.length).toInt();
    final remaining = newValue.text.substring(end).replaceAll(',', '').length;
    var cursor = formatted.length;
    var count = 0;
    while (cursor > 0 && count < remaining) {
      cursor--;
      if (formatted[cursor] != ',') count++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: cursor));
  }
}

class _ExpenseDateFormatter extends TextInputFormatter {
  const _ExpenseDateFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('/', '');
    if (digits.length > 4) return oldValue;
    final formatted = digits.length > 2 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}
).hasMatch(digits)) return;
    final month = int.parse(digits.substring(0, 2));
    final day = int.parse(digits.substring(2));
    final candidate = DateTime(year, month, day);
    if (candidate.year == year && candidate.month == month && candidate.day == day) date = candidate;
  }
  String get includedText {
    final amount = int.tryParse(supply);
    if (amount == null) return '—';
    final whole = amount + amount ~/ 10;
    final fraction = amount % 10;
    return NumberFormat('#,##0').format(whole) + (fraction == 0 ? '' : '.$fraction');
  }
  bool get isEmpty => category.isEmpty && vendor.isEmpty && supply.isEmpty &&
      included.isEmpty && memo.isEmpty && dateInput.isEmpty && date == null;
}

class ExpenseInputRow extends StatefulWidget {
  final ExpenseDraft draft;
  final List<double> widths;
  final List<({String id, String name, String category})> vendors;
  final VoidCallback onAdd, onRemove, onChanged;
  final bool canRemove;
  const ExpenseInputRow({super.key, required this.draft, required this.widths,
    required this.onAdd, required this.onRemove, required this.onChanged,
    required this.canRemove, required this.vendors});

  @override
  State<ExpenseInputRow> createState() => _ExpenseInputRowState();
}

class _ExpenseInputRowState extends State<ExpenseInputRow> {
  ExpenseDraft get draft => widget.draft;
  List<double> get widths => widget.widths;
  List<({String id, String name, String category})> get vendors => widget.vendors;
  VoidCallback get onChanged => widget.onChanged;
  VoidCallback get onAdd => widget.onAdd;
  VoidCallback get onRemove => widget.onRemove;
  bool get canRemove => widget.canRemove;

  Widget _field(String initial, String hint, ValueChanged<String> change, {bool amount = false}) =>
    TextFormField(initialValue: amount && initial.isNotEmpty ? NumberFormat('#,##0').format(int.parse(initial)) : initial, style: const TextStyle(fontSize: 13),
      keyboardType: amount ? TextInputType.number : TextInputType.text,
      inputFormatters: amount ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')), const _ExpenseNumberFormatter()] : null,
      onChanged: (v) { change(amount ? v.replaceAll(',', '') : v); onChanged(); },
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
      LayoutBuilder(builder: (context, constraints) => DropdownMenu<String>(
        key: ValueKey(draft.vendorId),
        width: constraints.maxWidth,
        menuHeight: 280,
        enabled: vendors.isNotEmpty,
        initialSelection: vendors.any((v) => v.id == draft.vendorId) ? draft.vendorId : null,
        hintText: '업체 선택',
        enableFilter: true,
        requestFocusOnTap: true,
        textStyle: const TextStyle(fontSize: 13),
        inputDecorationTheme: InputDecorationTheme(
          isDense: true, constraints: const BoxConstraints.tightFor(height: 34),
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(5))),
        menuStyle: const MenuStyle(backgroundColor: WidgetStatePropertyAll(Colors.white)),
        filterCallback: (entries, query) {
          final q = query.trim().toLowerCase();
          return entries.where((entry) {
            final v = vendors.firstWhere((v) => v.id == entry.value);
            return '${v.name} ${v.category}'.toLowerCase().contains(q);
          }).toList();
        },
        dropdownMenuEntries: [for (final v in vendors)
          DropdownMenuEntry(value: v.id, label: v.name,
            labelWidget: Text('${v.name} · ${v.category}', style: const TextStyle(fontSize: 13)))],
        onSelected: (id) {
          if (id == null) return;
          final v = vendors.firstWhere((v) => v.id == id);
          draft.vendorId = v.id; draft.vendor = v.name; draft.category = v.category;
          onChanged();
        },
      )),
      _field(draft.supply, '별도', (v) => draft.supply = v, amount: true),
      Text(draft.includedText, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
      _field(draft.memo, '세부사항', (v) => draft.memo = v),
      Tooltip(message: '${draft.year}년 기준 월일 입력', child: TextFormField(
        initialValue: draft.dateInput,
        style: const TextStyle(fontSize: 13),
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')), const _ExpenseDateFormatter()],
        onChanged: (v) { draft.setDateInput(v); onChanged(); },
        decoration: InputDecoration(hintText: 'MM/DD', isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFFDDE5E3))),
          enabledBorder: draft.dateInput.length == 5 && draft.date == null
            ? OutlineInputBorder(borderRadius: BorderRadius.circular(5), borderSide: const BorderSide(color: Color(0xFFB84040)))
            : null),
      )),
    ];
    return Container(height: 42, decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFDDE5E3)))),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          SizedBox(width: widths[i], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: cells[i])),
      ]));
  }
}

class _ExpenseNumberFormatter extends TextInputFormatter {
  const _ExpenseNumberFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(',', '');
    if (digits.isEmpty) return const TextEditingValue();
    final n = int.tryParse(digits);
    if (n == null || n > 900000000000000) return oldValue;
    final formatted = NumberFormat('#,##0').format(n);
    final end = newValue.selection.extentOffset.clamp(0, newValue.text.length).toInt();
    final remaining = newValue.text.substring(end).replaceAll(',', '').length;
    var cursor = formatted.length;
    var count = 0;
    while (cursor > 0 && count < remaining) {
      cursor--;
      if (formatted[cursor] != ',') count++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: cursor));
  }
}

class _ExpenseDateFormatter extends TextInputFormatter {
  const _ExpenseDateFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('/', '');
    if (digits.length > 4) return oldValue;
    final formatted = digits.length > 2 ? '${digits.substring(0, 2)}/${digits.substring(2)}' : digits;
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}
