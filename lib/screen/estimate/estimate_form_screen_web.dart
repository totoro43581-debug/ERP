import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_content.dart';
import 'estimate_summary.dart';
import 'estimate_database.dart';
import 'package:hoho/service/erp_store.dart';

class EstimateFormScreenWeb extends StatefulWidget {
  final String estimateId;
  final VoidCallback onBack;
  const EstimateFormScreenWeb(
      {super.key, required this.estimateId, required this.onBack});
  @override
  State<EstimateFormScreenWeb> createState() => EstimateFormState();
}

class EstimateFormState extends State<EstimateFormScreenWeb> {
  late Future<Map<String, dynamic>> loading =
      EstimateDatabase.read(widget.estimateId);
  EstimateDraft? draft;
  bool dirty = false, saving = false;
  Future<void> requestLeave(VoidCallback leavePage) async {
    if (saving) return;
    if (!dirty) {
      leavePage();
      return;
    }
    final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) =>
            AlertDialog(title: const Text('저장하지 않은 변경사항을 버릴까요?'), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('계속 작성')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('나가기'))
            ]));
    if (mounted && leave == true) leavePage();
  }

  void notify(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
  Future<void> save() async {
    final doc = draft!;
    if (doc.error != null) {
      notify(doc.error!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await EstimateDatabase.save(widget.estimateId, doc);
      if (mounted) {
        dirty = false;
        notify('견적을 저장했습니다.');
      }
    } catch (_) {
      if (mounted) notify('저장에 실패했습니다. 연결을 확인한 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
      future: loading,
      builder: (context, snap) {
        if (snap.hasError)
          return Center(
              child: Wrap(children: [
            TextButton(onPressed: widget.onBack, child: const Text('목록')),
            TextButton(
                onPressed: () => setState(
                    () => loading = EstimateDatabase.read(widget.estimateId)),
                child: const Text('견적 다시 불러오기'))
          ]));
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final doc =
            draft ??= EstimateDraft(snap.data!['estimateLines'] ?? const []);
        return AbsorbPointer(
            absorbing: saving,
            child: Column(children: [
              Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(children: [
                    TextButton.icon(
                        onPressed: () => requestLeave(widget.onBack),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('목록')),
                    Expanded(
                        child: Text(
                            '${snap.data!['customerName'] ?? ''} · 인테리어 견적서',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 17))),
                    FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white),
                        onPressed: save,
                        child: Text(saving ? '저장 중' : '견적 저장'))
                  ])),
              _CustomerInfo(snap.data!),
              Expanded(
                  child: LayoutBuilder(
                      builder: (_, box) => Row(children: [
                            Expanded(
                                child: EstimateContent(
                                    draft: doc,
                                    changed: () =>
                                        setState(() => dirty = true))),
                            if (box.maxWidth >= 1020)
                              SizedBox(width: 310, child: EstimateSummary(doc))
                          ]))),
              Container(
                  width: double.infinity,
                  color: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(dirty ? '총 견적금액 · 미저장' : '총 견적금액',
                            style: const TextStyle(color: Colors.white)),
                        Text(won(doc.total),
                            style: const TextStyle(
                                fontSize: 21,
                                color: Colors.white,
                                fontWeight: FontWeight.bold))
                      ]))
            ]));
      });
}

class _CustomerInfo extends StatelessWidget {
  final Map<String, dynamic> data;
  const _CustomerInfo(this.data);
  String date(dynamic v) => v is Timestamp
      ? v.toDate().toLocal().toIso8601String().split('T').first
      : (v ?? '미정').toString();
  @override
  Widget build(BuildContext context) => ExpansionTile(
          collapsedBackgroundColor: const Color(0xffdceeff),
          backgroundColor: const Color(0xffdceeff),
          dense: true,
          title: Text(
              '${data['spaceType'] ?? ''}  ${data['address'] ?? data['address1'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          children: [
            Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(spacing: 20, runSpacing: 6, children: [
                  Text('담당  ${data['managerName'] ?? ''}'),
                  Text('연락처  ${data['phoneFormatted'] ?? data['phone'] ?? ''}'),
                  Text(
                      '면적  ${data['area1'] ?? data['area'] ?? ''} ${data['area2'] ?? ''}'),
                  Text('준공  ${data['year'] ?? ''}'),
                  Text('${data['email'] ?? ''}'),
                  Text(
                      '공사  ${date(data['startDate'])} ~ ${date(data['endDate'])}')
                ]))
          ]);
}
