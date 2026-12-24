import 'package:flutter/material.dart';

Future<void> showProjectFieldEditor(BuildContext context, {
  required String title, required String initial,
  required Future<void> Function(String) save,
  bool memo = false, bool date = false,
  Map<String, String>? sourceMemos,
}) => showDialog<void>(context: context, barrierDismissible: false,
  builder: (_) => _FieldEditor(title: title, initial: initial, save: save, memo: memo, date: date, sourceMemos: sourceMemos));

class _FieldEditor extends StatefulWidget {
  final String title, initial;
  final bool memo, date;
  final Map<String, String>? sourceMemos;
  final Future<void> Function(String) save;
  const _FieldEditor({required this.title, required this.initial, required this.save, required this.memo, required this.date, this.sourceMemos});
  @override
  State<_FieldEditor> createState() => _FieldEditorState();
}

class _FieldEditorState extends State<_FieldEditor> {
  late final controller = TextEditingController(text: widget.initial);
  late DateTime selectedDate = DateTime.tryParse(widget.initial) ?? DateTime.now();
  bool saving = false;
  String? error;
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (saving) return;
    final raw = controller.text.trim();
    final parsed = widget.date ? DateTime(selectedDate.year, selectedDate.month, selectedDate.day) : null;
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

  void _importMemos() {
    var draft = controller.text.trim();
    for (final entry in widget.sourceMemos!.entries) {
      if (entry.value.trim().isEmpty) continue;
      final block = '[${entry.key}] ${entry.value.trim()}';
      if (!draft.contains(block)) {
        draft = draft.isEmpty ? block : '$draft\n$block';
      }
    }
    controller.text = draft;
    controller.selection = TextSelection.collapsed(offset: draft.length);
  }

  Widget _textEditor() => TextField(controller: controller, enabled: !saving,
    autofocus: true, maxLines: widget.memo ? 4 : 1,
    decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)), errorText: error));

  Widget _remarksEditor() => SingleChildScrollView(child: Column(
    mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('전체 메모', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8), _textEditor(), const SizedBox(height: 12),
      Row(children: [
        const Expanded(child: Text('결제 차수별 메모', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
        TextButton(onPressed: saving || !widget.sourceMemos!.values.any((v) => v.trim().isNotEmpty) ? null : _importMemos,
          child: const Text('메모 가져오기')),
      ]),
      for (final entry in widget.sourceMemos!.entries) ...[
        const Divider(height: 1, color: Color(0xFFDDE5E3)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 84, child: Text(entry.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          Expanded(child: Text(entry.value.trim().isEmpty ? '미작성' : entry.value, style: const TextStyle(fontSize: 13))),
        ])),
      ],
    ],
  ));

  @override
  Widget build(BuildContext context) => PopScope(canPop: !saving, child: AlertDialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
    title: Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    content: SizedBox(width: widget.date ? 320 : widget.sourceMemos != null ? 440 : 360, child: widget.date
      ? Column(mainAxisSize: MainAxisSize.min, children: [
          IgnorePointer(ignoring: saving, child: CalendarDatePicker(
            initialDate: selectedDate,
            firstDate: DateTime(selectedDate.year < 1900 ? selectedDate.year : 1900),
            lastDate: DateTime(selectedDate.year > 2200 ? selectedDate.year : 2200, 12, 31),
            onDateChanged: (d) => setState(() { selectedDate = d; error = null; }),
          )),
          const Divider(height: 1, color: Color(0xFFDDE5E3)),
          Padding(padding: const EdgeInsets.symmetric(vertical: 8),
            child: Align(alignment: Alignment.centerLeft,
              child: Text(selectedDate.toIso8601String().split('T').first,
                style: const TextStyle(fontSize: 14, color: Color(0xFF285B51))))),
          if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
        ])
      : widget.sourceMemos != null ? _remarksEditor() : _textEditor()),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.of(context).pop(), child: const Text('취소')),
      FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF285B51), minimumSize: const Size(72, 30), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), onPressed: saving ? null : submit, child: Text(saving ? '저장 중' : '저장')),
    ],
  ));
}

Future<String?> showProjectMemoTarget(BuildContext context, {
  required String title, required Map<String, String> projects,
}) => showDialog<String>(context: context, builder: (context) => AlertDialog(
  backgroundColor: Colors.white,
  surfaceTintColor: Colors.transparent,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  title: Text(title, style: const TextStyle(fontSize: 16)),
  content: SizedBox(width: 420, child: ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 320),
    child: ListView(shrinkWrap: true, children: [
      const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('메모를 작성할 프로젝트를 선택하세요.')),
      for (final entry in projects.entries)
        ListTile(dense: true, title: Text(entry.value, style: const TextStyle(fontSize: 14)),
          onTap: () => Navigator.of(context).pop(entry.key)),
    ]),
  )),
  actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('취소'))],
));
