part of '../project_schedule_tab.dart';

extension _NoticeEditor on _ProjectScheduleTabContentState {
  Future<void> _openNoticeEditor() async {
    await showDialog<void>(context: context, builder: (_) => _ConstructionNotice(project: widget.projectData, schedule: _scheduleList));
  }
}

class _ConstructionNotice extends StatefulWidget {
  final Map<String,dynamic> project;
  final List<Map<String,dynamic>> schedule;
  const _ConstructionNotice({required this.project, required this.schedule});
  @override
  State<_ConstructionNotice> createState() => _ConstructionNoticeState();
}

class _ConstructionNoticeState extends State<_ConstructionNotice> {
  DateTimeRange? _range;
  final _unit = TextEditingController();
  final _period = TextEditingController();
  final _work = TextEditingController();
  final _phone = TextEditingController();
  final _rows = <List<TextEditingController>>[];
  final _levels = <String>[];
  @override
  void initState() {
    super.initState();
    final detail = widget.project['address2']?.toString().trim() ?? '';
    final dong = RegExp(r'([0-9A-Za-z]+)\s*동').firstMatch(detail);
    final ho = RegExp(r'([0-9A-Za-z]+)\s*호').firstMatch(detail);
    _unit.text = [
      if (dong != null) '${dong.group(1)}동',
      if (ho != null) '${ho.group(1)}호',
    ].join(' ');
    final dates = <String>[];
    final works = <String>{};
    for (final row in widget.schedule) {
      for (final key in ['startDate','endDate']) {
        final value = row[key]?.toString() ?? '';
        if (DateTime.tryParse(value) != null) dates.add(value);
      }
      final name = row['category']?.toString() ?? '';
      if (name.isNotEmpty) works.add(name);
    }
    dates.sort();
    if (dates.isNotEmpty) {
      _range = DateTimeRange(start: DateUtils.dateOnly(DateTime.parse(dates.first)), end: DateUtils.dateOnly(DateTime.parse(dates.last)));
      _period.text = _rangeLabel(_range!);
    }
    _work.text = works.join(', ');
    for (var i=0;i<3;i++) { _addRow(); }
  }
  String _shortDate(DateTime d) => '${d.month}/${d.day}';
  String _rangeLabel(DateTimeRange r) => '${r.start.year}. ${_shortDate(r.start)} ~ ${r.end.year}. ${_shortDate(r.end)}';
  Future<void> _pickPeriod() async {
    DateTime? start = _range?.start;
    DateTime? end = _range?.end;
    var selectingEnd = false;
    final result = await showDialog<DateTimeRange>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, refresh) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: const Text('공사기간 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          content: SizedBox(width: 320, child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(selectingEnd ? '종료일을 선택하세요' : '시작일을 선택하세요'),
              const SizedBox(height: 8),
              Text('${start == null ? "시작일" : _shortDate(start!)} ~ ${end == null ? "종료일" : _shortDate(end!)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
              CalendarDatePicker(
                initialDate: start ?? DateTime.now(),
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
                onDateChanged: (day) => refresh(() {
                  if (!selectingEnd || start == null) {
                    start = day;
                    end = null;
                    selectingEnd = true;
                  } else {
                    if (day.isBefore(start!)) {
                      end = start;
                      start = day;
                    } else {
                      end = day;
                    }
                    selectingEnd = false;
                  }
                }),
              ),
              if (selectingEnd)
                TextButton(onPressed: () => refresh(() {
                  end = start;
                  selectingEnd = false;
                }), child: const Text('하루만 선택')),
            ]),
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
            TextButton(
              onPressed: start == null || end == null ? null : () => Navigator.pop(ctx, DateTimeRange(start: start!, end: end!)),
              child: const Text('확인'),
            ),
          ],
        );
      }),
    );
    if (!mounted || result == null) return;
    setState(() { _range = result; _period.text = _rangeLabel(result); });
  }
  Future<void> _pickNoiseDate(TextEditingController c) async {
    var selected = _range?.start ?? DateUtils.dateOnly(DateTime.now());
    final result = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, refresh) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          title: const Text('소음공사 날짜 선택', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          content: SizedBox(width: 320, child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${selected.year}. ${_shortDate(selected)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
              CalendarDatePicker(
                initialDate: selected,
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
                onDateChanged: (day) => refresh(() => selected = day),
              ),
            ]),
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
            TextButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('확인')),
          ],
        );
      }),
    );
    if (!mounted || result == null || !_rows.any((r)=>r.contains(c))) return;
    final value = _shortDate(result);
    final dates = c.text.split(', ').where((s)=>s.isNotEmpty).toList();
    if (!dates.contains(value)) dates.add(value);
    setState(()=>c.text=dates.join(', '));
  }
  void _formatPhone(String value) {
    var d = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > 11) d = d.substring(0,11);
    final first = d.startsWith('02') ? 2 : 3;
    final middle = d.length == 10 && first == 3 ? 3 : 4;
    final text = d.length <= first ? d : d.length <= first+middle ? '${d.substring(0,first)}-${d.substring(first)}' : '${d.substring(0,first)}-${d.substring(first,first+middle)}-${d.substring(first+middle)}';
    if (text != value) _phone.value = TextEditingValue(text:text,selection:TextSelection.collapsed(offset:text.length));
  }
  void _addRow() {
    _rows.add([TextEditingController(),TextEditingController()]);
    _levels.add('중');
  }
  @override
  void dispose() {
    for (final c in [_unit,_period,_work,_phone,..._rows.expand((r)=>r)]) { c.dispose(); }
    super.dispose();
  }
  String _escape(String s) => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
  void _print() {
    if ([_unit,_period,_work,_phone].any((c)=>c.text.trim().isEmpty) || _rows.any((r)=>r.any((c)=>c.text.trim().isNotEmpty)&&r.any((c)=>c.text.trim().isEmpty))) {
      showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('안내문 입력 확인'),content:const Text('공사세대, 공사일정, 공사내용, 연락처 및 작성한 소음공사 행의 날짜와 내용을 확인하세요.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
      return;
    }
    final filledCount = _rows.where((r)=>r[0].text.trim().isNotEmpty).length;
    final rows = [for(var i=0;i<_rows.length;i++) if(_rows[i][0].text.trim().isNotEmpty) '<tr><td>${_escape(_rows[i][0].text)}</td><td class="noise">${_escape(_levels[i])}</td><td>${_escape(_rows[i][1].text)}</td></tr>', for(var i=filledCount;i<3;i++) '<tr><td>&nbsp;</td><td>&nbsp;</td><td>&nbsp;</td></tr>'].join();
    final source = '''<!doctype html><html lang="ko"><meta charset="utf-8"><title>공사 안내문</title><style>
@page{size:A4;margin:8mm}*{box-sizing:border-box}body{margin:0;color:#171717;font-family:Arial,"Malgun Gothic",sans-serif;font-size:17px}main{width:100%;max-width:194mm;min-height:279mm;margin:auto;padding:5mm 5mm 5mm;position:relative;display:flex;flex-direction:column}h1{font-size:62px;line-height:1.12;margin:17mm 0 9mm;letter-spacing:-2px}p{font-size:18px;line-height:1.6;margin:0 0 8mm;padding-right:9mm}.rule{height:6px;background:#171717;width:80%;flex-shrink:0}.tag{position:absolute;right:3mm;top:5mm;writing-mode:vertical-rl;font-size:19px}table{border-collapse:collapse;width:100%;table-layout:fixed;margin:0}td,th{padding:10px 6px;background:#ededed;border:2px solid white;overflow-wrap:anywhere;text-align:center;height:11mm}th{background:#ddd}.noise{background:#555;color:white}.line{display:grid;grid-template-columns:25mm minmax(0,1fr);align-items:center;margin:2mm 0;gap:2mm}.value{background:#eee;padding:10px;text-align:center;white-space:pre-wrap;overflow-wrap:anywhere;min-height:11mm}footer{margin-top:auto;padding-top:12mm;break-inside:avoid}footer strong{font-size:36px}button{margin:10px}@media print{button{display:none}tr{break-inside:avoid}body{-webkit-print-color-adjust:exact;print-color-adjust:exact}main{max-width:none}}
 
main{width:194mm;max-width:194mm;min-height:0;height:279mm;flex-shrink:0}
main>*{flex-shrink:0}
main.compact h1{font-size:54px;margin:12mm 0 6mm}
main.compact p{font-size:16px;margin-bottom:5mm}
main.compact .line{margin:1.2mm 0}
main.compact td,main.compact th,main.compact .value{padding:6px;min-height:0;height:auto;font-size:15px}
main.compact footer{padding-top:7mm}
main.dense h1{font-size:46px;margin:8mm 0 4mm}
main.dense p{font-size:14px;line-height:1.4;margin-bottom:3mm}
main.dense .line{margin:1mm 0;font-size:14px}
main.dense td,main.dense th,main.dense .value{padding:4px;font-size:13px}
main.dense footer{padding-top:4mm}
main.dense footer strong{font-size:28px}
@media print{main{width:194mm;max-width:194mm}main.overflow{height:auto;min-height:279mm}#fitWarning{display:none}}

</style><body><button onclick="fitNotice();window.print()">인쇄 / PDF 저장</button><span id="fitWarning" hidden>내용이 많아 가독성을 위해 여러 장으로 출력됩니다.</span><main><div class="rule"></div><div class="tag">인테리어의 스탠다드를 제시합니다</div><h1>불편을 드려<br>죄송합니다</h1><p><b>투명견적×시공품질의 동그라미하우스입니다.</b><br>아래 기간 동안 인테리어 공사가 진행될 예정입니다.<br>소음 및 진동이 발생할 수 있으니 양해를 부탁드립니다.<br>신속하고 안전한 시공으로 불편을 최소화하겠습니다.</p><div class="line"><b>공사세대</b><div class="value">${_escape(_unit.text)}</div></div><div class="line"><b>공사일정</b><div class="value">${_escape(_period.text)}</div></div><div class="line"><b>소음공사</b><table><thead><tr><th>날짜</th><th>소음정도</th><th>공사내용</th></tr></thead><tbody>$rows</tbody></table></div><div class="line"><b>공사내용</b><div class="value">${_escape(_work.text)}</div></div><div class="line"><b>공사업체</b><div>동그라미하우스 <b>1670-2267</b></div></div><div class="line"><b>연락처</b><div class="value">${_escape(_phone.text)}</div></div><footer><div class="rule"></div><br><strong>동그라미하우스</strong><br>W W W . O H O U S E . K R</footer></main><script>
function fitNotice(){
 const m=document.querySelector('main');
 m.classList.remove('compact','dense','overflow');
 const fits=()=>m.scrollHeight<=m.clientHeight+1;
 if(!fits())m.classList.add('compact');
 if(!fits())m.classList.add('dense');
 const overflow=!fits();
 m.classList.toggle('overflow',overflow);
 document.getElementById('fitWarning').hidden=!overflow;
}
window.addEventListener('load',fitNotice);
window.addEventListener('beforeprint',fitNotice);
if(document.fonts)document.fonts.ready.then(fitNotice);
</script></body></html>''';
    final url = html.Url.createObjectUrlFromBlob(html.Blob([source],'text/html;charset=utf-8'));
    html.window.open(url,'_blank');
    Future<void>.delayed(const Duration(minutes:1),()=>html.Url.revokeObjectUrl(url));
  }
  Widget _field(String label,TextEditingController c) => Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[SizedBox(width:82,child:Text(label,style:const TextStyle(fontWeight:FontWeight.bold))),Expanded(child:TextField(controller:c,readOnly:label=='공사일정',onTap:label=='공사일정'?_pickPeriod:null,onChanged:label=='연락처'?_formatPhone:null,keyboardType:label=='연락처'?TextInputType.phone:null,decoration:InputDecoration(isDense:true,border:const OutlineInputBorder(),suffixIcon:label=='공사일정'?const Icon(Icons.calendar_today,size:18):null),maxLines:label=='공사내용'?3:1))]));
  @override
  Widget build(BuildContext context) => AlertDialog(
    shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
    title:const Text('공사 안내문 작성'),
    content:SizedBox(width:620,child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      const Divider(color:Colors.black,thickness:4),
      const Text('불편을 드려\n죄송합니다',style:TextStyle(fontSize:34,fontWeight:FontWeight.w900,height:1.15)),
      const SizedBox(height:16),
      const Text('투명견적×시공품질의 동그라미하우스입니다.\n아래 기간 동안 인테리어 공사가 진행될 예정입니다.\n소음 및 진동이 발생할 수 있으니 양해를 부탁드립니다.\n신속하고 안전한 시공으로 불편을 최소화하겠습니다.'),
      const SizedBox(height:16),
      _field('공사세대',_unit),_field('공사일정',_period),
      const Text('소음공사',style:TextStyle(fontWeight:FontWeight.bold)),
      for(var i=0;i<_rows.length;i++) Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
        Expanded(child:TextField(controller:_rows[i][0],readOnly:true,onTap:()=>_pickNoiseDate(_rows[i][0]),decoration:InputDecoration(hintText:'날짜 선택',isDense:true,border:const OutlineInputBorder(),suffixIcon:IconButton(tooltip:'날짜 초기화',onPressed:()=>setState(()=>_rows[i][0].clear()),icon:const Icon(Icons.clear,size:16))))),
        const SizedBox(width:6),
        DropdownButton<String>(value:_levels[i],items:['매우강','강','중','약'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>_levels[i]=v!)),
        const SizedBox(width:6),
        Expanded(child:TextField(controller:_rows[i][1],decoration:const InputDecoration(hintText:'공사내용',isDense:true,border:OutlineInputBorder()))),
        IconButton(onPressed:()=>setState((){final removed=_rows.removeAt(i);_levels.removeAt(i);WidgetsBinding.instance.addPostFrameCallback((_){for(final c in removed){c.dispose();}});}),icon:const Icon(Icons.remove_circle_outline)),
      ])),
      Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>setState(_addRow),icon:const Icon(Icons.add),label:const Text('행 추가'))),
      _field('공사내용',_work),
      const Text('공사업체     동그라미하우스 1670-2267'),
      _field('연락처',_phone),
      const Divider(color:Colors.black,thickness:4),
      const Text('동그라미하우스',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold)),
    ]))),
    actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('닫기')),ElevatedButton(onPressed:_print,child:const Text('인쇄 미리보기'))],
  );
}
