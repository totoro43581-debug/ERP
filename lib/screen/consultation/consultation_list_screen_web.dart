import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:hoho/service/erp_store.dart';
import 'package:flutter/material.dart';

import 'package:hoho/service/soft_delete_service.dart';
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/screen/reception/reception_grid.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class ConsultationListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap; // 호환용(사용 안함)
  final void Function(String docId)? onEditTap;

  // ✅ 수정4차: 상세 진입 콜백
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  const ConsultationListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ConsultationListScreenWeb> createState() =>
      _ConsultationListScreenWebState();
}

class _ConsultationListScreenWebState extends State<ConsultationListScreenWeb> {
  // ✅ 상담은 receptions 컬렉션(배정건만 필터)로 통일
  static const String kCollection = 'receptions';

  // 체크 선택(삭제 대상)
  final Set<String> _selectedDocs = {};

  // WebListScaffold에서 내려오는 limit / 검색어
  int _limit = 25;
  String _query = '';
  int _page = 0;
  String _sort = '접수일자';
  bool _ascending = false;
  late final _stream = ErpStore.instance.collection(kCollection).snapshots(includeMetadataChanges: true);
  bool _ready = false;
  bool _deleting = false;
  QuerySnapshot? _cachedSnapshot;
  Timer? _dayTimer;
  DateTime _cacheDay = DateUtils.dateOnly(DateTime.now());
  Set<String> _visibleIds = {};
  List<ReceptionEntry>? _cachedEntries;
  String get _prefsKey => 'consultation_list_${Supabase.instance.client.auth.currentUser?.id ?? ''}';
  @override
  void initState() {
    super.initState();
    _restoreFilters();
    _dayTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final day = DateUtils.dateOnly(DateTime.now());
      if (!mounted || day == _cacheDay) return;
      setState(() {
        _cacheDay = day;
        _cachedEntries = null;
        _selectedDocs.clear();
      });
    });
  }
  @override
  void dispose() {
    _dayTimer?.cancel();
    super.dispose();
  }
  Future<void> _restoreFilters() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.reload();
      final v = p.getStringList(_prefsKey);
      if (!mounted || v == null || v.length != 12) return;
      setState(() {
        _query = v[0];
        _limit = [10,25,50,100].contains(int.tryParse(v[1])) ? int.parse(v[1]) : 25;
        _page = (int.tryParse(v[2]) ?? 0).clamp(0, 100000).toInt();
        _sort = const ['번호','공실여부','상담예약일','상담방법','접수일자','접수유형','프로젝트명','동/호수','평수','고객명','연락처','상담/계약'].contains(v[3]) ? v[3] : '접수일자';
        _ascending = v[4] == 'true';
        _spaceGroupIndex = (int.tryParse(v[5]) ?? 0).clamp(0,2).toInt();
        _areaGroupIndex = (int.tryParse(v[6]) ?? 0).clamp(0,5).toInt();
        _datePresetIndex = (int.tryParse(v[7]) ?? 0).clamp(0,5).toInt();
        _fromDate = _appliedFrom = DateTime.tryParse(v[9]);
        _toDate = _appliedTo = DateTime.tryParse(v[10]);
      });
    } catch (e) { debugPrint('Consultation filter restore failed: $e'); } finally {
      if (mounted) setState(() => _ready = true);
    }
  }
  Future<void> _saveFilters() async {
    if (!_ready || Supabase.instance.client.auth.currentUser == null) return;
    final key = _prefsKey;
    final values = [_query, '$_limit', '$_page', _sort, '$_ascending',
      '$_spaceGroupIndex', '$_areaGroupIndex', '$_datePresetIndex', '0',
      _appliedFrom?.toIso8601String() ?? '', _appliedTo?.toIso8601String() ?? '', '1'];
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(key, values);
    } catch (e) { debugPrint('Consultation filter save failed: $e'); }
  }
  void _change(VoidCallback change) {
    setState(() { change(); _cachedEntries = null; _page = 0; _selectedDocs.clear(); });
    _saveFilters();
  }
  void _goPage(int page) {
    setState(() { _page = page; _selectedDocs.clear(); });
    _saveFilters();
  }

  // ✅ 수정9차: 상담 필터 UI 복구(주거/상업 + 기간)
  int _spaceGroupIndex = 0; // 전체/주거/상업 (UI만, 기능은 추후 연결 가능)
  int _areaGroupIndex = 0;  // 전체/시지·경산/월성/수성못/침산
  int _datePresetIndex = 0; // 전체/오늘/7일/30일/이번달/직접입력 (UI만)
  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? _appliedFrom;
  DateTime? _appliedTo;

  String _s(dynamic v) => (v ?? '').toString();

  // ✅ 수정6차: 검색은 WebListUtils.matchQuery 사용
  bool _matchFilters(Map<String, dynamic> data) {
    if (!_matchQuery(data)) return false;

    if (_spaceGroupIndex > 0) {
      final space = _s(data['spaceType'] ?? data['type'] ?? data['space']);
      if (_spaceGroupIndex == 1 && !space.contains('주거')) return false;
      if (_spaceGroupIndex == 2 && !space.contains('상업')) return false;
    }

    if (_areaGroupIndex > 0) {
      const branches = ['', '시지·경산', '월성', '수성못', '침산', '전화'];
      if (_areaGroupIndex < branches.length) {
        final target = branches[_areaGroupIndex];
        final method = _s(data['consultMethod']).trim();
        final docBranch = method.isNotEmpty ? method : _s(data['branch']).trim();
        if (target == '시지·경산') {
          if (docBranch != '시지·경산' && !docBranch.contains('시지') && !docBranch.contains('경산')) {
            return false;
          }
        } else {
          if (!docBranch.contains(target)) return false;
        }
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? from, to;
    if (_datePresetIndex >= 1 && _datePresetIndex <= 3) {
      from = today.subtract(Duration(days: [0, 0, 6, 29][_datePresetIndex]));
      to = today;
    } else if (_datePresetIndex == 4) {
      from = DateTime(today.year, today.month);
      to = DateTime(today.year, today.month + 1, 0);
    } else if (_datePresetIndex == 5) {
      from = _appliedFrom;
      to = _appliedTo;
    }
    final created = WebListUtils.pickCreatedAt(data).toLocal();
    if (from != null && created.isBefore(from)) return false;
    if (to != null && !created.isBefore(DateTime(to.year, to.month, to.day + 1))) return false;
    return true;
  }

  bool _matchQuery(Map<String, dynamic> data) {
    return WebListUtils.matchQuery(
      query: _query,
      candidates: <String>[
        _s(data['project']),
        _s(data['projectName']),
        _s(data['customerName']),
        _s(data['phone1']),
        _s(data['address1']),
        _s(data['address2']),
        _s(data['addressDetail']),
        _s(data['branch']),
        // ✅ 수정7차: 담당자 표기 공통화
        WebListUtils.assignedText(data),
      ],
    );
  }

  void _toggleSelection(String docId, bool selected) {
    if (_deleting) return;
    setState(() {
      if (selected) {
        _selectedDocs.add(docId);
      } else {
        _selectedDocs.remove(docId);
      }
    });
  }

  // ============================================================
  // ✅ 수정5차: 실삭제 금지 → 소프트삭제로 통일(접수와 동일)
  // ============================================================
  Future<void> _deleteSelectedDocs() async {
    if (_deleting || _selectedDocs.isEmpty) return;
    final ids = _selectedDocs.intersection(_visibleIds).toList();
    if (ids.isEmpty) {
      setState(() => _selectedDocs.clear());
      return;
    }
    setState(() => _deleting = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('고객 삭제 확인'),
          content: Text('${ids.length}건을 휴지통으로 이동하시겠습니까? 접수 리스트에서도 삭제됩니다.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('삭제')),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final failed = <String>{};
      for (final id in ids) {
        try {
          if (!_visibleIds.contains(id)) {
            failed.add(id);
            continue;
          }
          final doc = await ErpStore.instance.collection(kCollection).doc(id).get();
          final data = doc.data();
          if (!doc.exists || data == null || !_notDeleted(data) ||
              data['isVendor'] == true || !WebListUtils.isAssigned(data) ||
              !_matchFilters(data) || !_visibleIds.contains(id)) {
            failed.add(id);
            continue;
          }
          await SoftDeleteService.softDelete(collection: kCollection, docId: id);
        } catch (e) {
          failed.add(id);
          debugPrint('Consultation delete failed: $e');
        }
      }
      if (!mounted) return;
      setState(() {
        _selectedDocs.removeAll(ids.where((id) => !failed.contains(id)));
        _cachedEntries = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('삭제 ${ids.length - failed.length}건 완료, 실패 ${failed.length}건'),
      ));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  bool _notDeleted(Map<String, dynamic> data) {
    // ✅ 수정5차: isDeleted == true 만 숨김, null/false는 표시
    return (data['isDeleted'] == true) ? false : true;
  }

  // ✅ 수정8차: 1줄 고정 텍스트(세로 찢김 방지)
  Widget _filters() {
    return Wrap(
      spacing: 4,
      runSpacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ListFilterGroup(
          compact: true, labels: const ['전체', '주거', '상업'],
          selectedIndex: _spaceGroupIndex,
          onChanged: (i) => _change(() => _spaceGroupIndex = i),
        ),
        const SizedBox(height: 18, child: VerticalDivider(width: 5, thickness: 1, color: Color(0xffb9cdc6))),
        ListFilterGroup(
          compact: true, labels: const ['전체', '시지·경산', '월성', '수성못', '침산', '전화'],
          selectedIndex: _areaGroupIndex,
          onChanged: (i) => _change(() => _areaGroupIndex = i),
        ),
        const SizedBox(height: 18, child: VerticalDivider(width: 5, thickness: 1, color: Color(0xffb9cdc6))),
        ListFilterGroup(
          compact: true, labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
          selectedIndex: _datePresetIndex,
          onChanged: (i) {
            _change(() {
              _datePresetIndex = i;
              if (i != 5) {
                _fromDate = null;
                _toDate = null;
                _appliedFrom = null;
                _appliedTo = null;
              }
            });
          },
        ),
        if (_datePresetIndex == 5) _dateFilters(),
      ],
    );
  }

  Widget _dateFilters() => Wrap(
    spacing: 4, runSpacing: 3,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
          _MiniBoxButton(
            text: _fmtDate(_fromDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _fromDate);
              if (d != null && mounted) setState(() => _fromDate = d);
            },
          ),
          _MiniBoxButton(
            text: _fmtDate(_toDate),
            enabled: true,
            onTap: () async {
              final d = await _pickDate(context, _toDate);
              if (d != null && mounted) setState(() => _toDate = d);
            },
          ),
          WebCommonButton.pill(
            text: '조회',
            onPressed: () {
              if (_fromDate == null || _toDate == null || _fromDate!.isAfter(_toDate!)) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('시작일과 종료일을 올바르게 선택하세요.')));
                return;
              }
              _change(() { _appliedFrom = _fromDate; _appliedTo = _toDate; });
            },
            type: WebButtonType.neutral,
            minWidth: 56,
            radius: 5,
            height: 28,
          ),
    ],
  );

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

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Center(child: CircularProgressIndicator());
    return WebListScaffold(
      fitColumns: true,
      // ✅ 수정9차: 2000 강제 제거(풀스크린에서 불필요한 가로 스크롤 방지)
      // minContentWidth: 2000,  <-- 제거

      // 상단 공통 프레임(갯수/검색/삭제버튼)
      limit: _limit,
      onLimitChanged: (v) => _change(() => _limit = v),
      searchHint: '검색',
      searchValue: _query,
      onSearchChanged: (v) => _change(() => _query = v),

      // ✅ 선택 없으면 삭제 비활성
      onDeleteTap: _deleting || _selectedDocs.isEmpty ? null : _deleteSelectedDocs,

      // 상담 리스트는 등록 버튼 없음
      showRegisterButton: false,
      onRegisterTap: null,

      // ✅ 수정9차: 상담도 filters 슬롯 사용(버튼 복구)
      filters: _filters(),
      compactToolbar: true,

      childTable: StreamBuilder<QuerySnapshot>(
        // ✅ 수정5차: 서버 limit 제거(배정건이 뒤에 있어도 항상 잡히게)
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            _visibleIds = {};
            return Center(child: Text('오류 발생: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            _visibleIds = {};
            return const Center(child: CircularProgressIndicator());
          }

          final current = snapshot.data!;
          if (!identical(_cachedSnapshot, current) || _cachedEntries == null) {
            final assignedAll = current.docs.where((d) {
              final data = d.data() as Map<String, dynamic>;
              return _notDeleted(data) && data['isVendor'] != true &&
                  WebListUtils.isAssigned(data) && _matchFilters(data);
            }).toList();
            assignedAll.sort((a, b) {
              final cmp = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>)
                  .compareTo(WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>));
              return cmp == 0 ? a.id.compareTo(b.id) : cmp;
            });
            final entries = List.generate(assignedAll.length, (i) =>
                receptionEntry(assignedAll[i].id, assignedAll[i].data() as Map<String, dynamic>, assignedAll.length - i));
            if (_sort != '접수일자' || _ascending) {
              entries.sort((a, b) {
                final x = a.values[_sort] ?? '';
                final y = b.values[_sort] ?? '';
                final cmp = ['번호', '평수'].contains(_sort)
                    ? (double.tryParse(x) ?? 0).compareTo(double.tryParse(y) ?? 0)
                    : x.compareTo(y);
                return cmp == 0 ? a.id.compareTo(b.id) : (_ascending ? cmp : -cmp);
              });
            }
            _cachedSnapshot = current;
            _cachedEntries = entries;
          }
          final entries = _cachedEntries!;
          final total = entries.length;
          final pages = total == 0 ? 1 : (total / _limit).ceil();
          final page = _page.clamp(0, pages - 1).toInt();
          final assigned = entries.skip(page * _limit).take(_limit).toList();

          _visibleIds = assigned.map((e) => e.id).toSet();
          if (assigned.isEmpty) {
            return const Center(child: Text('표시할 상담(배정) 데이터가 없습니다.'));
          }

          // ✅ 수정9차: 테이블 minWidth=2000 강제 제거
          return Column(children: [ReceptionGrid(
              strongHeader: true,
              sortKey: _sort,
              sortAscending: _ascending,
              onSort: (key, asc) => _change(() { _sort = key; _ascending = asc; }),
              selected: _selectedDocs.intersection(_visibleIds),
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
              ],
              entries: assigned),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton(onPressed: page > 0 ? () => _goPage(page - 1) : null, icon: const Icon(Icons.chevron_left)),
                Text('${page + 1} / $pages · $total건'),
                IconButton(onPressed: page + 1 < pages ? () => _goPage(page + 1) : null, icon: const Icon(Icons.chevron_right)),
              ]),
            ]);
        },
      ),
    );
  }
}

// ===================================================================
// ✅ 수정9차: 상담 필터 UI 컴포넌트(견적과 동일 계열)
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
        height: 26,
        width: 106,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : const Color(0xFFDDE5E3),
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
