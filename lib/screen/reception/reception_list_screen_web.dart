import 'dart:async';
import 'package:hoho/widget/calendar/calendar_datetime_picker.dart';
import 'package:hoho/widget/overlay/overlay_registry.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:hoho/service/reception_queries.dart';
// lib/screen/reception/reception_list_screen_web.dart
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

import 'reception_grid.dart';
part 'widget/reception_paging.dart';

class ReceptionListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String receptionId)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ReceptionListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ReceptionListScreenWeb> createState() => _ReceptionListScreenWebState();
}

class _ReceptionListScreenWebState extends State<ReceptionListScreenWeb> {
  Set<String> get _selectedDocs => __selectedDocs ??= {};
  Set<String>? __selectedDocs;

  int _limit = 25;
  String _query = '';

  int _spaceGroupIndex = 0;
  int _areaGroupIndex = 0;
  int _datePresetIndex = 0;

  DateTime? _fromDate;
  DateTime? _toDate;

  final _db = ReceptionQueries();
  int _page = 0, _queue = 0;
  String _sort = '접수일자';
  bool _ascending = false;
  Timer? _timer, _search;
  StreamSubscription<String>? _events;
  late Future<ErpData> _result;
  @override
  void initState() {
    super.initState();
    _result = _db.page(_options());
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
    _events = ErpStore.instance.changes.stream
        .where((k) => k == 'receptions' || k == '*')
        .listen((_) => _refresh());
  }

  @override
  void dispose() {
    _callbackPicker.close();
    _timer?.cancel();
    _search?.cancel();
    _events?.cancel();
    super.dispose();
  }

  void _refresh() {
    _db.clear();
    _change(() {}, reset: false);
  }

  void _change(VoidCallback change, {bool reset = true}) {
    if (!mounted) return;
    setState(() {
      change();
      if (reset) {
        _page = 0;
        _selectedDocs.clear();
      }
      _result = _db.page(_options());
    });
  }

