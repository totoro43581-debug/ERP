import 'package:flutter/material.dart';
import 'package:hoho/service/project_margin.dart';
import 'package:hoho/service/project_settlement.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/screen/estimate/estimate_database.dart';

class ProjectExpenseReference extends StatefulWidget {
  final String projectId;
  final int? execution;
  final List<Map<String,dynamic>> expenses;
  const ProjectExpenseReference({super.key, required this.projectId, required this.execution, required this.expenses});

  @override
  State<ProjectExpenseReference> createState() => _ProjectExpenseReferenceState();
}

class _ProjectExpenseReferenceState extends State<ProjectExpenseReference> {
  int? _customer, _contractTotal;
  List<Map<String, dynamic>> _lines = [];
  String _message = '계약 견적서 조회 중…';
  bool _error = false, _estimateLoaded=false;
  final _money = NumberFormat('#,##0.###');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _error = false; _estimateLoaded=false; _customer = null; _contractTotal = null; _lines = []; _message = '계약 견적서 조회 중…'; });
    try {
      await TradeCatalog.load();
      final project = (await ErpStore.instance.collection('receptions').doc(widget.projectId).get()).data();
      if (project == null || project['isDeleted'] == true) throw StateError('계약 정보 없음');
      final id = (project['contractEstimate'] ?? '').toString().trim();
      final supply = ProjectSettlement.money(project['payTotalSupply']);
      final vat=ProjectSettlement.money(project['payTotalVat']);
      final total=ProjectSettlement.money(project['payTotalSum']);
      final validContract=supply!=null&&vat!=null&&total!=null&&total>0&&supply+vat==total;
      if (id.isEmpty) {
        if (mounted) setState(() => _message = '계약 견적서 및 공급가액을 확인하세요.');
        return;
      }
      final snapshot=project['contractEstimateSnapshot'];
      final hasSnapshot=snapshot is Map&&snapshot['estimateId']?.toString()==id&&snapshot['estimate'] is Map&&(snapshot['estimate'] as Map)['estimateLines'] is List;
      final estimate=hasSnapshot?Map<String,dynamic>.from((snapshot as Map)['estimate'] as Map):await EstimateDatabase.read(id);
      if (!hasSnapshot&&(estimate['receptionId']?.toString() != widget.projectId||estimate['isTestEstimate']==true||estimate['isTestEstimate']=='true')) {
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
      if (mounted) setState(() { _customer = validContract?supply:null; _contractTotal=validContract?total:null; _lines = lines; _estimateLoaded=true; _message = '표시할 견적 품목이 없습니다.'; });
    } catch (_) {
      if (mounted) setState(() { _error = true; _message = '계약 견적서 조회 실패'; });
    }
  }

  String _won(num? amount) => amount == null ? '—' : '${_money.format(amount)}원';

  Widget _groupRow(String category,String customer,String execution,String rate,{bool header=false,bool negative=false}) =>
    Container(padding:const EdgeInsets.symmetric(vertical:7),decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:Color(0xFFDDE5E3)))),
      child:Row(children:[
        for(final (i,value) in [category,customer,execution,rate].indexed)
          Expanded(flex:i==0? 3 : i==3? 2 : 3,child:Padding(padding:const EdgeInsets.only(right:3),child:Text(value,
            textAlign:i==0?TextAlign.left:TextAlign.right,
            style:TextStyle(fontSize:12,fontWeight:header?FontWeight.w600:FontWeight.normal,color:i==3&&negative?const Color(0xFFB84040):const Color(0xFF202826))))),
      ]));

  @override
  Widget build(BuildContext context) {
    final customer = _customer;
    final execution = widget.execution;
    final margin = customer == null || execution == null ? null : customer - execution;
    final rate = margin == null || customer == null || customer == 0 ? '—' : '${(margin / customer * 100).toStringAsFixed(2)}%';
    final groups = !_estimateLoaded || _lines.isEmpty || execution == null ? <ProjectMarginRow>[] : ProjectMargin.calculate(_lines, widget.expenses);
    final groupExecution=groups.fold<num>(0,(sum,row)=>sum+row.execution);
    final canCompare=groups.isNotEmpty&&execution!=null&&groupExecution==execution;
    final difference = customer == null ? 0 : customer - groups.fold<num>(0, (sum, row) => sum + row.customer);
    final gross=_lines.fold<num>(0,(sum,l)=>sum+num.parse('${l['amount']}'));
    final reconciled=ProjectSettlement.reconciledAmounts(gross,_contractTotal,customer);
    final estimateSupply=gross*10/11;
    String displayRate(num? value)=>value==null?'—':'${value.toStringAsFixed(2)}%';
    final estimateRate=displayRate(canCompare?ProjectMargin.executionRate(estimateSupply,execution):null);
    final differenceRate=displayRate(ProjectMargin.executionRate(customer,execution));
    final values = [('계약 공급가 (VAT 별도)', _won(customer)), ('실행가 (VAT 별도)', _won(execution)),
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
          const Text('공정별 실행 현황', style: TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
          const SizedBox(height:8),
          const Text('VAT 별도 · 저장된 지출 기준',style:TextStyle(fontSize:12,color:Color(0xFF66736F))),
          if (canCompare) ...[
            if(!reconciled) Text('견적과 계약금액 차이 · 공종별 차이율은 견적 기준\n연결 견적 ${_won(gross)} / 계약 ${_won(_contractTotal)} (VAT 포함)',style:const TextStyle(fontSize:12,color:Color(0xffB84040))),
            _groupRow('통합공종','견적 공급가','실행가','차이율',header:true),
            for(final row in groups)
              _groupRow(row.category,_money.format(row.customer),_money.format(row.execution),row.executionDifferenceRate == null ? '—' : '${row.executionDifferenceRate!.toStringAsFixed(2)}%',negative:row.executionDifference>0),
            _groupRow('견적 기준 합계',_money.format(estimateSupply),_money.format(execution),estimateRate,header:true),
            if(customer!=null&&difference.abs()>0.000001)
              _groupRow('계약 - 견적 차이',_money.format(difference),'—','—'),
            if(customer!=null)_groupRow('계약 기준 합계',_money.format(customer),_money.format(execution),differenceRate,header:true),
            const Padding(padding:EdgeInsets.symmetric(vertical:6),child:Text('차이율 = (실행가 - 고객가) / 고객가 × 100 · 실행가 0원이고 고객가가 있으면 0% 표시(지출 미등록) · 양수 원가 초과 · 실제 이익률과 구분',style:TextStyle(fontSize:12,color:Color(0xFF66736F)))),
          ] else const Text('계약 견적 및 지출 조회 후 표시됩니다.',style:TextStyle(fontSize:13)),
          const Divider(),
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
