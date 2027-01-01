// lib/screen/setting/vendor_list_screen_web.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/list/responsive_grid.dart';
import 'vendor_register_screen_web.dart';

class VendorListScreenWeb extends StatefulWidget {
  final VoidCallback onBack;

  const VendorListScreenWeb({super.key, required this.onBack});

  @override
  State<VendorListScreenWeb> createState() => _VendorListScreenWebState();
}

class _VendorListScreenWebState extends State<VendorListScreenWeb> {
  int _limit = 25;
  String _query = '';
  bool _isRegistering = false;
  String? _editingVendorId;
  final Set<String> _selectedDocs = {};

  String s(dynamic v) => (v ?? '').toString();

  DateTime _pickCreatedAt(Map<String, dynamic> data) {
    final v = data['createdAt'];
    if (v is Timestamp) return v.toDate();
    if (v is String && v.trim().isNotEmpty) {
      try {
        return DateTime.parse(v);
      } catch (_) {}
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String formatDate(dynamic v) {
    if (v == null) return '-';
    if (v is Timestamp) {
      return DateFormat('yyyy-MM-dd HH:mm').format(v.toDate());
    }
    if (v is String && v.isNotEmpty) {
      try {
        return DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(v));
      } catch (_) {}
    }
    return '-';
  }

  bool _matchQuery(Map<String, dynamic> data) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;

    return [
      s(data['vendorName']),
      ...TradeCatalog.registeredVendorCategories(data),
      s(data['name']),
      s(data['phone']),
      s(data['managerName']),
      s(data['status']),
    ].any((v) => v.toLowerCase().contains(q));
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

  @override
  Widget build(BuildContext context) {
    if (_isRegistering || _editingVendorId != null) {
      return VendorRegisterScreenWeb(
        editingVendorId: _editingVendorId,
        onCancel: () => setState(() {
          _isRegistering = false;
          _editingVendorId = null;
        }),
      );
    }

    return WebListScaffold(
      fitColumns: true,
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '업체명/담당자/카테고리/매니저 검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: null,
      showRegisterButton: true,
      onRegisterTap: () => setState(() => _isRegistering = true),
      childTable: StreamBuilder<QuerySnapshot>(
        stream: ErpStore.instance.collection('receptions').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('오류 발생: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rawDocs = snapshot.data!.docs.toList();
          final validDocs = rawDocs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['isVendor'] == true && (data['isDeleted'] != true);
          }).toList();

          validDocs.sort((a, b) {
            final A = _pickCreatedAt(a.data() as Map<String, dynamic>);
            final B = _pickCreatedAt(b.data() as Map<String, dynamic>);
            return B.compareTo(A);
          });

          final docs = validDocs
              .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
              .toList();

          if (docs.isEmpty) {
            return const Center(child: Text('등록된 업체가 없습니다.'));
          }

          return ResponsiveGrid(
            onDetail: (row) => setState(() => _editingVendorId = row['id'] as String),
            selected: _selectedDocs,
            onSelect: _toggleSelection,
            columnWidths: const {
              '번호': 52,
              '카테고리': 100,
              '업체명': 130,
              '담당자': 90,
              '전화번호': 130,
              '요청 매니저': 100,
              '승인구분': 80,
              '평가': 60,
              '등록일': 138,
            },
            priority: const [
              '업체명',
              '카테고리',
              '전화번호',
              '담당자',
              '요청 매니저',
              '승인구분',
              '평가',
              '번호',
              '등록일',
            ],
            actionWidth: 80,
            actions: (id) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WebCommonButton.pill(
                  text: '수정',
                  onPressed: () => setState(() => _editingVendorId = id),
                  type: WebButtonType.edit,
                  minWidth: 56,
                  height: 28,
                ),
              ],
            ),
            entries: List.generate(docs.length, (index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;

              return (
                id: doc.id,
                data: {...data, 'id': doc.id},
                values: <String, String>{
                  '번호': (docs.length - index).toString(),
                  '카테고리': TradeCatalog.registeredVendorCategories(data).join(' · '),
                  '업체명': s(data['vendorName']),
                  '담당자': s(data['name']),
                  '전화번호': s(data['phone']),
                  '요청 매니저': s(data['managerName']),
                  '승인구분': s(data['status']),
                  '평가': '${data['rating'] ?? 0}점',
                  '등록일': formatDate(data['createdAt']),
                }
              );
            }),
          );
        },
      ),
    );
  }
}
