// lib/screen/setting/vendor_list_screen_web.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';
import 'package:hoho/widget/web_list_scaffold.dart';
import 'package:hoho/widget/web_common_button.dart';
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
      s(data['category']),
      s(data['name']),
      s(data['phone']),
      s(data['managerName']),
      s(data['status']),
    ].any((v) => v.toLowerCase().contains(q));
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

          return DataTable(
            headingRowColor: WidgetStateProperty.resolveWith((_) => const Color(0xFFDCEEFF)),
            columns: const [
              DataColumn(label: Text('번호')),
              DataColumn(label: Text('카테고리')),
              DataColumn(label: Text('업체명')),
              DataColumn(label: Text('담당자')),
              DataColumn(label: Text('전화번호')),
              DataColumn(label: Text('요청 매니저')),
              DataColumn(label: Text('승인구분')),
              DataColumn(label: Text('평가')),
              DataColumn(label: Text('등록일')),
              DataColumn(label: Text('관리')),
            ],
            rows: List.generate(docs.length, (index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;

              return DataRow(
                cells: [
                  DataCell(Text('${docs.length - index}')),
                  DataCell(Text(s(data['category']))),
                  DataCell(Text(s(data['vendorName']))),
                  DataCell(Text(s(data['name']))),
                  DataCell(Text(s(data['phone']))),
                  DataCell(Text(s(data['managerName']))),
                  DataCell(Text(s(data['status']))),
                  DataCell(Text('${data['rating'] ?? 0}점')),
                  DataCell(Text(formatDate(data['createdAt']))),
                  DataCell(
                    WebCommonButton.pill(
                      text: '수정',
                      onPressed: () => setState(() => _editingVendorId = doc.id),
                      type: WebButtonType.edit,
                      minWidth: 56,
                      height: 28,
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
