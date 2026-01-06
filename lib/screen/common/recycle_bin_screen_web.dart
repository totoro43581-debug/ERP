// lib/screen/common/recycle_bin_screen_web.dart
// ===================================================================
// RecycleBinScreenWeb (휴지통)
// - 수정1차: 접수/상담 소프트삭제 데이터 조회 + 복원 UI
// - 수정2차: WebListScaffold + WebCommonButton 스타일 통일
// - 수정3차(정합):
//   1) 버튼 타입 지정(목록으로=edit, 복원=register) → 색상 규칙 고정
//   2) DataTable 헤더 스타일 WebTableStyle 적용 유지
//   3) 검색은 WebListUtils.matchQuery로 유지(클라이언트 필터)
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

// ✅ 사용자님 현재 경로 유지(단, 경로 통일은 별도 단계에서 정리 권장)
import 'package:hoho/widget/list/web_list_utils.dart';
import 'package:hoho/widget/web_table_style.dart';

class RecycleBinScreenWeb extends StatefulWidget {
  final VoidCallback onBack;
  const RecycleBinScreenWeb({super.key, required this.onBack});

  @override
  State<RecycleBinScreenWeb> createState() => _RecycleBinScreenWebState();
}

class _RecycleBinScreenWebState extends State<RecycleBinScreenWeb> {
  int _limit = 25;
  String _query = '';
  int _tab = 0; // 0=접수, 1=상담

  String _collection() => _tab == 0 ? 'receptions' : 'consultations';
  String _title() => _tab == 0 ? '휴지통 - 접수' : '휴지통 - 상담';

  String _s(dynamic v) => (v ?? '').toString();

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
        _s(data['branch']),
        _s(data['managerName']),
        _s(data['manager']),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ============================================================
        // 상단 타이틀 + 탭 + 뒤로
        // ============================================================
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Text(
                _title(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 14),

              ToggleButtons(
                isSelected: [_tab == 0, _tab == 1],
                onPressed: (i) => setState(() => _tab = i),
                borderRadius: BorderRadius.circular(10),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('접수'),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text('상담'),
                  ),
                ],
              ),

              const Spacer(),

              // ✅ 수정3차: 목록으로 = edit 타입(흰/검/테두리)
              WebCommonButton.pill(
                text: '목록으로',
                onPressed: widget.onBack,
                type: WebButtonType.edit,
                minWidth: 92,
                height: 34,
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // ============================================================
        // 리스트 프레임
        // ============================================================
        Expanded(
          child: WebListScaffold(
            limit: _limit,
            onLimitChanged: (v) => setState(() => _limit = v),
            searchHint: '검색',
            onSearchChanged: (v) => setState(() => _query = v),

            // 휴지통: 삭제/등록 없음(복원만 제공)
            showDeleteButton: false,
            showRegisterButton: false,

            childTable: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection(_collection())
                  .where('isDeleted', isEqualTo: true)
                  .orderBy('deletedAt', descending: true)
                  .limit(_limit)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('오류 발생'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs.toList();

                // ✅ 검색은 클라이언트 처리
                final filtered = docs
                    .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
                    .toList();

                return SingleChildScrollView(
                  child: DataTable(
                    headingRowColor: WebTableStyle.headingRowColor(),
                    headingTextStyle: WebTableStyle.headingTextStyle(),
                    dataTextStyle: WebTableStyle.dataTextStyle(),
                    // 가능한 Flutter 버전이면 아래도 적용(행 높이 축소)
                    // headingRowHeight: 38,
                    // dataRowMinHeight: 38,
                    // dataRowMaxHeight: 40,

                    columns: const [
                      DataColumn(label: Text('삭제일')),
                      DataColumn(label: Text('프로젝트명')),
                      DataColumn(label: Text('고객명')),
                      DataColumn(label: Text('연락처')),
                      DataColumn(label: Text('담당자')),
                      DataColumn(label: Text('복원')),
                    ],
                    rows: filtered.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;

                      return DataRow(
                        cells: [
                          DataCell(Text(WebListUtils.formatTimestamp(data['deletedAt']))),
                          DataCell(Text(_s(data['project'] ?? data['projectName']))),
                          DataCell(Text(_s(data['customerName']))),
                          DataCell(Text(_s(data['phone1']))),
                          DataCell(Text(_s(data['managerName'] ?? data['manager'] ?? '—'))),
                          DataCell(
                            // ✅ 수정3차: 복원 = register 타입(초록/흰)
                            WebCommonButton.pill(
                              text: '복원',
                              onPressed: () async {
                                await SoftDeleteService.restore(
                                  collection: _collection(),
                                  docId: doc.id,
                                );
                              },
                              type: WebButtonType.register,
                              minWidth: 72,
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
