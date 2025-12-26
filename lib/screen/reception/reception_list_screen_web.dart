import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/list/web_list_scaffold.dart'; // ✅ 공통 리스트 프레임
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

// ✅ 유틸/테이블 스타일
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/list/web_table_style.dart';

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

  String _s(dynamic v) => (v ?? '').toString();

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

      childTable: StreamBuilder<QuerySnapshot>(
        // ✅ 수정1차(정리): 서버 limit 제거
        // - 정렬/삭제필터/검색 후 take(limit) 적용
        // - "뒤에 있는 데이터가 화면에 안 뜨는 문제" 방지
        stream: FirebaseFirestore.instance
            .collection('receptions')
            .snapshots(includeMetadataChanges: true),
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
          final filteredAll = visible.where((d) => _matchQuery(d.data() as Map<String, dynamic>)).toList();

          // 4) 화면 표시용 limit 적용
          final filtered = filteredAll.take(_limit).toList();

          final total = filteredAll.length;

          if (filtered.isEmpty) {
            return const Center(child: Text('표시할 접수 데이터가 없습니다.'));
          }

          return DataTable(
            headingRowColor: WebTableStyle.headingRowColor(),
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
                      onChanged: (value) => _toggleSelection(doc.id, value ?? false),
                    ),
                  ),
                  DataCell(Text('${total - index}'), onTap: goDetail),
                  DataCell(Text(_s(data['branch'])), onTap: goDetail),
                  DataCell(Text(_s(data['emptyStatus'])), onTap: goDetail),
                  DataCell(
                    Text(WebListUtils.formatTimestamp(data['reservationDate'] ?? data['reservationDateTime'])),
                    onTap: goDetail,
                  ),
                  DataCell(Text(_s(data['consultMethod'])), onTap: goDetail),

                  // ✅ 수정1차(정리): DateFormat 직접 사용 제거 → utils로 통일
                  DataCell(
                    Text(WebListUtils.formatCreatedAt(data)),
                    onTap: goDetail,
                  ),

                  DataCell(Text(_s(data['receptionSource'] ?? data['receptionType'])), onTap: goDetail),
                  DataCell(Text(_s(data['project'] ?? data['projectName'])), onTap: goDetail),
                  DataCell(Text(_s(data['address2'] ?? data['addressDetail'])), onTap: goDetail),
                  DataCell(Text(_s(data['area'])), onTap: goDetail),
                  DataCell(Text(_s(data['customerName'])), onTap: goDetail),
                  DataCell(Text(_s(data['phone1'])), onTap: goDetail),

                  // ✅ 수정1차(정리): 담당자 표기 로직 Screen에서 제거 → utils로 통일
                  DataCell(Text(WebListUtils.assignedText(data)), onTap: goDetail),

                  DataCell(
                    WebCommonButton.pill(
                      text: '수정',
                      onPressed: () => widget.onEditTap?.call(doc.id),
                      minWidth: 60,
                      height: 30,
                    ),
                  ),
                ],
              );
            }),
          );
        },
      ),
    );
  }
}
