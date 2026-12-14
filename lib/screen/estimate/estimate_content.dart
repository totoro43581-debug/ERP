import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_line_editor.dart';

class EstimateContent extends StatefulWidget {
  final EstimateDraft draft;
  final VoidCallback changed;
  const EstimateContent(
      {super.key, required this.draft, required this.changed});
  @override
  State<EstimateContent> createState() => _ContentState();
}

class _ContentState extends State<EstimateContent> {
  String query = '';
  final expanded = <String>{};
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final groups = draft.groups.keys.toList();
    return ListView(padding: const EdgeInsets.all(12), children: [
      TextField(
          decoration: const InputDecoration(
              hintText: '공종 · 품목 · 규격 검색',
              prefixIcon: Icon(Icons.search),
              isDense: true,
              border: OutlineInputBorder()),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase())),
      const SizedBox(height: 10),
      for (final (i, key) in groups.indexed) ...section(key, i),
    ]);
  }

  List<Widget> section(String key, int index) {
    final list = widget.draft.groups[key]!;
    final matches = key.toLowerCase().contains(query)
        ? list
        : list
            .where((l) =>
                l.custom || '${l.name} ${l.unit}'.toLowerCase().contains(query))
            .toList();
    if (matches.isEmpty) return [];
    final show = query.isNotEmpty
        ? !expanded.contains('search:$key')
        : expanded.contains(key);
    final toggle = query.isEmpty ? key : 'search:$key';
    return [
      Material(
          color: show ? const Color(0xffdceeff) : Colors.white,
          child: ListTile(
              onTap: () => setState(() {
                    if (!expanded.add(toggle)) expanded.remove(toggle);
                  }),
              leading: Icon(show ? Icons.expand_less : Icons.expand_more,
                  color: Colors.black),
              title: Text('${index + 1}. $key',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              trailing: Text(won(widget.draft.subtotal(key)),
                  style: const TextStyle(fontWeight: FontWeight.bold)))),
      if (show) ...[
        LayoutBuilder(
            builder: (_, box) => box.maxWidth < 680
                ? const SizedBox.shrink()
                : Container(
                    color: Colors.black,
                    padding: const EdgeInsets.all(10),
                    child: DefaultTextStyle(
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13),
                        child: estimateColumns(
                            const Text('소분류'),
                            const Text('단위 / 규격'),
                            const Text('단가', textAlign: TextAlign.right),
                            const Text('물량(수량)', textAlign: TextAlign.center),
                            const Text('금액', textAlign: TextAlign.right))))),
        for (final line in matches)
          EstimateLineEditor(
              key: ObjectKey(line),
              line: line,
              changed: widget.changed,
              remove: () {
                list.remove(line);
                widget.changed();
              }),
        Center(
            child: TextButton.icon(
                onPressed: () {
                  list.add(EstimateLine(null, '', '', 0));
                  widget.changed();
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('직접 입력 행 추가'))),
      ],
      const Divider(height: 1, color: Color(0xffdceeff))
    ];
  }
}
