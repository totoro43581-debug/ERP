import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_line_editor.dart';

class EstimateContent extends StatefulWidget {
  final EstimateDraft draft;
  final bool customerMode;
  final VoidCallback changed;
  final Set<String> previousNames;

  const EstimateContent({
    super.key,
    required this.draft,
    this.customerMode = false,
    required this.changed,
    this.previousNames = const {},
  });

  @override
  State<EstimateContent> createState() => _ContentState();
}

class _ContentState extends State<EstimateContent> {
  String query = '';
  final expanded = <String>{};

  Widget estimateColumns(Widget c1, Widget c2, Widget c3, Widget c4, Widget c5, Widget c6) {
    return Row(children: [
      Expanded(flex: 3, child: c1),
      const SizedBox(width: 8),
      Expanded(flex: 2, child: c2),
      const SizedBox(width: 8),
      SizedBox(width: 80, child: c3),
      const SizedBox(width: 8),
      SizedBox(width: 100, child: c4),
      const SizedBox(width: 8),
      SizedBox(width: 140, child: c5),
      const SizedBox(width: 8),
      SizedBox(width: 100, child: c6),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final groups = draft.groups.keys.toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (!widget.customerMode)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
                onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                    isDense: true,
                    hintText: '공종 · 품목 검색',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))))),
      for (final (i, key) in groups.indexed) ...section(key, i),
    ]);
  }

  List<Widget> section(String key, int index) {
    final list = widget.draft.groups[key]!;
    final matches = widget.customerMode
        ? list.where((l) => l.quantity > 0).toList()
        : (key.toLowerCase().contains(query)
            ? list
            : list.where((l) => l.custom || '${l.name} ${l.unit}'.toLowerCase().contains(query)).toList());
    if (matches.isEmpty) return [];
    final show = query.isNotEmpty
        ? !expanded.contains('search:$key')
        : (widget.customerMode || expanded.contains(key));
    final toggle = query.isEmpty ? key : 'search:$key';
    return [
      Material(
          color: show ? const Color(0xffdceeff) : Colors.white,
          child: ListTile(
              onTap: widget.customerMode
                  ? null
                  : () => setState(() {
                        if (!expanded.add(toggle)) expanded.remove(toggle);
                      }),
              leading: widget.customerMode
                  ? null
                  : Icon(show ? Icons.expand_less : Icons.expand_more, color: Colors.black),
              title: Text('${index + 1}. $key',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              trailing: Text(won(widget.draft.subtotal(key)),
                  style: const TextStyle(fontWeight: FontWeight.bold)))),
      if (show) ...[
        if (!widget.customerMode)
          LayoutBuilder(
              builder: (_, box) => box.maxWidth < 764
                  ? const SizedBox.shrink()
                  : Container(
                      color: Colors.black,
                      padding: const EdgeInsets.all(10),
                      child: DefaultTextStyle(
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          child: estimateColumns(
                              const Text('소분류'),
                              const Text('설명'),
                              const Text('단위'),
                              const Text('단가', textAlign: TextAlign.right),
                              const Text('물량(수량)', textAlign: TextAlign.center),
                              const Text('금액', textAlign: TextAlign.right))))),
        for (final line in matches)
          EstimateLineEditor(
              key: ObjectKey(line),
              line: line,
              customerMode: widget.customerMode,
              changed: widget.changed,
              isAdditional: line.isAdditional,
              remove: () {
                list.remove(line);
                widget.changed();
              }),
        if (!widget.customerMode)
          Center(
              child: TextButton.icon(
                  onPressed: () {
                    list.add(EstimateLine(null, '', '', 0, isAdditional: false));
                    widget.changed();
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('직접 입력 행 추가'))),
      ],
      const Divider(height: 1, color: Color(0xffdceeff))
    ];
  }
}