  bool get _isDirectInput => _datePresetIndex == 5;

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      selected ? _selectedDocs.add(docId) : _selectedDocs.remove(docId);
    });
  }

  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: 'receptions', docId: docId);
    }
    if (!mounted) return;
    setState(() => _selectedDocs.clear());
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return '날짜선택';
    return '${d.year % 100}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  bool _contactBusy = false;

  final _callbackPicker = CalendarDateTimePickerPopover();
  final _contactAnchors = <String, GlobalKey>{};

  Widget _contactCell(ErpData row) {
    final id = row['id'].toString();
    final before = contactOf(row);
    final callback = DateTime.tryParse('${row['callbackAt'] ?? ''}')?.toLocal();
    final pending = before == '재연락예정' && callback != null;
    final minutes = callback?.difference(DateTime.now()).inMinutes ?? 0;
    final color = pending && minutes <= 0 ? const Color(0xffC24141)
        : pending && minutes <= 30 ? const Color(0xffB7791F) : const Color(0xff35685F);
    return PopupMenuButton<String>(
      key: _contactAnchors.putIfAbsent(id, () => GlobalKey()),
      enabled: !_contactBusy,
      tooltip: pending ? '재연락 ${callback!.toString().substring(0,16)}' : '연락 상태 변경',
      onSelected: (selected) => _changeContact(row, selected),
      itemBuilder: (_) => [
        for (final state in ['신규접수', '부재중', '재연락예정', '상담예약', '보류', '취소'])
          PopupMenuItem(value: state, child: Text(state)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(before, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
              if (pending) Text('${callback!.month}/${callback.day} ${callback.hour.toString().padLeft(2,'0')}:${callback.minute.toString().padLeft(2,'0')}',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: color)),
            ])),
          const Icon(Icons.arrow_drop_down, size: 16),
        ]),
      ),
    );
  }

  Future<void> _changeContact(ErpData row, String selected, {DateTime? pickedCallback}) async {
    if (_contactBusy) return;
    final id = row['id'].toString();
    final before = contactOf(row);
    if (selected == before && selected != '재연락예정') return;
    // Complex status changes retain the existing full-form validation.
    if (!['신규접수', '부재중', '재연락예정'].contains(selected) ||
        ['상담전환', '보류', '취소'].contains(before) ||
        (row['status'] ?? 'new') != 'new') {
      widget.onEditTap?.call(id);
      return;
    }
    final callback = pickedCallback;
    if (selected == '재연락예정' && callback == null) {
      final anchor = _contactAnchors[id];
      if (anchor == null || anchor.currentContext == null) return;
      final initial = DateTime.tryParse('${row['callbackAt'] ?? ''}')?.toLocal();
      OverlayRegistry.closeAll();
      _callbackPicker.show(context: context, anchorKey: anchor,
        initialDate: initial, initialHour: initial?.hour ?? 14,
        initialMinute: initial?.minute ?? 30, title: '재연락 일시 선택',
        width: 640, height: 520,
        onPicked: (day, h, m) => _changeContact(row, selected,
          pickedCallback: DateTime(day.year, day.month, day.day, h, m)));
      return;
    }
    if (_contactBusy) return;
    setState(() => _contactBusy = true);
    try {
      final doc = ErpStore.instance.collection('receptions').doc(id);
      final snap = await doc.get();
      final latest = snap.data();
      if (latest == null || latest['isDeleted'] == true ||
          contactOf(latest) != before || latest['status'] != row['status'] ||
          latest['callbackAt'] != row['callbackAt']) {
        throw StateError('다른 직원이 변경한 접수입니다. 최신 목록을 확인하세요.');
      }
      await ErpStore.instance.commit([
        {...doc.action('update', {
          'contactState': selected,
          'callbackAt': callback?.toIso8601String(),
          'updatedAt': ErpStore.serverTime,
        }), 'expectedPayload': latest},
        {'op': 'add', 'kind': 'consultationLogs', 'parent': id,
          'data': {'event': 'receptionChange',
            'actorId': Supabase.instance.client.auth.currentUser?.id,
            'actor': Supabase.instance.client.auth.currentUser?.userMetadata?['name']?.toString() ?? Supabase.instance.client.auth.currentUser?.id ?? '미확인',
            'changes': '연락 상태 $before → $selected',
            'createdAt': ErpStore.serverTime}},
      ]);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('연락 상태 변경 완료')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('연락 상태 변경 실패: $e')));
    } finally {
      if (mounted) {
        setState(() => _contactBusy = false);
        _refresh();
      }
    }
  }

  Widget _buildTable(double screenWidth) {
    return FutureBuilder<ErpData>(
      future: _result,
      builder: (context, snap) {
        if (snap.hasError) return TextButton(onPressed: _refresh, child: const Text('접수 조회 실패 · 다시 시도'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final data = snap.data!;
        final rows = (data['rows'] as List).cast<ErpData>();
        final counts = (data['counts'] as List).cast<int>();
        final total = counts[_queue];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _summary(counts),
          if (rows.isEmpty)
            const Center(child: Text('표시할 접수 데이터가 없습니다.'))
          else
            ReceptionGrid(
                strongHeader: true,
                customCell: (key, entry) => key == '연락상태'
                    ? _contactCell(entry.data)
                    : Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(entry.values[key] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xff202826)))),
                onSort: (key, asc) => _change(() {
                      _sort = key;
                      _ascending = asc;
                    }),
                width: screenWidth,
                selected: _selectedDocs,
                onSelect: _toggleSelection,
                onEdit: widget.onEditTap,
                onDetail: widget.onDetailTap,
                columnWidths: const {
                  '번호': 32,
                  '공실여부': 56,
                  '상담예약일': 110,
                  '상담방법': 76,
                  '접수일자': 110,
                  '접수유형': 76,
                  '프로젝트명': 120,
                  '동/호수': 56,
                  '평수': 42,
                  '고객명': 68,
                  '연락처': 100,
                  '상담/계약': 80,
                  '연락상태': 82,
                },
                priority: const [
                  '번호',
                  '공실여부',
                  '상담예약일',
                  '상담방법',
                  '접수일자',
                  '접수유형',
                  '프로젝트명',
                  '동/호수',
                  '평수',
                  '고객명',
                  '연락처',
                  '상담/계약',
                  '연락상태',
                ],
                entries: List.generate(rows.length, (i) {
                  final row = rows[i];
                  final n = _page * _limit + i;
                  final entry =
                      receptionEntry(row['id'], row, _sort == '번호' && _ascending ? n + 1 : total - n);
                  entry.values['연락상태'] = contactOf(row);
                  return entry;
                })),
          if (total > _limit || _page > 0)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                  tooltip: '이전 페이지',
                  onPressed: _page == 0
                      ? null
                      : () => _change(() {
                            _selectedDocs.clear();
                            _page--;
                          }, reset: false),
                  icon: const Icon(Icons.chevron_left)),
              Text('${_page + 1} / ${(total / _limit).ceil()}'),
              IconButton(
                  tooltip: '다음 페이지',
                  onPressed: (_page + 1) * _limit >= total
                      ? null
                      : () => _change(() {
                            _selectedDocs.clear();
                            _page++;
                          }, reset: false),
                  icon: const Icon(Icons.chevron_right))
            ])
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        return WebListScaffold(
          fitColumns: true,
          limit: _limit,
          onLimitChanged: (v) => _change(() => _limit = v),
          searchHint: '검색',
          onSearchChanged: (v) {
            _search?.cancel();
            _search = Timer(const Duration(milliseconds: 350), () => _change(() => _query = v));
          },
          onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,
          showRegisterButton: true,
          onRegisterTap: widget.onRegisterTap,
          filters: _buildFilters(),
          compactToolbar: true,
          childTable: _buildTable(screenWidth),
        );
      },
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 4,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => _change(() => _spaceGroupIndex = i),
        ),
        const ListFilterDivider(),
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
          selectedIndex: _areaGroupIndex,
          onChanged: (i) => _change(() => _areaGroupIndex = i),
        ),
        const ListFilterDivider(),
        ListFilterGroup(
          compact: true,
          labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            _change(() {
              _datePresetIndex = i;
              if (!_isDirectInput) {
                _fromDate = null;
                _toDate = null;
              }
            });
          },
        ),
        if (_isDirectInput) ...[
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (mounted && d != null)
                _change(() {
                  _fromDate = d;
                  if (_toDate?.isBefore(d) == true) _toDate = d;
                });
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (mounted && d != null)
                _change(() {
                  _toDate = d;
                  if (_fromDate?.isAfter(d) == true) _fromDate = d;
                });
            },
          ),
          WebCommonButton.pill(
            text: '조회',
            onPressed: _refresh,
            type: WebButtonType.neutral,
            minWidth: 56,
            radius: 5,
            height: 28,
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------
// UI components
// ------------------------------------------------------------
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
        width: 106,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFB9CDC6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFB9CDC6), width: 1),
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
