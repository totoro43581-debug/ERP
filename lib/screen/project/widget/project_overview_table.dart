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
  String? _selectedId;

  ErpData? get _selectedRow {
    for (final row in widget.rows) {
      if (value(row, 'id') == _selectedId) return row;
    }
    return null;
  }

  void _select(ErpData d) => setState(() => _selectedId = value(d, 'id'));

  ErpData? get _memoRow => _selectedRow ?? (widget.rows.length == 1 ? widget.rows.first : null);

  String _projectLabel(ErpData d) => [
    value(d, 'contractNo'),
    value(d, 'project').isEmpty ? value(d, 'projectName') : value(d, 'project'),
    value(d, 'address2'),
    value(d, 'customerName'),
  ].where((v) => v.isNotEmpty).join(' · ');

  Future<void> _memo(String stage) async {
    var d = _memoRow;
    if (d == null) {
      if (widget.rows.isEmpty) return;
      final id = await showProjectMemoTarget(context,
        title: '${ProjectOverviewRepository.paymentLabels[stage]} 메모',
        projects: {for (final row in widget.rows) value(row, 'id'): _projectLabel(row)});
      if (!mounted || id == null) return;
      for (final row in widget.rows) {
        if (value(row, 'id') == id) { d = row; break; }
      }
    }
    if (d == null) return;
    _edit(d, 'pay${stage}Memo', '${_projectLabel(d)} · ${ProjectOverviewRepository.paymentLabels[stage]} 메모', memo:true);
  }

  void _remarks(ErpData d) {
    _select(d);
    showProjectFieldEditor(context, title: '${_projectLabel(d)} · 비고',
      initial: value(d, 'projectOverviewMemo'), memo: true,
      sourceMemos: {for (final p in ProjectOverviewRepository.paymentLabels.entries)
        p.value: value(d, 'pay${p.key}Memo')},
      save: (v) => _repository.saveField(value(d, 'id'), 'projectOverviewMemo', v));
  }

  String _remarksPreview(ErpData d) {
    final memo = value(d, 'projectOverviewMemo').trim();
    if (memo.isNotEmpty) return memo.replaceAll('\n', ' ');
    final count = ProjectOverviewRepository.paymentLabels.keys
        .where((p) => value(d, 'pay${p}Memo').trim().isNotEmpty).length;
    return count == 0 ? '메모 작성' : '차수별 메모 $count건';
  }

  void _amount(ErpData d, String stage) {
    _select(d);
    showProjectFieldEditor(context, title: '${ProjectOverviewRepository.paymentLabels[stage]} 합계금액 수정',
      initial: money(d['pay${stage}Sum']),
      save: (v) => _repository.savePaymentAmount(value(d, 'id'), stage, v, d));
  }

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
  Widget cell(String text, double width, {bool header=false, bool amount=false, bool checked=false, bool selected=false, double height=38}) => Container(
    width: width, height: height, alignment: amount ? Alignment.centerRight : Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(color: header ? const Color(0xFF285B51) : checked ? const Color(0xFFEAF0EE) : selected ? const Color(0xFFF0F5F3) : Colors.white,
      border: Border(right: BorderSide(color: header ? const Color(0xFF829994) : const Color(0xFFDDE5E3)), bottom: const BorderSide(color: Color(0xFFDDE5E3)))),
    child: Tooltip(message: text, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: header ? Colors.white : const Color(0xFF202826), fontWeight: header ? FontWeight.w600 : FontWeight.w400))));
  @override
  Widget build(BuildContext context) => Scrollbar(controller: horizontal, thumbVisibility: true, notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
    child: SingleChildScrollView(controller: horizontal, scrollDirection: Axis.horizontal, child: Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        for (final c in basic) cell(c.$1,c.$2,header:true,height:64),
        for (final p in ProjectOverviewRepository.paymentLabels.keys) Column(children: [
          InkWell(onTap: () => _memo(p), child: cell(
            '${ProjectOverviewRepository.paymentLabels[p]}${value(_memoRow ?? <String,dynamic>{}, 'pay${p}Memo').isNotEmpty ? ' ▤' : ''}',
            230,header:true,height:32)),
          Row(children: [cell('금액',110,header:true,height:32),cell('날짜',85,header:true,height:32),cell('확인',35,header:true,height:32)]),
        ]),
        cell('확인금액 합계',135,header:true,height:64),cell('미확인금액',135,header:true,height:64),cell('비고',240,header:true,height:64),
      ]),
      for (final d in widget.rows) _row(d),
    ]))));
  void _edit(ErpData d, String field, String title, {bool memo=false, bool isDate=false}) {
    _select(d);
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
    final selected = value(d, 'id') == _selectedId;
    return Row(children:[
      for(var i=0;i<basic.length;i++)
        if (i == 0 || i == 3 || i == 6)
          InkWell(onTap: () {
            if (i == 0) { _edit(d, 'contractNo', '계약번호 수정'); }
            else if (i == 3) { _edit(d, 'contractDate', '계약일 수정', isDate:true); }
            else { _select(d); widget.onOpen(value(d,'id'),d); }
          }, child: cell(values[i],basic[i].$2,selected:selected))
        else InkWell(onTap: () => _select(d), child: cell(values[i],basic[i].$2,amount:i==basic.length-1,selected:selected)),
      for(final p in ProjectOverviewRepository.paymentLabels.keys) ...[
        InkWell(onTap: () => _amount(d, p),
          child: cell(money(d['pay${p}Sum']),110,amount:true,checked:d['pay${p}Checked']==true,selected:selected)),
        InkWell(onTap: () => _edit(d, 'pay${p}Date', '${ProjectOverviewRepository.paymentLabels[p]} 예정일', isDate:true),
          child: cell(date(d,'pay${p}Date'),85,checked:d['pay${p}Checked']==true,selected:selected)),
        _checkCell(d, p),
      ],
      InkWell(onTap: () => _select(d), child: cell(money(confirmed),135,amount:true,selected:selected)),InkWell(onTap: () => _select(d), child: cell(money(pending),135,amount:true,selected:selected)),
      InkWell(onTap: () => _remarks(d), child: cell(_remarksPreview(d),240,selected:selected)),
    ]);
  }
}
