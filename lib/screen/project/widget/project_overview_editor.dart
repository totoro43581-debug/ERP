import 'package:flutter/material.dart';

Future<void> showProjectFieldEditor(BuildContext context, {
  required String title, required String initial,
  required Future<void> Function(String) save,
  bool memo = false, bool date = false,
}) => showDialog<void>(context: context, barrierDismissible: false,
  builder: (_) => _FieldEditor(title: title, initial: initial, save: save, memo: memo, date: date));

class _FieldEditor extends StatefulWidget {
  final String title, initial;
  final bool memo, date;
  final Future<void> Function(String) save;
  const _FieldEditor({required this.title, required this.initial, required this.save, required this.memo, required this.date});
  @override
  State<_FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState extends State<_FieldEditor> {
  late final controller = TextEditingController(text: widget.initial);
  bool saving = false;
  String? error;
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (saving) return;
    final raw = controller.text.trim();
    final parsed = widget.date ? DateTime.tryParse(raw) : null;
    if (widget.date && parsed == null) {
      setState(() => error = '날짜를 선택하세요.'); return;
    }
    setState(() { saving = true; error = null; });
    try {
      await widget.save(widget.date ? parsed!.toIso8601String() : raw);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() { saving = false; error = e is StateError ? e.message.toString() : '저장 실패. 다시 시도하세요.'; });
    }
  }

  Future<void> pick() async {
    final first = DateTime(1900), last = DateTime(2200);
    final current = DateTime.tryParse(controller.text) ?? DateTime.now();
    final selected = await showDatePicker(context: context,
      initialDate: current.isBefore(first) || current.isAfter(last) ? DateTime.now() : current,
      firstDate: first, lastDate: last);
    if (selected != null && mounted) setState(() => controller.text = selected.toIso8601String().split('T').first);
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: !saving, child: AlertDialog(
    title: Text(widget.title, style: const TextStyle(fontSize: 16)),
    content: SizedBox(width: 360, child: TextField(controller: controller,
      enabled: !saving, readOnly: widget.date, onTap: widget.date ? pick : null,
      autofocus: !widget.date, maxLines: widget.memo ? 4 : 1,
      decoration: InputDecoration(border: const OutlineInputBorder(), errorText: error,
        suffixIcon: widget.date ? const Icon(Icons.calendar_today_outlined) : null))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.of(context).pop(), child: const Text('취소')),
      FilledButton(onPressed: saving ? null : submit, child: Text(saving ? '저장 중' : '저장')),
    ],
  ));
}
