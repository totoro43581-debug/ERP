import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';

typedef GridEntry = ({
  String id,
  Map<String, dynamic> data,
  Map<String, String> values
});

class ResponsiveGrid extends StatefulWidget {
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
  const ResponsiveGrid(
      {super.key,
      this.width,
      this.columnWidths,
      this.priority,
      this.actionWidth = 72,
      this.actions,
      this.selectable = true,
      required this.entries,
      required this.selected,
      required this.onSelect,
      this.onEdit,
      this.onDetail});
  @override
  State<ResponsiveGrid> createState() => _ResponsiveGridState();
}

class _ResponsiveGridState extends State<ResponsiveGrid> {
  String? open;
  static const defaults = <String, double>{
    '번호': 52,
    '지점': 84,
    '공실여부': 80,
    '상담예약일': 138,
    '상담방법': 96,
    '접수일자': 138,
    '접수유형': 92,
    '프로젝트명': 156,
    '동/호수': 72,
    '평수': 54,
    '고객명': 84,
    '연락처': 132,
    '상담/계약': 94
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
      Widget line(GridEntry? item) {
        final expanded = hasHidden && item != null && open == item.id;
        final checked = item != null && widget.selected.contains(item.id);
        return Container(
            height: 46,
            decoration: BoxDecoration(
                color: item == null
                    ? const Color(0xffdceeff)
                    : expanded || checked
                        ? const Color(0xffeff7ff)
                        : Colors.white,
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
                          SizedBox(
                              width: columns.length == 1
                                  ? w - controls - (hasHidden ? 42 : 0)
                                  : widths[key]! +
                                      remaining *
                                          (key == '프로젝트명' ? 3 : 1) /
                                          (columns.length +
                                              (visible.contains('프로젝트명')
                                                  ? 2
                                                  : 0)),
                              child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  child: Text(
                                      item == null
                                          ? key
                                          : item.values[key] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.black,
                                          fontWeight: item == null
                                              ? FontWeight.w600
                                              : FontWeight.normal))))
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
            for (final item in widget.entries) ...[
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
