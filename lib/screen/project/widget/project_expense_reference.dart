import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_database.dart';

class ProjectExpenseReference extends StatefulWidget {
  final String projectId;
  final int? execution;
  const ProjectExpenseReference({super.key, required this.projectId, required this.execution});

  @override
  State<ProjectExpenseReference> createState() => _ProjectExpenseReferenceState();
}

class _ProjectExpenseReferenceState extends State<ProjectExpenseReference> {
  int? _customer;
  List<Map<String, dynamic>> _lines = [];
  String _message = '계약 견적서 조회 중…';
  bool _error = false;
  final _money = NumberFormat('#,##0.###');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _error = false; _customer = null; _lines = []; _message = '계약 견적서 조회 중…'; });
    try {
      final project = (await ErpStore.instance.collection('receptions').doc(widget.projectId).get()).data();
      if (project == null || project['isDeleted'] == true) throw StateError('계약 정보 없음');
      final id = (project['contractEstimate'] ?? '').toString().trim();
      final supply = int.tryParse('${project['payTotalSupply']}');
      if (id.isEmpty || supply == null || supply <= 0) {
        if (mounted) setState(() => _message = '계약 견적서 및 공급가액을 확인하세요.');
        return;
      }
      final estimate = await EstimateDatabase.read(id);
      if (estimate['receptionId']?.toString() != widget.projectId) {
        if (mounted) setState(() => _message = '계약 견적서의 현장 연결을 확인하세요.');
        return;
      }
      final raw = estimate['estimateLines'];
      if (raw is! List) throw StateError('견적 품목 정보 없음');
      final lines = <Map<String, dynamic>>[];
      for (final item in raw) {
        if (item is! Map) throw StateError('견적 품목 형식 오류');
        final amount = num.tryParse('${item['amount']}');
        if (amount == null || !amount.isFinite) throw StateError('견적 금액 형식 오류');
        if (amount != 0) lines.add(Map<String, dynamic>.from(item));
      }
      if (mounted) setState(() { _customer = supply; _lines = lines; _message = '표시할 견적 품목이 없습니다.'; });
    } catch (_) {
      if (mounted) setState(() { _error = true; _message = '계약 견적서 조회 실패'; });
    }
  }

  String _won(num? amount) => amount == null ? '—' : '${_money.format(amount)}원';

  @override
  Widget build(BuildContext context) {
    final customer = _customer;
    final execution = widget.execution;
    final margin = customer == null || execution == null ? null : customer - execution;
    final rate = margin == null || customer == null || customer == 0 ? '—' : '${(margin / customer * 100).toStringAsFixed(2)}%';
    final values = [('고객가 (VAT 별도)', _won(customer)), ('실행가 (VAT 별도)', _won(execution)),
      ('현재 마진 (VAT 별도)', _won(margin)), ('마진율', rate)];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF285B51), borderRadius: BorderRadius.circular(5)),
        child: Column(children: [
          for (final (label, value) in values)
            Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14))),
              Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600))),
            ])),
        ])),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDDE5E3)), borderRadius: BorderRadius.circular(5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('고객 견적내역', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (_lines.isEmpty) Text(_message, style: const TextStyle(fontSize: 13, color: Color(0xFF66736F))),
          if (_error) TextButton(onPressed: _load, child: const Text('다시 시도')),
          if (_lines.isNotEmpty) ...[
            const Text('품목별 금액 (VAT 포함)', style: TextStyle(fontSize: 13, color: Color(0xFF66736F))),
            for (final line in _lines)
              Container(padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFDDE5E3)))),
                child: Row(children: [
                  Expanded(child: Text('${line['group'] ?? ''} · ${line['name'] ?? ''}', style: const TextStyle(fontSize: 13))),
                  const SizedBox(width: 6),
                  Text(_won(num.tryParse('${line['amount']}')), style: const TextStyle(fontSize: 13)),
                ])),
          ],
        ])),
    ]);
  }
}
