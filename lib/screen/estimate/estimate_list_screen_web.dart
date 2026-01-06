// lib/screen/estimate/estimate_list_screen_web.dart
// ===================================================================
// EstimateListScreenWeb (웹) - 견적 리스트 1단계
//
// ✅ 수정1차
// - Firestore /estimates 목록을 테이블로 표시
// - 아직 "접수 연결/자동채움/등록/수정"은 하지 않음 (다음 단계)
// - HomeScreenWeb 메인컨텐츠 영역에 들어갈 수 있게 Scaffold/AppBar 없음
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class EstimateListScreenWeb extends StatefulWidget {
  final VoidCallback? onRegisterTap; // 다음 단계에서 사용(등록 화면 이동)
  final void Function(String estimateId)? onEditTap; // 다음 단계에서 사용(수정 화면 이동)

  const EstimateListScreenWeb({
    super.key,
    this.onRegisterTap,
    this.onEditTap,
  });

  @override
  State<EstimateListScreenWeb> createState() => _EstimateListScreenWebState();
}

class _EstimateListScreenWebState extends State<EstimateListScreenWeb> {
  final _df = DateFormat('yyyy-MM-dd HH:mm');

  int _limit = 25;

  // 검색(다음 단계 확장용) - 지금은 UI만
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Query<Map<String, dynamic>> _baseQuery() {
    // ✅ createdAt이 Timestamp로 저장되어 있지 않을 수도 있어 안전하게 최신순 정렬은 다음 단계에서 확정
    // 여기서는 서버 orderBy 강제하지 않고, limit만 적용
    return FirebaseFirestore.instance.collection('estimates').limit(_limit);
  }

  String _fmtCreated(dynamic v) {
    try {
      if (v == null) return '';
      if (v is Timestamp) return _df.format(v.toDate());
      if (v is String) {
        final d = DateTime.tryParse(v);
        if (d != null) return _df.format(d);
      }
      return v.toString();
    } catch (_) {
      return '';
    }
  }

  String _s(dynamic v) => (v ?? '').toString();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단 바 (견적리스트 + 버튼들)
          Row(
            children: [
              const Expanded(
                child: Text(
                  '견적 리스트',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 36,
                child: DropdownButton<int>(
                  value: _limit,
                  items: const [
                    DropdownMenuItem(value: 10, child: Text('10')),
                    DropdownMenuItem(value: 25, child: Text('25')),
                    DropdownMenuItem(value: 50, child: Text('50')),
                    DropdownMenuItem(value: 100, child: Text('100')),
                  ],
                  onChanged: (v) => setState(() => _limit = v ?? 25),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 220,
                height: 36,
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    hintText: '검색(다음 단계)',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 36,
                child: OutlinedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('조회'),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 36,
                child: FilledButton(
                  onPressed: widget.onRegisterTap, // 다음 단계에서 연결
                  child: const Text('등록'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 테이블 카드
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE6E6EA)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _baseQuery().snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: Text('불러오기 실패: ${snap.error}'));
                  }

                  final docs = snap.data?.docs ?? [];

                  // ✅ 지금은 orderBy를 안 걸었으므로, createdAtTs / createdAt / createdAtIso 등을 기준으로 클라이언트 정렬
                  final sorted = docs.toList()
                    ..sort((a, b) {
                      DateTime? toDate(Map<String, dynamic> d) {
                        final x = d['createdAtTs'] ?? d['createdAt'] ?? d['createdAtIso'];
                        if (x is Timestamp) return x.toDate();
                        if (x is String) return DateTime.tryParse(x);
                        return null;
                      }

                      final da = toDate(a.data());
                      final db = toDate(b.data());
                      if (da == null && db == null) return 0;
                      if (da == null) return 1;
                      if (db == null) return -1;
                      return db.compareTo(da); // 최신순
                    });

                  if (sorted.isEmpty) {
                    return const Center(child: Text('견적 데이터가 없습니다.'));
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 1100),
                      child: SingleChildScrollView(
                        child: DataTable(
                          headingRowHeight: 44,
                          dataRowMinHeight: 44,
                          dataRowMaxHeight: 56,
                          columns: const [
                            DataColumn(label: Text('문서ID')),
                            DataColumn(label: Text('접수 연결(receptionId)')),
                            DataColumn(label: Text('고객명')),
                            DataColumn(label: Text('연락처')),
                            DataColumn(label: Text('주소')),
                            DataColumn(label: Text('면적')),
                            DataColumn(label: Text('담당매니저')),
                            DataColumn(label: Text('등록일')),
                            DataColumn(label: Text('관리')),
                          ],
                          rows: sorted.map((doc) {
                            final d = doc.data();
                            final estimateId = doc.id;

                            // 지금은 필드가 없을 수 있으니 안전하게
                            final receptionId = _s(d['receptionId']);
                            final customerName = _s(d['customerName']);
                            final phone1 = _s(d['phone1']);
                            final address1 = _s(d['address1']);
                            final area = _s(d['area']);
                            final managerName = _s(d['managerName']);
                            final createdAt = _fmtCreated(d['createdAtTs'] ?? d['createdAt'] ?? d['createdAtIso']);

                            return DataRow(
                              cells: [
                                DataCell(Text(estimateId)),
                                DataCell(Text(receptionId)),
                                DataCell(Text(customerName)),
                                DataCell(Text(phone1)),
                                DataCell(Text(address1)),
                                DataCell(Text(area)),
                                DataCell(Text(managerName)),
                                DataCell(Text(createdAt)),
                                DataCell(
                                  Row(
                                    children: [
                                      SizedBox(
                                        height: 30,
                                        child: OutlinedButton(
                                          onPressed: widget.onEditTap == null
                                              ? null
                                              : () => widget.onEditTap!(estimateId),
                                          child: const Text('수정'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
