import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/list/web_list_utils.dart';

typedef GridEntry = ({
  String id,
  Map<String, dynamic> data,
  Map<String, String> values
});

class ResponsiveGrid extends StatefulWidget {
  final void Function(String,bool)? onSort;
  final double? width;
  final Map<String, double>? columnWidths;
  final List<String>? priority;
  final double actionWidth;
  final Widget Function(String)? actions;
  final bool selectable;

  final List<GridEntry> entries;
  final Set<String> selected;
  final void Function(String, bool) onSelect;
  final ValueChanged<String>? onEdit;
  final ValueChanged<Map<String, dynamic>>? onDetail;
  final Widget Function(String key, GridEntry entry)? customCell;
  const ResponsiveGrid(
      {super.key,
      this.onSort, this.width,
      this.columnWidths,
      this.priority,
      this.actionWidth = 72,
      this.actions,
      this.selectable = true,
      required this.entries,
      required this.selected,
      required this.onSelect,
      this.onEdit,
      this.onDetail,
      this.customCell});
  @override
  State<ResponsiveGrid> createState() => _ResponsiveGridState();
}

class _ResponsiveGridState extends State<ResponsiveGrid> {
  String? open;
  String? _sortKey;
  bool _sortAscending = true;

  static const defaults = <String, double>{
    '번호': 46,
    '지점': 72,
    '공실여부': 68,
    '상담예약일': 120,
    '상담방법': 80,
    '접수일자': 120,
    '접수유형': 80,
    '프로젝트명': 130,
    '동/호수': 60,
    '평수': 48,
    '고객명': 72,
    '연락처': 110,
    '상담/계약': 90
  };
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.hasBoundedWidth ? box.maxWidth : widget.width!;
      final widths = widget.columnWidths ?? defaults;
      final controls =
          (widget.selectable ? 42.0 : 0.0) + widget.actionWidth; // 선택, 수정
      final hasHidden = w < controls + widths.values.reduce((a, b) => a + b);
      double remaining = w - controls - (hasHidden ? 42 : 0);
      final visible = <String>{};
      for (final name in widget.priority ??
          const [
            '고객명',
            '프로젝트명',
            '연락처',
            '접수일자',
            '번호',
            '상담예약일',
            '지점',
            '접수유형',
            '상담방법',
            '상담/계약',
            '공실여부',
            '동/호수',
            '평수'
          ]) {
        final size = widths[name]!;
        if (remaining < size && visible.isNotEmpty) break;
        if (remaining < size) {
          visible.add(name);
          break;
        }
        visible.add(name);
        remaining -= size;
      }
      final columns = widths.keys.where(visible.contains).toList();

      final entries = List<GridEntry>.from(widget.entries);
      if (_sortKey != null && widget.onSort==null) {
        entries.sort((a, b) {
          final valA = a.values[_sortKey!] ?? '';
          final valB = b.values[_sortKey!] ?? '';
          final numA = double.tryParse(valA.replaceAll(RegExp(r'[^0-9.-]'), ''));
          final numB = double.tryParse(valB.replaceAll(RegExp(r'[^0-9.-]'), ''));
          int cmp;
          if (numA != null && numB != null) {
            cmp = numA.compareTo(numB);
          } else {
            cmp = valA.compareTo(valB);
          }
          return _sortAscending ? cmp : -cmp;
        });
      }

      Widget line(GridEntry? item) {
        final expanded = hasHidden && item != null && open == item.id;
        final checked = item != null && widget.selected.contains(item.id);
        final assigned = item == null ? true : WebListUtils.isAssigned(item.data);
        return Container(
            height: 42,
            decoration: BoxDecoration(
                color: item == null
                    ? const Color(0xffdceeff)
                    : expanded || checked
                        ? const Color(0xffeff7ff)
                        : assigned
                            ? Colors.white
                            : const Color(0xfff7fbff),
                border:
                    const Border(bottom: BorderSide(color: Color(0xffdceeff)))),
            child: Row(children: [
              if (hasHidden)
                SizedBox(
                    width: 42,
                    child: item == null
                        ? null
                        : IconButton(
                            tooltip: expanded ? '숨은 열 접기' : '숨은 열 펼치기',
                            icon: Icon(
                                expanded
                                    ? Icons.remove_circle_outline
                                    : Icons.add_circle_outline,
                                size: 19,
                                color: Colors.black),
                            onPressed: () => setState(
                                () => open = expanded ? null : item.id))),
              if (widget.selectable)
                SizedBox(
                    width: 42,
                    child: item == null
                        ? null
                        : Checkbox(
                            value: checked,
                            onChanged: (v) =>
                                widget.onSelect(item.id, v ?? false))),
              Expanded(
                  child: InkWell(
                      onTap: item == null || widget.onDetail == null
                          ? null
                          : () => widget.onDetail?.call(item.data),
                      child: Row(children: [
                        for (final key in columns)
                          Container(
                              alignment: Alignment.centerLeft,
                              decoration: const BoxDecoration(
                                  border: Border(
                                      right: BorderSide(
                                          color: Color(0xffdceeff),
                                          width: 0.5))),
                              width: columns.length == 1
                                  ? w - controls - (hasHidden ? 42 : 0)
                                  : widths[key]! +
                                      remaining *
                                          (key == '프로젝트명' ? 3 : 1) /
                                          (columns.length +
                                              (visible.contains('프로젝트명')
                                                  ? 2
                                                  : 0)),
                              child: item == null
                                  ? InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (_sortKey == key) {
                                            _sortAscending = !_sortAscending;
                                          } else {
                                            _sortKey = key;
                                            _sortAscending = true;
                                          }
                                        });
                                        widget.onSort?.call(key,_sortAscending);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                key,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.left,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                            if (_sortKey == key)
                                              Icon(
                                                _sortAscending
                                                    ? Icons.arrow_drop_up
                                                    : Icons.arrow_drop_down,
                                                size: 16,
                                              ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : (widget.customCell?.call(key, item) ??
                                      Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(
                                              item.values[key] ?? '',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.left,
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.normal)))))
                      ]))),
              if (widget.actionWidth > 0)
                SizedBox(
                    width: widget.actionWidth,
                    child: Center(
                        child: item == null
                            ? const Text('관리')
                            : widget.actions?.call(item.id) ??
                                WebCommonButton.pill(
                                    text: '수정',
                                    type: WebButtonType.edit,
                                    minWidth: 56,
                                    height: 28,
                                    onPressed: () =>
                                        widget.onEdit?.call(item.id))))
            ]));
      }

      return SizedBox(
          width: w,
          child: Column(children: [
            line(null),
            for (final item in entries) ...[
              line(item),
              if (hasHidden && open == item.id)
                Container(
                    width: w,
                    padding: const EdgeInsets.all(16),
                    color: const Color(0xfff3f9ff),
                    child: SelectionArea(
                        child: Wrap(runSpacing: 10, children: [
                      for (final field in item.values.entries)
                        if (widths.containsKey(field.key) &&
                            !visible.contains(field.key))
                          SizedBox(
                              width: field.key == '프로젝트명'
                                  ? w - 32
                                  : (w - 32) / ((w - 32) ~/ 265).clamp(1, 4),
                              child: Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                            width: 88,
                                            child: Text(field.key,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600))),
                                        Expanded(
                                            child: Text(field.value.isEmpty
                                                ? '—'
                                                : field.value))
                                      ])))
                    ])))
            ]
          ]));
    });
  }
}
