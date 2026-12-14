import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';

typedef ReceptionEntry = ({
  String id,
  Map<String, dynamic> data,
  Map<String, String> values
});

class ReceptionGrid extends StatefulWidget {
  final double width;
  final List<ReceptionEntry> entries;
  final Set<String> selected;
  final void Function(String, bool) onSelect;
  final ValueChanged<String>? onEdit;
  final ValueChanged<Map<String, dynamic>>? onDetail;
  const ReceptionGrid(
      {super.key,
      required this.width,
      required this.entries,
      required this.selected,
      required this.onSelect,
      this.onEdit,
      this.onDetail});
  @override
  State<ReceptionGrid> createState() => _ReceptionGridState();
}

class _ReceptionGridState extends State<ReceptionGrid> {
  String? open;
  static const widths = <String, double>{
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
    final w = widget.width.clamp(280.0, double.infinity);
    const controls = 42.0 + 72.0; // 선택, 수정
    final hasHidden = w < controls + widths.values.reduce((a, b) => a + b);
    double remaining = w - controls - (hasHidden ? 42 : 0);
    final visible = <String>{};
    for (final name in [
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
      if (remaining < size) break;
      visible.add(name);
      remaining -= size;
    }
    final columns = widths.keys.where(visible.contains).toList();
    Widget line(ReceptionEntry? item) {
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
                    onTap: item == null
                        ? null
                        : () => widget.onDetail?.call(item.data),
                    child: Row(children: [
                      for (final key in columns)
                        SizedBox(
                            width: widths[key]! +
                                remaining *
                                    (key == '프로젝트명' ? 3 : 1) /
                                    (columns.length +
                                        (visible.contains('프로젝트명') ? 2 : 0)),
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                child: Text(
                                    item == null ? key : item.values[key] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.black,
                                        fontWeight: item == null
                                            ? FontWeight.w600
                                            : FontWeight.normal))))
                    ]))),
            SizedBox(
                width: 72,
                child: Center(
                    child: item == null
                        ? const Text('관리')
                        : WebCommonButton.pill(
                            text: '수정',
                            type: WebButtonType.edit,
                            minWidth: 56,
                            height: 28,
                            onPressed: () => widget.onEdit?.call(item.id))))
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
  }
}
