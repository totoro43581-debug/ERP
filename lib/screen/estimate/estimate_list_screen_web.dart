import 'package:hoho/widget/list/responsive_grid.dart';
import 'estimate_amount.dart';
import 'estimate_pdf_export.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/service/soft_delete_service.dart';

part 'widget/list/list_filters.dart';
part 'widget/list/estimate_table.dart';
part 'widget/list/date_button.dart';

class EstimateListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String estimateId)? onEditTap;
  final void Function(String estimateId, Map<String, dynamic> estimateData)? onContract;

  const EstimateListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onContract,
  });

  @override
  State<EstimateListScreenWeb> createState() => _EstimateListScreenWebState();
}

class _EstimateListScreenWebState extends State<EstimateListScreenWeb> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

  static const String kCollection = 'estimates';

  final Set<String> _selectedDocs = {};
  final Map<String, String> _selectedRevisions = {};

  String _groupKey(String id, Map<String, dynamic> data) {
    final reception = _s(data['receptionId']).trim();
    return reception.isEmpty ? 'estimate:$id' : 'reception:$reception';
  }

  int _revision(Map<String, dynamic> data) =>
      int.tryParse(_s(data['version'] ?? data['revision'])) ?? 1;
  late final _stream = ErpStore.instance.collection(kCollection).snapshots(includeMetadataChanges: true);

  late final _projectStream = ErpStore.instance.collection('receptions').snapshots(includeMetadataChanges: true);

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _datePresetIndex = 0;
  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();

  String _dateOnly(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toLocal().toIso8601String().split('T').first;
    }
    return _s(value).split('T').first;
  }

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      if (selected) {
        _selectedDocs.add(docId);
      } else {
        _selectedDocs.remove(docId);
      }
    });
  }

  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: kCollection, docId: docId);
    }
    if (!mounted) return;
    setState(() => _selectedDocs.clear());
  }

  Future<void> _openEstimatePreview(String id, Map<String, dynamic> rowData, {required bool customerMode}) async {
    await openEstimatePdfWindow(estimateId: id, customerMode: customerMode);
  }

  bool _notDeleted(Map<String, dynamic> data) =>
      (data['isDeleted'] == true) ? false : true;

  bool _matchQuery(Map<String, dynamic> data) {
    return WebListUtils.matchQuery(
      query: _query,
      candidates: <String>[
        _s(data['customerName']),
        _s(data['phone1'] ?? data['phone']),
        _s(data['address1']),
        _s(data['address2']),
        _s(data['address']),
        _s(data['projectName']),
        _s(data['managerName']),
        _s(data['estimateNo']),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      fitColumns: true,
      compactToolbar: true,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: true,
      onRegisterTap: () => widget.onRegisterTap?.call(),
      filters: _filters(),
      childTable: StreamBuilder<QuerySnapshot<ErpData>>(
        stream: _projectStream,
        builder: (context, snapshot) {
          final contracted = <String>{
            for (final doc in snapshot.data?.docs ?? <RecordSnapshot<ErpData>>[])
              if (doc.data()['isDeleted'] != true && ['contract', 'construct', 'done'].contains(doc.data()['status']))
                _s(doc.data()['contractEstimate']),
          };
          return _buildTable(contracted);
        },
      ),
    );
  }
}
