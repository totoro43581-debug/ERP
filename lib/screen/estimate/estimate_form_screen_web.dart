import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_content.dart';
import 'estimate_summary.dart';
import 'estimate_database.dart';
import 'estimate_header.dart';
import 'estimate_pdf_export.dart';
import 'package:hoho/service/erp_store.dart';

class EstimateFormScreenWeb extends StatefulWidget {
  final String estimateId;
  final VoidCallback onBack;
  final ValueChanged<String>? onRevisionCreated;
  const EstimateFormScreenWeb({super.key, required this.estimateId, required this.onBack, this.onRevisionCreated});
  @override
  State<EstimateFormScreenWeb> createState() => EstimateFormState();
}

class EstimateFormState extends State<EstimateFormScreenWeb> {
  late Future<Map<String, dynamic>> loading = _loadEstimate();
  EstimateDraft? draft;
  EstimateManager? manager;
  Map<String, dynamic>? snapData;
  bool dirty = false, saving = false;
  Set<String> previousNames = {};
  List? _baselineLines;

  void changed() {
    setState(() => dirty = true);
  }

  @override
  void didUpdateWidget(covariant EstimateFormScreenWeb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.estimateId != widget.estimateId) {
      draft = null;
      snapData = null;
      manager = null;
      _baselineLines = null;
      dirty = false;
      loading = _loadEstimate();
    }
  }

  Future<Map<String, dynamic>> _loadEstimate() async {
    final data = await EstimateDatabase.read(widget.estimateId);
    final current = EstimateDraft(data['estimateLines'] ?? const []);
    _baselineLines = data['revisionBaselineLines'] is List ? data['revisionBaselineLines'] as List : null;
    final version = int.tryParse('${data['version'] ?? data['revision'] ?? 1}') ?? 1;
    if (version > 1 && data['revisionBaselineLines'] is! List) {
      final receptionId = data['receptionId']?.toString();
      if (receptionId == null || receptionId.isEmpty) throw StateError('이전 견적의 현장 식별값이 없습니다.');
      final qs = await ErpStore.instance.collection('estimates').get();
      final matches = qs.docs.where((doc) {
        final d = doc.data();
        return d['isDeleted'] != true && d['receptionId']?.toString() == receptionId &&
          int.tryParse('${d['version'] ?? d['revision'] ?? 1}') == version - 1;
      }).toList();
      if (matches.length != 1) throw StateError('이전 견적 차수를 확인할 수 없습니다.');
      _baselineLines = matches.single.data()['estimateLines'] as List? ?? const [];
    }
    if (_baselineLines != null) {
      current.compareWith(EstimateDraft(_baselineLines!));
    }
    snapData = data;
    dirty = false;
    draft = current;
    return data;
  }

  Future<void> requestLeave(VoidCallback leavePage) async {
    if (saving) return;
    if (!dirty) {
      leavePage();
      return;
    }
    final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(title: const Text('저장하지 않은 변경사항을 버릴까요?'), actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('계속 작성')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('나가기'))
            ]));
    if (mounted && leave == true) leavePage();
  }

  void notify(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 74),
        content: Text(msg)));

  Future<void> save({bool isCustomer = false}) async {
    if (saving) return;
    final doc = draft!;
    if (doc.error != null) {
      notify(doc.error!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await EstimateDatabase.save(widget.estimateId, doc, manager: manager, expected: snapData, baselineLines: _baselineLines);
      snapData = await EstimateDatabase.read(widget.estimateId);
      if (mounted) {
        dirty = false;
        notify(isCustomer ? '고객용 견적을 저장하고 새 창으로 PDF 인쇄창을 엽니다.' : '견적을 저장하고 새 창으로 PDF 인쇄창을 엽니다.');
        await openEstimatePdfWindow(
          estimateId: widget.estimateId,
          customerMode: isCustomer,
          draftOverride: doc,
        );
      }
    } catch (_) {
      if (mounted) notify('저장에 실패했습니다. 연결을 확인한 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> saveAsNewRevision() async {
    if (saving) return;
    final doc = draft!;
    if (doc.error != null) {
      notify(doc.error!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      final currentData = snapData ?? {};
      final receptionId = currentData['receptionId']?.toString();

      if (receptionId == null || receptionId.isEmpty) throw StateError('현장 식별값이 없습니다.');
      final qs = await ErpStore.instance.collection('estimates').get();
      final allEstimates = qs.docs.map((d) => d.data()).toList();

      final existingVersions = allEstimates
          .where((e) => e['receptionId']?.toString() == receptionId)
          .map((e) => int.tryParse((e['version'] ?? e['revision'] ?? 1).toString()) ?? 1)
          .toList();
      final maxVersion = existingVersions.isNotEmpty ? existingVersions.reduce((a, b) => a > b ? a : b) : 1;
      final currentVersion = int.tryParse('${currentData['version'] ?? currentData['revision'] ?? 1}') ?? 1;
      if (currentVersion != maxVersion) throw StateError('최신 차수에서 새 차수를 생성해 주세요.');
      final newVersion = maxVersion + 1;
      final persisted = await EstimateDatabase.read(widget.estimateId);
      EstimateDatabase.checkExpected(currentData, persisted);
      final baseline = persisted['estimateLines'] ?? const [];
      final copy = EstimateDraft(doc.toMap()['estimateLines'] as List);
      copy.compareWith(EstimateDraft(baseline));

      final newData = {
        ...Map<String, dynamic>.from(currentData),
        ...copy.toMap(),
        if (manager != null) 'managerUid': manager!.id,
        if (manager != null) 'managerName': manager!.name,
        'revisionBaselineLines': baseline,
        'previousEstimateId': widget.estimateId,
        'version': newVersion,
        'revision': newVersion,
        'title': '$newVersion차 견적서',
        'createdAt': ErpStore.serverTime,
        'updatedAt': ErpStore.serverTime,
      };
      newData.remove('id');
      newData.remove('contractEstimate');
      newData.remove('contractId');

      final docRef = await ErpStore.instance.collection('estimates').add(newData);
      await docRef.update({'id': docRef.id});

      if (mounted) {
        dirty = false;
        notify('$newVersion차 견적서로 새로운 차수가 생성 및 저장되었습니다.');
        await openEstimatePdfWindow(estimateId: docRef.id, customerMode: false, draftOverride: copy);
        if (mounted) widget.onRevisionCreated?.call(docRef.id);
      }
    } catch (e) {
      if (mounted) notify('새 차수 저장 실패: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
      future: loading,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Wrap(children: [
            TextButton(onPressed: widget.onBack, child: const Text('목록')),
            TextButton(
                onPressed: () => setState(() => loading = _loadEstimate()),
                child: const Text('견적 다시 불러오기'))
          ]));
        }
        if (snap.connectionState != ConnectionState.done || !snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        snapData ??= snap.data!;
        final doc = draft ??= EstimateDraft(snapData!['estimateLines'] ?? const []);
        return AbsorbPointer(
            absorbing: saving,
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 1020 && box.maxHeight >= 420;
              return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                    child: Column(children: [
                  ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: box.maxHeight * .47),
                      child: SingleChildScrollView(
                          primary: false,
                          child: EstimateHeader(
                              data: snapData!,
                              manager: manager,
                              onManager: (v) => setState(() {
                                    manager = v;
                                    dirty = true;
                                  })))),
                  Expanded(
                      child: EstimateContent(
                          draft: doc, customerMode: false, changed: changed, previousNames: previousNames)),
                  const Divider(height: 1),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Row(children: [
                        TextButton(onPressed: () => requestLeave(widget.onBack), child: const Text('목록')),
                        if (!wide)
                          Expanded(
                              child: TextButton(
                                  onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (_) => FractionallySizedBox(
                                          heightFactor: .84, child: EstimateSummary(doc))),
                                  child: FittedBox(child: Text(won(doc.total)))))
                        else
                          const Spacer(),
                        if (dirty && box.maxWidth > 760) const Text('미저장   '),
                        if (box.maxWidth < 720)
                          PopupMenuButton<int>(
                              tooltip: '저장 옵션',
                              enabled: !saving,
                              icon: const Icon(Icons.more_vert),
                              onSelected: (choice) {
                                if (choice == 0) {
                                  saveAsNewRevision();
                                } else {
                                  save(isCustomer: true);
                                }
                              },
                              itemBuilder: (_) => const [
                                    PopupMenuItem(value: 0, child: Text('새 차수(복사)로 저장')),
                                    PopupMenuItem(value: 1, child: Text('고객용 견적저장')),
                                  ])
                        else ...[
                          OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xff285b51),
                                  side: const BorderSide(color: Color(0xff829994)),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                              onPressed: saving ? null : saveAsNewRevision,
                              child: Text(saving ? '처리중' : '새 차수(복사)로 저장')),
                          const SizedBox(width: 8),
                          OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xff285b51), backgroundColor: const Color(0xffeaf0ee), side: const BorderSide(color: Color(0xffdde5e3)),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                              onPressed: saving ? null : () => save(isCustomer: true),
                              child: Text(saving ? '처리중' : '고객용 견적저장')),
                        ],
                        const SizedBox(width: 8),
                        FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xff285b51), foregroundColor: Colors.white,
                                minimumSize: const Size(0, 32),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                            onPressed: saving ? null : () => save(isCustomer: false),
                            child: Text(saving ? '처리중' : '견적 저장'))
                      ]))
                ])),
                if (wide)
                  SizedBox(width: (box.maxWidth * .25).clamp(290.0, 390.0), child: EstimateSummary(doc))
              ]);
            }));
      });
}
