import 'package:hoho/widget/list/responsive_grid.dart';
import 'estimate_amount.dart';
import 'estimate_pdf_export.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/service/soft_delete_service.dart';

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
  static const String kCollection = 'estimates';

  final Set<String> _selectedDocs = {};

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0; // 전체/주거/상업 (UI만)
  int _datePresetIndex = 0; // 전체/오늘/7일/30일/이번달/직접입력 (UI만)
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
        _s(data['email']),
      ],
    );
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    final init = initial ?? DateTime(now.year, now.month, now.day);
    return showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    final yy = (d.year % 100).toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$yy-$mm-$dd';
  }

  Widget _filters() {
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ListFilterGroup(
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => setState(() => _spaceGroupIndex = i),
        ),
        ListFilterGroup(
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            setState(() {
              _datePresetIndex = i;
              if (_datePresetIndex != 5) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_datePresetIndex == 5) ...[
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (d != null) setState(() => _fromDate = d);
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (d != null) setState(() => _toDate = d);
            },
          ),
          WebCommonButton.pill(
            text: '조회',
            onPressed: () {},
            type: WebButtonType.neutral,
            minWidth: 56,
            height: 28,
          ),
        ],
      ],
    );
  }

  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance
          .collection(kCollection)
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('오류 발생: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final raw = snapshot.data!.docs.toList();
        final visible = raw
            .where((d) => _notDeleted(d.data() as Map<String, dynamic>))
            .toList();

        // createdAt desc
        visible.sort((a, b) {
          final A =
              WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B =
              WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final filteredAll = visible
            .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
            .toList();
        final filtered = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (filtered.isEmpty) {
          return const Center(child: Text('표시할 견적 데이터가 없습니다.'));
        }

        return ResponsiveGrid(
            onDetail: (row) => widget.onEditTap?.call(row['id'] as String),
            selected: _selectedDocs,
            onSelect: _toggleSelection,
            customCell: (key, entry) {
              if (key == '견적서') {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _openEstimatePreview(entry.id, entry.data, customerMode: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xff22c55e),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('고객용', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _openEstimatePreview(entry.id, entry.data, customerMode: false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xff0e7490),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('매니저용', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(entry.values[key] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
              );
            },
            columnWidths: const {
              '번호': 52,
              '고객명': 84,
              '연락처': 132,
              '견적서': 148,
              '견적금액': 144,
              '이메일': 172,
              '주소': 192,
              '면적': 80,
              '매니저': 94,
              '공사시작일': 112,
              '공사마감일': 112,
              '등록일': 138
            },
            priority: const [
              '고객명',
              '견적금액',
              '견적서',
              '연락처',
              '등록일',
              '매니저',
              '번호',
              '면적',
              '주소',
              '공사시작일',
              '공사마감일',
              '이메일'
            ],
            actionWidth: 144,
            actions: (id) {
              final doc = filtered.where((d) => d.id == id).isNotEmpty
                  ? filtered.firstWhere((d) => d.id == id)
                  : (filtered.isNotEmpty ? filtered.first : null);
              final data = doc != null ? (doc.data() as Map<String, dynamic>) : <String, dynamic>{};
              return Row(mainAxisSize: MainAxisSize.min, children: [
                WebCommonButton.pill(
                    text: '계약',
                    onPressed: () => widget.onContract?.call(id, data),
                    type: WebButtonType.neutral,
                    minWidth: 52,
                    height: 28),
                const SizedBox(width: 6),
                WebCommonButton.pill(
                    text: '수정',
                    onPressed: () => widget.onEditTap?.call(id),
                    type: WebButtonType.edit,
                    minWidth: 52,
                    height: 28)
              ]);
            },
            entries: List.generate(filtered.length, (i) {
              final doc = filtered[i];
              final data = doc.data() as Map<String, dynamic>;

              final customerName = _s(data['customerName']);
              final phone =
                  _s(data['phone1'] ?? data['phoneFormatted'] ?? data['phone']);
              final estimateTitle = _s(data['estimateTitle'] ??
                  data['estimateNo'] ??
                  data['estimateName']);
              final email = _s(data['email']);

              final address = _s(data['address1']).isNotEmpty
                  ? '${_s(data['address1'])} ${_s(data['address2'])}'.trim()
                  : _s(data['address']);

              // 면적: area(기존) or areaSupply/areaExclusive
              final area = _s(data['area']).isNotEmpty
                  ? _s(data['area'])
                  : (() {
                      final s = _s(data['areaSupply'] ?? data['area1']);
                      final e = _s(data['areaExclusive'] ?? data['area2']);
                      if (s.isEmpty && e.isEmpty) return '';
                      if (s.isNotEmpty && e.isNotEmpty) return '$s/$e';
                      return s.isNotEmpty ? s : e;
                    })();

              final managerName = _s(data['managerName'] ?? data['manager']);
              final startDate =
                  _dateOnly(data['constructionStart'] ?? data['startDate']);
              final endDate =
                  _dateOnly(data['constructionEnd'] ?? data['endDate']);
              final createdAtText = WebListUtils.formatCreatedAt(data);

              return (
                id: doc.id,
                data: {...data, 'id': doc.id},
                values: <String, String>{
                  '번호': (total - i).toString(),
                  '고객명': customerName,
                  '연락처': phone,
                  '견적서': estimateTitle.isEmpty ? '인테리어 견적서' : estimateTitle,
                  '견적금액': won((data['estimateTotal'] as num?)?.toInt() ?? 0),
                  '이메일': email,
                  '주소': address,
                  '면적': area,
                  '매니저': managerName,
                  '공사시작일': startDate,
                  '공사마감일': endDate,
                  '등록일': createdAtText
                }
              );
            }));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      fitColumns: true,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
      showRegisterButton: true,
      onRegisterTap: () => widget.onRegisterTap?.call(),
      filters: _filters(),
      childTable: _buildTable(),
    );
  }
}

// ===================================================================
// UI 컴포넌트
// ===================================================================

class _MiniBoxButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final VoidCallback onTap;

  const _MiniBoxButton({
    required this.text,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFDCEEFF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFDCEEFF), width: 1),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: enabled ? Colors.black87 : const Color(0xFF000000),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.calendar_today,
              size: 16,
              color: enabled ? Colors.black54 : const Color(0xFF000000),
            ),
          ],
        ),
      ),
    );
  }
}
