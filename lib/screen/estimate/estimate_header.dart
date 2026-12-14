import 'package:flutter/material.dart';
import 'package:hoho/service/erp_store.dart';
import 'estimate_database.dart';

class EstimateHeader extends StatefulWidget {
  final Map<String, dynamic> data;
  final EstimateManager? manager;
  final ValueChanged<EstimateManager> onManager;
  const EstimateHeader(
      {super.key,
      required this.data,
      required this.manager,
      required this.onManager});
  @override
  State<EstimateHeader> createState() => _HeaderState();
}

class _HeaderState extends State<EstimateHeader> {
  late Future<List<EstimateManager>> staff = EstimateDatabase.managers();
  String value(String key, [String fallback = '']) {
    final s = widget.data[key]?.toString().trim() ?? '';
    return s.isEmpty ? fallback : s;
  }

  String date(String key) {
    final v = widget.data[key];
    if (v is Timestamp)
      return v.toDate().toLocal().toIso8601String().split('T').first;
    return value(key, '미정').split('T').first;
  }

  Widget field(String label, String text, {Widget? extra}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xffdceeff), width: 0.5)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.black87)),
            const SizedBox(height: 6),
            SelectableText(text.isEmpty ? '—' : text,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black)),
            if (extra != null) ...[const SizedBox(height: 5), extra]
          ]));
  Widget managers() => FutureBuilder<List<EstimateManager>>(
      future: staff,
      builder: (_, s) {
        if (s.hasError)
          return TextButton(
              onPressed: () =>
                  setState(() => staff = EstimateDatabase.managers()),
              child: const Text('직원 목록 다시 불러오기'));
        final users = s.data ?? const <EstimateManager>[];
        return Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xffbbdcff))),
            child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: Colors.white,
                    style: const TextStyle(color: Colors.black, fontSize: 13),
                    hint: const Text('선택해주세요'),
                    disabledHint: Text(s.hasData ? '선택 가능한 직원 없음' : '불러오는 중'),
                    items: [
                      for (final u in users)
                        DropdownMenuItem(
                            value: u.id,
                            child:
                                Text(u.name, overflow: TextOverflow.ellipsis))
                    ],
                    onChanged: users.isEmpty
                        ? null
                        : (id) {
                            if (id != null)
                              widget.onManager(
                                  users.firstWhere((u) => u.id == id));
                          })));
      });
  Widget band(List<Widget> items, List<int> weights) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, item) in items.indexed)
          Expanded(flex: weights[i], child: item)
      ]));
  @override
  Widget build(BuildContext context) {
    final area = [value('area1', value('area')), value('area2')]
        .where((v) => v.isNotEmpty)
        .map((v) => v.endsWith('평') ? v : '$v평')
        .join(' / ');
    final fields = [
      field('담당 매니저명', widget.manager?.name ?? value('managerName'),
          extra: managers()),
      field('고객명', value('customerName')),
      field('전화번호', value('phoneFormatted', value('phone', value('phone1')))),
      field('이메일', value('email')),
      field('주소',
          value('address', '${value('address1')} ${value('address2')}').trim()),
      field('면적(공급면적/복층면적)', area),
      field('공사 시작일', date('startDate')),
      field('공사 마감일', date('endDate'))
    ];
    return LayoutBuilder(builder: (_, box) {
      final wide = box.maxWidth >= 720;
      return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
                height: wide ? 62 : 48,
                child: Row(children: [
                  const Icon(Icons.pie_chart, size: 32, color: Colors.black),
                  const SizedBox(width: 6),
                  const Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('DONGRAMI',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1)),
                    Text('H O U S E',
                        style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3))
                  ]),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(children: [
                                if (wide)
                                  const Text('오하우스 가격 정찰제   ',
                                      style: TextStyle(fontSize: 15)),
                                const Text('인테리어 견적서',
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold))
                              ])))),
                ])),
            const Divider(height: 1, color: Colors.black),
            if (wide) ...[
              band(fields.take(4).toList(), [1, 1, 1, 1]),
              band(fields.skip(4).toList(), [3, 1, 1, 1])
            ] else
              ExpansionTile(
                  dense: true,
                  tilePadding: EdgeInsets.zero,
                  title: Text('${value('customerName')} · 기본정보',
                      overflow: TextOverflow.ellipsis),
                  children: [
                    for (int i = 0; i < 8; i += 2)
                      band(fields.sublist(i, i + 2), [1, 1])
                  ])
          ]));
    });
  }
}
