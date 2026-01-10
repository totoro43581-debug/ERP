// lib/screen/reception/reception_list_screen_web.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart'; // ✅ 공통 리스트 프레임
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

// ✅ 유틸/테이블 스타일
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_table_style.dart';

// ✅ 수정15차(이번): HomeScreenWeb 호환용 별칭 위젯 추가
// - 기존 파일 내 실제 구현 클래스명이 ReceptionListScreen(또는 다른 이름)이라
//   HomeScreenWeb에서 ReceptionListScreenWeb를 못 찾는 문제 발생
// - 해결: ReceptionListScreenWeb → 내부적으로 기존 ReceptionListScreen를 그대로 호출하는 래퍼 제공
class ReceptionListScreenWeb extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ✅ 수정16차: 이 배너가 안 보이면 “이 화면이 렌더링 자체가 안 됨”
        Container(
          height: 40,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          color: const Color(0xFFFFE08A),
          child: const Text(
            '✅ ReceptionListScreenWeb 렌더링됨(수정16차)',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        Expanded(
          child: ReceptionListScreen(
            onRegisterTap: onRegisterTap,
            onEditTap: onEditTap,
            onDetailTap: onDetailTap,
          ),
        ),
      ],
    );
  }

}

class ReceptionListScreen extends StatefulWidget {
  final VoidCallback? onRegisterTap;
  final void Function(String receptionId)? onEditTap;
  final void Function(Map<String, dynamic> data)? onDetailTap;

  const ReceptionListScreen({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
  });

  @override
  State<ReceptionListScreen> createState() => _ReceptionListScreenState();
}

class _ReceptionListScreenState extends State<ReceptionListScreen> {
  final Set<String> _selectedDocs = {};
  int _limit = 25;
  String _query = '';

  // ✅ 수정1차: 필터 상태값
  String? _spaceFilter;
  String? _branchFilter;
  String? _dateLabel;

  // ✅ 수정2차: 사용자 요구 UI(버튼 그룹) 상태값
  // - 공간: 전체/주거/상업
  int _spaceGroupIndex = 0;
  // - 지점: 전체/시지·경산/월성/수성못/침산
  int _areaGroupIndex = 0;
  // - 기간: 전체/오늘/7일/30일/이번달/직접입력
  int _datePresetIndex = 0;

  // ✅ 수정2차: 직접입력(날짜 범위)
  DateTime? _fromDate;
  DateTime? _toDate;

  String _s(dynamic v) => (v ?? '').toString();

  bool get _isDirectInput => _datePresetIndex == 5; // 직접입력

  void _toggleSelection(String docId, bool selected) {
    setState(() {
      if (selected) {
        _selectedDocs.add(docId);
      } else {
        _selectedDocs.remove(docId);
      }
    });
  }

  // ============================================================
  // ✅ 실삭제 금지 → 소프트삭제
  // ============================================================
  Future<void> _deleteSelectedDocs() async {
    for (final docId in _selectedDocs) {
      await SoftDeleteService.softDelete(collection: 'receptions', docId: docId);
    }
    setState(() => _selectedDocs.clear());
  }

