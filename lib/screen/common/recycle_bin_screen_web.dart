// lib/screen/common/recycle_bin_screen_web.dart
// ===================================================================
// RecycleBinScreenWeb (휴지통)
// ===================================================================

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/service/soft_delete_service.dart';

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

        Expanded(
          child: WebListScaffold(
            limit: _limit,
            onLimitChanged: (v) => setState(() => _limit = v),
            searchHint: '검색',
            onSearchChanged: (v) => setState(() => _query = v),
            showDeleteButton: false,
            showRegisterButton: false,

            childTable: StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client
                  .from(_collection())
                  .stream(primaryKey: ['id']),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('오류 발생'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final raw = snapshot.data!;
                final deletedDocs = raw.where((data) => data['isDeleted'] == true).toList();

                deletedDocs.sort((a, b) {
                  final A = WebListUtils.pickCreatedAt(a);
                  final B = WebListUtils.pickCreatedAt(b);
                  return B.compareTo(A);
                });

                final filtered = deletedDocs
                    .where((data) => _matchQuery(data))
                    .take(_limit)
                    .toList();

                return SingleChildScrollView(
                  child: DataTable(
                    headingRowColor: WebTableStyle.headingRowColor(),
                    headingTextStyle: WebTableStyle.headingTextStyle(),
                    dataTextStyle: WebTableStyle.dataTextStyle(),
                    columns: const [
                      DataColumn(label: Text('삭제일')),
                      DataColumn(label: Text('프로젝트명')),
                      DataColumn(label: Text('고객명')),
                      DataColumn(label: Text('연락처')),
                      DataColumn(label: Text('담당자')),
                      DataColumn(label: Text('복원')),
                    ],
                    rows: filtered.map((data) {
                      final docId = _s(data['id']);

                      return DataRow(
                        cells: [
                          DataCell(Text(WebListUtils.formatTimestamp(data['deletedAt']))),
                          DataCell(Text(_s(data['project'] ?? data['projectName']))),
                          DataCell(Text(_s(data['customerName']))),
                          DataCell(Text(_s(data['phone1']))),
                          DataCell(Text(_s(data['managerName'] ?? data['manager'] ?? '—'))),
                          DataCell(
                            WebCommonButton.pill(
                              text: '복원',
                              onPressed: () async {
                                await SoftDeleteService.restore(
                                  collection: _collection(),
                                  docId: docId,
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
