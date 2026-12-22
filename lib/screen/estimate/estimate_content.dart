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

  final _representatives = <String, EstimateLine>{};

  String? folderName(EstimateLine line) {
    final code = line.code ?? '';
    const fixed = <String, String>{
      '17-012':'조명(기본형)','17-013':'조명(기본형)','17-014':'조명(기본형)','17-015':'조명(기본형)',
      '17-016':'조명(중가형)','17-017':'조명(중가형)','17-018':'조명(중가형)','17-019':'조명(중가형)',
      '17-020':'콘센트, 스위치','17-021':'콘센트, 스위치','17-022':'콘센트, 스위치','17-023':'콘센트, 스위치',
      '20-002':'거실 벽 석고 1P시공 (도배마감)','20-003':'거실 벽 석고 1P시공 (도배마감)','20-004':'거실 벽 석고 1P시공 (도배마감)','20-005':'거실 벽 석고 1P시공 (도배마감)','20-006':'거실 벽 석고 1P시공 (도배마감)',
      '20-007':'거실 벽 석고 2P시공 (도장마감)','20-008':'거실 벽 석고 2P시공 (도장마감)','20-009':'거실 벽 석고 2P시공 (도장마감)','20-010':'거실 벽 석고 2P시공 (도장마감)','20-011':'거실 벽 석고 2P시공 (도장마감)',
      '20-012':'거실우물','20-013':'거실우물','20-014':'거실우물','20-015':'거실우물','20-016':'거실우물',
      '20-017':'거실확장(단열작업)','20-018':'거실확장(단열작업)','20-019':'거실확장(단열작업)','20-020':'거실확장(단열작업)','20-021':'거실확장(단열작업)',
      '07-003':'신발장','07-004':'신발장',
      '08-002':'인조대리석','08-015':'인조대리석',
      '08-001':'키큰장','08-004':'키큰장','08-006':'키큰장','08-020':'키큰장','08-021':'키큰장',
      '08-005':'기본후드','08-007':'기본후드','08-008':'기본후드','08-009':'기본후드','08-011':'기본후드','08-016':'기본후드',
      '08-003':'싱크볼','08-010':'싱크볼','08-014':'싱크볼','08-019':'싱크볼',
      '16-001':'샷시','16-006':'샷시','16-007':'샷시','16-010':'샷시','16-016':'샷시','16-017':'샷시',
      '16-012':'싱크대','16-013':'싱크대','16-014':'싱크대','16-015':'싱크대',
      '17-008':'조명(고가형)','17-009':'조명(고가형)','17-010':'조명(고가형)','17-011':'조명(고가형)',
    };
    if (fixed.containsKey(code)) return fixed[code];
    if (!code.startsWith('09-') && !code.startsWith('10-')) return null;
    if (const {'밀폐형','샤워부스','투명 600'}.contains(line.name)) return '파티션';
    if (line.name == '조적욕조') return '욕조';
    return const {'거울','샤워기 수전','세면대','세면대수전','수납장','슬라이드바','악세서리','양변기','욕조','욕조철거','코너선반'}.contains(line.name) ? line.name : null;
  }

  Widget editor(EstimateLine line, List<EstimateLine> list, {VoidCallback? onFolderTap, bool folderOpen = false}) => EstimateLineEditor(
    onFolderTap: onFolderTap, folderOpen: folderOpen,
    key: ObjectKey(line), line: line, customerMode: widget.customerMode,
    changed: () { setState(() {}); widget.changed(); },
    isAdditional: line.isAdditional,
    remove: () { setState(() => list.remove(line)); widget.changed(); },
  );

  List<Widget> folderRows(String group, List<EstimateLine> list, List<EstimateLine> matches) {
    final result = <Widget>[];
    final seen = <String>{};
    for (final line in matches) {
      final name = folderName(line);
      if (name == null) { result.add(editor(line, list)); continue; }
      if (!seen.add(name)) continue;
      final members = list.where((l) => folderName(l) == name).toList();
      final id = 'folder:$group:$name';
      final multi = const {'신발장','키큰장','수납장','샷시'}.contains(name);
      final active = members.where((l) => l.quantity > 0 || l.isAdditional || l.isExcluded).toList();
      final preferred = _representatives[id];
      final representative = active.isNotEmpty
          ? (active.contains(preferred) ? preferred! : active.first)
          : (members.contains(preferred) ? preferred! : members.firstWhere((l) => l.name == name, orElse: () => members.first));
      final top = active.isEmpty ? [representative] : [representative, ...active.where((l) => l != representative)];
      final show = query.isEmpty ? expanded.contains(id) : !expanded.contains('search:$id');
      if (members.length < 2) {
        result.add(editor(representative, list));
        continue;
      }
      result.add(editor(representative, list,
        folderOpen: show,
        onFolderTap: () => setState(() {
          final toggle = query.isEmpty ? id : 'search:$id';
          if (!expanded.add(toggle)) expanded.remove(toggle);
        }),
      ));
      for (final item in top.where((l) => l != representative)) {
        result.add(Padding(padding: const EdgeInsets.only(left: 30), child: editor(item, list)));
      }
      if (show) {
        for (final item in members.where((l) => !top.contains(l))) {
          result.add(Row(children: [
            SizedBox(width: 52, child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: const Color(0xff285b51)),
              onPressed: () {
                setState(() {
                  if (multi) {
                    if (item.quantity == 0) item.quantity = 1;
                  } else {
                    item.quantity = representative.quantity > 0 ? representative.quantity : 1;
                    item.isAdditional = representative.isAdditional;
                    item.isExcluded = false;
                    representative.quantity = 0;
                    representative.isAdditional = false;
                    representative.isExcluded = false;
                    representative.syncStatus();
                    expanded.remove(id);
                  }
                  item.syncStatus();
                  _representatives[id] = item;
                });
                widget.changed();
              },
              child: Text(multi ? '추가' : '선택', style: const TextStyle(fontSize: 12)),
            )),
            Expanded(child: editor(item, list)),
          ]));
        }
      }
    }
    return result;
  }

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
    return ListView(padding: const EdgeInsets.all(8), children: [
      if (!widget.customerMode)
        Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: TextField(
                onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                    isDense: true,
                    hintText: '공종 · 품목 검색',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 30),
                    prefixIcon: const Icon(Icons.search, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4))))),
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
          color: show ? const Color(0xffdde5e3) : Colors.white,
          child: ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              minTileHeight: 32,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              onTap: widget.customerMode
                  ? null
                  : () => setState(() {
                        if (!expanded.add(toggle)) expanded.remove(toggle);
                      }),
              leading: widget.customerMode
                  ? null
                  : Icon(show ? Icons.expand_less : Icons.expand_more, color: Colors.black),
              title: Text('${index + 1}. $key',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              trailing: Text(won(widget.draft.subtotal(key)),
                  style: const TextStyle(fontWeight: FontWeight.bold)))),
      if (show) ...[
        if (!widget.customerMode)
          LayoutBuilder(
              builder: (_, box) => box.maxWidth < 764
                  ? const SizedBox.shrink()
                  : Container(
                      color: const Color(0xff285b51),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      child: DefaultTextStyle(
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          child: estimateColumns(
                              const Text('소분류'),
                              const Text('설명'),
                              const Text('단위'),
                              const Text('단가', textAlign: TextAlign.right),
                              const Text('물량(수량)', textAlign: TextAlign.center),
                              const Text('금액', textAlign: TextAlign.right))))),
        if (widget.customerMode)
          for (final line in matches) editor(line, list)
        else
          ...folderRows(key, list, matches),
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
      const Divider(height: 1, color: Color(0xffdde5e3))
    ];
  }
}
