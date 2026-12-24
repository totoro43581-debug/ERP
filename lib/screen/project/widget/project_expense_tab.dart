import 'package:flutter/material.dart';
import 'expense_input_row.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';

class ProjectExpenseTabContent extends StatefulWidget {
  const ProjectExpenseTabContent({super.key});

  @override
  State<ProjectExpenseTabContent> createState() => _ProjectExpenseTabContentState();
}

class _ProjectExpenseTabContentState extends State<ProjectExpenseTabContent> {
  final _rows = <ExpenseDraft>[ExpenseDraft()];
  List<({String id, String name, String category})> _vendors = [];
  bool _vendorLoading = true;
  bool _vendorError = false;
  @override
  void initState() {
    super.initState();
    _loadVendors();
  }
  Future<void> _loadVendors() async {
    try {
      final qs = await ErpStore.instance.collection('receptions').get();
      final vendors = <({String id, String name, String category})>[];
      for (final doc in qs.docs) {
        final d = doc.data();
        if (d['isVendor'] != true || d['isDeleted'] == true) continue;
        final name = (d['vendorName'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        vendors.add((id: doc.id, name: name, category: (d['category'] ?? '').toString()));
      }
      vendors.sort((a,b) => a.name.compareTo(b.name));
      if (mounted) setState(() { _vendors = vendors; _vendorLoading = false; _vendorError = false; });
    } catch (_) {
      if (mounted) setState(() { _vendorLoading = false; _vendorError = true; });
    }
  }
  String get _total => NumberFormat('#,##0').format(_rows.fold<int>(0, (sum, row) => sum + (int.tryParse(row.supply) ?? 0)));
  Future<void> _remove(ExpenseDraft row) async {
    if (_rows.length <= 1) return;
    if (!row.isEmpty) {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('입력행 삭제'), content: const Text('작성 중인 입력행을 삭제하시겠습니까?'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제'))]));
      if (!mounted || ok != true) return;
    }
    if (_rows.length > 1) setState(() => _rows.remove(row));
  }
  static const _teal = Color(0xFF285B51);
  static const _border = Color(0xFFDDE5E3);
  static const _columns = <(String, double)>[
    ('', 62), ('소분류', 120), ('업체 / 일용직', 120),
    ('금액(별도)', 100), ('금액(포함)', 100),
    ('세부사항', 130), ('날짜', 90),
  ];

  Widget _summary() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: _teal, borderRadius: BorderRadius.circular(5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final label in ['고객가 (VAT 별도)', '실행가 (VAT 별도)', '현재 마진 (VAT 별도)', '마진율'])
        Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
          Text(label == '실행가 (VAT 별도)' ? '${_total}원' : '—', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        ])),
    ]),
  );

  Widget _reference() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _summary(),
    const SizedBox(height: 12),
    Container(padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _border), borderRadius: BorderRadius.circular(5)),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('고객 견적내역', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        SizedBox(height: 12),
        Text('계약 견적서 연동 예정', style: TextStyle(fontSize: 13, color: Color(0xFF66736F))),
      ])),
  ]);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    if (constraints.maxWidth < 1000) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _expenseList(), const SizedBox(height: 12), _reference(),
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 7, child: _expenseList()),
      const SizedBox(width: 12),
      Expanded(flex: 3, child: _reference()),
    ]);
  });

  Widget _expenseList() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white,
      border: Border.all(color: _border), borderRadius: BorderRadius.circular(6)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Expanded(child: Text('실행금액 정리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        Text('${_total}원', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _teal)),
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        final total = _columns.fold<double>(0, (sum, c) => sum + c.$2);
        final width = constraints.maxWidth > total ? constraints.maxWidth : total;
        return SingleChildScrollView(scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, child: Column(children: [
            Row(children: [
              for (final c in _columns)
                Container(width: c.$2 * width / total, height: 34,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  color: _teal,
                  child: Text(c.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
            for (final row in _rows)
              ExpenseInputRow(key: ObjectKey(row), draft: row,
                vendors: _vendors,
                widths: [for (final c in _columns) c.$2 * width / total],
                onAdd: () => setState(() => _rows.insert(_rows.indexOf(row) + 1, ExpenseDraft())),
                onRemove: () => _remove(row), canRemove: _rows.length > 1,
                onChanged: () => setState(() {})),
            if (_vendorLoading) const Text('업체 불러오는 중…')
            else if (_vendorError) TextButton(onPressed: _loadVendors, child: const Text('업체 조회 실패 · 다시 시도'))
            else if (_vendors.isEmpty) const Text('등록된 업체가 없습니다.'),
            const Padding(padding: EdgeInsets.all(8), child: Text('입력 테스트용 · 아직 저장되지 않습니다.',
              style: TextStyle(fontSize: 12, color: Color(0xFF66736F)))),
          ])));
      }),
    ]),
  );
}
