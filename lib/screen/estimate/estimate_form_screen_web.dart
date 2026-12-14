import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_content.dart';
import 'estimate_summary.dart';
import 'estimate_database.dart';
import 'estimate_header.dart';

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
  EstimateManager? manager;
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
    ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 74),
        content: Text(msg)));
  Future<void> save() async {
    final doc = draft!;
    if (doc.error != null) {
      notify(doc.error!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await EstimateDatabase.save(widget.estimateId, doc, manager: manager);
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
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 1020 && box.maxHeight >= 420;
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child: Column(children: [
                      ConstrainedBox(
                          constraints:
                              BoxConstraints(maxHeight: box.maxHeight * .47),
                          child: SingleChildScrollView(
                              primary: false,
                              child: EstimateHeader(
                                  data: snap.data!,
                                  manager: manager,
                                  onManager: (v) => setState(() {
                                        manager = v;
                                        dirty = true;
                                      })))),
                      Expanded(
                          child: EstimateContent(
                              draft: doc,
                              changed: () => setState(() => dirty = true))),
                      const Divider(height: 1),
                      Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          child: Row(children: [
                            TextButton(
                                onPressed: () => requestLeave(widget.onBack),
                                child: const Text('목록')),
                            if (!wide)
                              Expanded(
                                  child: TextButton(
                                      onPressed: () => showModalBottomSheet<
                                              void>(
                                          context: context,
                                          isScrollControlled: true,
                                          builder: (_) => FractionallySizedBox(
                                              heightFactor: .84,
                                              child: EstimateSummary(doc))),
                                      child: FittedBox(
                                          child: Text(won(doc.total)))))
                            else
                              const Spacer(),
                            if (dirty && box.maxWidth > 500)
                              const Text('미저장   '),
                            FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: Colors.black,
                                    foregroundColor: Colors.white),
                                onPressed: save,
                                child: Text(saving ? '저장 중' : '견적 저장'))
                          ]))
                    ])),
                    if (wide)
                      SizedBox(
                          width: (box.maxWidth * .25).clamp(290.0, 390.0),
                          child: EstimateSummary(doc))
                  ]);
            }));
      });
}
