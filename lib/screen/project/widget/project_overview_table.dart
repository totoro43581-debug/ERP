import 'package:flutter/material.dart';
import 'project_overview_editor.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/service/project_overview_repository.dart';

class ProjectOverviewTable extends StatefulWidget {
  final List<ErpData> rows;
  final void Function(String, ErpData) onOpen;
  const ProjectOverviewTable({super.key, required this.rows, required this.onOpen});
  @override
  State<ProjectOverviewTable> createState() => _ProjectOverviewTableState();
}

class _ProjectOverviewTableState extends State<ProjectOverviewTable> {
  final horizontal = ScrollController();
  final _saving = <String>{};
  final _repository = ProjectOverviewRepository();

  Future<void> _setChecked(ErpData d, String stage, bool checked) async {
    final id = value(d, 'id');
    final key = '$id:$stage';
    if (_saving.contains(key)) return;
    setState(() => _saving.add(key));
    try {
      await _repository.setPaymentChecked(id, stage, checked);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('입금 확인 저장 실패. 다시 시도하세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving.remove(key));
    }
  }

  Widget _checkCell(ErpData d, String stage) {
    final checked = d['pay${stage}Checked'] == true;
    final raw = d['pay${stage}Sum'];
    final amount = raw is num ? raw : num.tryParse('${raw ?? ''}') ?? 0;
    final busy = _saving.contains('${value(d, 'id')}:$stage');
    return Container(
      width: 35, height: 38,
      decoration: BoxDecoration(
        color: checked ? const Color(0xFFEAF0EE) : Colors.white,
        border: const Border(right: BorderSide(color: Color(0xFFDDE5E3)), bottom: BorderSide(color: Color(0xFFDDE5E3))),
      ),
      child: Center(child: busy
        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
        : Checkbox(
            value: checked,
            activeColor: const Color(0xFF285B51),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            onChanged: amount > 0 || checked
              ? (v) { if (v != null) _setChecked(d, stage, v); }
              : null,
          )),
    );
  }
  @override
  void dispose() { horizontal.dispose(); super.dispose(); }
  static const basic = <(String,double)>[('계약번호',90),('지점',90),('유형',70),('계약일',100),('연락처',120),('고객명',90),('프로젝트 / 주소',260),('담당자',100),('평수',60),('시공 일정',190),('결제계획금액',135)];
  String value(ErpData d, String key) => (d[key] ?? '').toString();
  String date(ErpData d, String key) => value(d,key).split('T').first;
  String money(dynamic v) => v == null || v == '' ? '' : NumberFormat('#,##0.###').format(v is num ? v : num.tryParse(v.toString()) ?? 0);
  Widget cell(String text, double width, {bool header=false, bool amount=false, bool checked=false, double height=38}) => Container(
    width: width, height: height, alignment: amount ? Alignment.centerRight : Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(color: header ? const Color(0xFF285B51) : checked ? const Color(0xFFEAF0EE) : Colors.white,
      border: Border(right: BorderSide(color: header ? const Color(0xFF829994) : const Color(0xFFDDE5E3)), bottom: const BorderSide(color: Color(0xFFDDE5E3)))),
    child: Tooltip(message: text, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: header ? Colors.white : const Color(0xFF202826), fontWeight: header ? FontWeight.w600 : FontWeight.w400))));
  @override
  Widget build(BuildContext context) => Scrollbar(controller: horizontal, thumbVisibility: true, notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
    child: SingleChildScrollView(controller: horizontal, scrollDirection: Axis.horizontal, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (final c in basic) cell(c.$1,c.$2,header:true,height:64),
        for (final p in ProjectOverviewRepository.paymentLabels.values) Column(children: [
          cell(p,230,header:true,height:32),
          Row(children: [cell('금액',110,header:true,height:32),cell('날짜',85,header:true,height:32),cell('확인',35,header:true,height:32)]),
        ]),
        cell('확인금액 합계',135,header:true,height:64),cell('미확인금액',135,header:true,height:64),
      ]),
      for (final d in widget.rows) _row(d),
    ]))));
  void _edit(ErpData d, String field, String title, {bool memo=false, bool isDate=false}) {
    showProjectFieldEditor(context, title: title,
      initial: isDate ? date(d, field) : value(d, field), memo: memo, date: isDate,
      save: (v) => _repository.saveField(value(d, 'id'), field, v));
  }

  Widget _row(ErpData d) {
    num confirmed=0, pending=0;
    for (final p in ProjectOverviewRepository.paymentLabels.keys) {
      final v=d['pay${p}Sum']; final n=v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
      if(d['pay${p}Checked']==true) {confirmed+=n;} else {pending+=n;}
    }
    final values=[value(d,'contractNo'),value(d,'branch'),(d['spaceType']??d['type']??'').toString(),date(d,'contractDate'),value(d,'phone1'),value(d,'customerName'),[d['project']??d['projectName'],d['address2']].where((v)=>v!=null&&v.toString().isNotEmpty).join(' '),(d['siteMainName']??'').toString(),value(d,'area'),[date(d,'constructStart'),date(d,'constructEnd')].join(' ~ '),money(d['payTotalSum'])];
    return Row(children:[
      for(var i=0;i<basic.length;i++)
        if (i == 0 || i == 3 || i == 6)
          InkWell(onTap: () {
            if (i == 0) { _edit(d, 'contractNo', '계약번호 수정'); }
            else if (i == 3) { _edit(d, 'contractDate', '계약일 수정', isDate:true); }
            else { widget.onOpen(value(d,'id'),d); }
          }, child: cell(values[i],basic[i].$2))
        else cell(values[i],basic[i].$2,amount:i==basic.length-1),
      for(final p in ProjectOverviewRepository.paymentLabels.keys) ...[
        InkWell(onTap: () => _edit(d, 'pay${p}Memo', '${ProjectOverviewRepository.paymentLabels[p]} 메모', memo:true),
          child: cell('${money(d['pay${p}Sum'])}${value(d,'pay${p}Memo').isNotEmpty ? ' ▤' : ''}',110,amount:true,checked:d['pay${p}Checked']==true)),
        InkWell(onTap: () => _edit(d, 'pay${p}Date', '${ProjectOverviewRepository.paymentLabels[p]} 예정일', isDate:true),
          child: cell(date(d,'pay${p}Date'),85,checked:d['pay${p}Checked']==true)),
        _checkCell(d, p),
      ],
      cell(money(confirmed),135,amount:true),cell(money(pending),135,amount:true),
    ]);
  }
}