  bool _notDeleted(Map<String, dynamic> data) {
    // true만 숨김, null/false는 노출
    return (data['isDeleted'] == true) ? false : true;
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
        // ✅ (선택) 담당자 텍스트도 검색 후보에 포함하면 UX 좋아짐
        WebListUtils.assignedText(data),
      ],
    );
  }

  // ✅ 수정2차: 날짜 선택 공통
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

  // ✅ 수정1차: TOPBAR + TABLE "동일 가로 스크롤" 프레임
  // - 한 덩어리로 묶어 TOPBAR/테이블 정렬/스크롤 완전 동일화
  // ⚠️ 현재 WebListScaffold 구조상 filters 슬롯과 childTable이 분리되어 있어
  //    이 프레임을 여기서 바로 적용하지는 않고 "유지"만 합니다.
  //    (실제 적용은 web_list_scaffold.dart에서 topbar+table을 한 덩어리로 묶는 것이 정답)
  Widget _buildHScrollFrame({
    required Widget topBar,
    required Widget table,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 웹 업무용 최소 폭(테이블 컬럼 합계가 대략 이 이상이면 안정)
        const double minTableWidth = 1550;

        final double minWidth =
        constraints.maxWidth > minTableWidth ? constraints.maxWidth : minTableWidth;

        final ScrollController h = ScrollController();

        return Scrollbar(
          controller: h,
          thumbVisibility: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: h,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: minWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topBar,
                  const SizedBox(height: 10),
                  table,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ✅ 수정3차: 테이블 빌더(반드시 "클래스 안"에 존재해야 함)
  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('receptions').snapshots(
        includeMetadataChanges: true,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('오류 발생'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final raw = snapshot.data!.docs.toList();

        // 1) 삭제 필터
        final visible = raw.where((d) => _notDeleted(d.data() as Map<String, dynamic>)).toList();

        // 2) createdAt DESC 정렬(클라)
        visible.sort((a, b) {
          final A = WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B = WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        // 3) 검색 필터 (전체)
        final filteredAll =
        visible.where((d) => _matchQuery(d.data() as Map<String, dynamic>)).toList();

        // 4) 화면 표시용 limit 적용
        final filtered = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (filtered.isEmpty) {
          return const Center(child: Text('표시할 접수 데이터가 없습니다.'));
        }

        // ✅ 수정4차(이번): 텍스트 깨짐(세로 줄바꿈) 방지 "유동형"
        // - 폭(width)을 고정(_cell)하면 "모자란 공간이 화면 밖으로 밀려 보이는" 부작용이 생김
        // - 따라서 폭은 DataTable에 맡기고, Text만 "한 줄 고정 + ... 처리"로 통일
        Text _nw(String text, {TextAlign align = TextAlign.left}) {
          return Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
          );
        }

        return DataTable(
          headingRowColor: WebTableStyle.headingRowColor(),

          // ✅ 수정4차(이번): 행 높이/간격 안정화(웹에서 깨짐/경고 줄이는데 도움)
          columnSpacing: 18,
          horizontalMargin: 12,
          headingRowHeight: 44,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 44,

          columns: const [
            DataColumn(label: Text('')),
            DataColumn(label: Text('번호')),
            DataColumn(label: Text('지점')),
            DataColumn(label: Text('공실여부')),
            DataColumn(label: Text('상담예약일')),
            DataColumn(label: Text('상담방법')),
            DataColumn(label: Text('접수일자')),
            DataColumn(label: Text('접수유형')),
            DataColumn(label: Text('프로젝트명')),
            DataColumn(label: Text('동/호수')),
            DataColumn(label: Text('평수')),
            DataColumn(label: Text('고객명')),
            DataColumn(label: Text('연락처')),
            DataColumn(label: Text('상담/계약')),
            DataColumn(label: Text('관리')),
          ],
          rows: List.generate(filtered.length, (index) {
            final doc = filtered[index];
            final data = doc.data() as Map<String, dynamic>;
            final isSelected = _selectedDocs.contains(doc.id);

            final rowData = <String, dynamic>{
              ...data,
              'id': data['id'] ?? doc.id,
            };

            void goDetail() => widget.onDetailTap?.call(rowData);

            return DataRow(
              selected: isSelected,
              cells: [
                DataCell(
                  Checkbox(
                    value: isSelected,
                    onChanged: (v) => _toggleSelection(doc.id, v ?? false),
                  ),
                ),
                DataCell(_nw('${total - index}', align: TextAlign.center), onTap: goDetail),
                DataCell(_nw(_s(data['branch'])), onTap: goDetail),
                DataCell(_nw(_s(data['emptyStatus'])), onTap: goDetail),
                DataCell(
                  _nw(WebListUtils.formatTimestamp(
                    data['reservationDate'] ?? data['reservationDateTime'],
                  )),
                  onTap: goDetail,
                ),
                DataCell(_nw(_s(data['consultMethod'])), onTap: goDetail),
                DataCell(_nw(WebListUtils.formatCreatedAt(data)), onTap: goDetail),
                DataCell(_nw(_s(data['receptionSource'] ?? data['receptionType'])), onTap: goDetail),
                DataCell(_nw(_s(data['project'] ?? data['projectName'])), onTap: goDetail),
                DataCell(_nw(_s(data['address2'] ?? data['addressDetail'])), onTap: goDetail),
                DataCell(_nw(_s(data['area'])), onTap: goDetail),
                DataCell(_nw(_s(data['customerName'])), onTap: goDetail),
                DataCell(_nw(_s(data['phone1'])), onTap: goDetail),
                DataCell(_nw(WebListUtils.assignedText(data)), onTap: goDetail),
                DataCell(
                  WebCommonButton.pill(
                    text: '수정',
                    type: WebButtonType.edit,
                    minWidth: 56,
                    height: 28,
                    onPressed: () => widget.onEditTap?.call(doc.id),
                  ),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '검색',
      onSearchChanged: (v) => setState(() => _query = v),

      // ✅ 접수는 삭제/등록 둘 다 있음
      onDeleteTap: _selectedDocs.isEmpty ? null : _deleteSelectedDocs,

      showRegisterButton: true,
      onRegisterTap: () => widget.onRegisterTap?.call(),

      // ✅ 수정1차: 공간/지점/날짜 필터 슬롯 주입(자리부터 확보)
      // - 지금은 UI만 먼저(동작 연결은 다음 단계에서 필드명 확정 후)
      // - "박스" 톤은 Dropdown 박스 스타일로 통일(스캐폴드 limit 박스와 동일 계열)

      // ✅ 수정2차(이번): 사용자 요구 UI로 변경(한 줄)
      filters: Row(
        children: [
          _MiniToggleGroup(
            labels: const ['전체', '주거', '상업'],
            selectedIndex: _spaceGroupIndex,
            onChanged: (i) => setState(() => _spaceGroupIndex = i),
          ),
          const SizedBox(width: 10),
          _MiniToggleGroup(
            labels: const ['전체', '시지·경산', '월성', '수성못', '침산'],
            selectedIndex: _areaGroupIndex,
            onChanged: (i) => setState(() => _areaGroupIndex = i),
          ),
          const SizedBox(width: 10),
          _MiniToggleGroup(
            labels: const ['전체', '오늘', '7일', '30일', '이번달', '직접입력'],
            selectedIndex: _datePresetIndex,
            onChanged: (i) {
              setState(() {
                _datePresetIndex = i;
                if (!_isDirectInput) {
                  _fromDate = null;
                  _toDate = null;
                }
              });
            },
          ),
          if (_isDirectInput) ...[
            const SizedBox(width: 10),
            _MiniBoxButton(
              text: _fmtDate(_fromDate),
              enabled: true,
              onTap: () async {
                final d = await _pickDate(context, _fromDate);
                if (d != null) setState(() => _fromDate = d);
              },
            ),
            const SizedBox(width: 8),
            _MiniBoxButton(
              text: _fmtDate(_toDate),
              enabled: true,
              onTap: () async {
                final d = await _pickDate(context, _toDate);
                if (d != null) setState(() => _toDate = d);
              },
            ),
            const SizedBox(width: 8),
            WebCommonButton.pill(
              text: '조회',
              onPressed: () {
                // ✅ 수정2차: 조회 동작은 다음 단계에서 실제 필터(날짜 기준 필드) 확정 후 적용
                // 지금은 UI만 먼저.
              },
              type: WebButtonType.neutral,
              minWidth: 56,
              height: 28,
            ),
          ],
        ],
      ),

      // ✅ 필수: childTable 반드시 전달
      childTable: _buildTable(),
    );
  }
}

// ✅ 수정2차: “첫 번째 이미지” 형태의 버튼 그룹(전체/주거/상업 등)
class _MiniToggleGroup extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _MiniToggleGroup({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return ToggleButtons(
      isSelected: isSelected,
      onPressed: onChanged,
      borderRadius: BorderRadius.circular(6),
      constraints: const BoxConstraints(minHeight: 28),
      borderWidth: 1,
      borderColor: const Color(0xFFCBD5E1),
      selectedBorderColor: const Color(0xFF111827),
      fillColor: Colors.white,
      selectedColor: Colors.black,
      color: const Color(0xFF111827),
      children: labels
          .map(
            (t) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            t,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      )
          .toList(),
    );
  }
}

// ✅ 수정2차: 직접입력 날짜 “박스 버튼”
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
          color: enabled ? Colors.white : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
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
                color: enabled ? Colors.black87 : const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.calendar_today,
              size: 16,
              color: enabled ? Colors.black54 : const Color(0xFF9CA3AF),
            ),
          ],
        ),
      ),
    );
  }
}
