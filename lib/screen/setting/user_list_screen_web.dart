import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hoho/widget/web_list_scaffold.dart';

class UserListScreenWeb extends StatefulWidget {
  final VoidCallback onBack;
  final void Function(String userId)? onEditTap;

  const UserListScreenWeb({
    super.key,
    required this.onBack,
    this.onEditTap,
  });

  @override
  State<UserListScreenWeb> createState() => _UserListScreenWebState();
}

class _UserListScreenWebState extends State<UserListScreenWeb> {
  Color _parseManagerColor(String? hex) {
    if (hex == null || hex.isEmpty) return Colors.grey;
    try {
      final v = hex.startsWith('#') ? hex.replaceFirst('#', '0xff') : '0xff$hex';
      return Color(int.parse(v));
    } catch (_) {
      return Colors.grey;
    }
  }

  String s(dynamic v) => (v ?? '').toString();

  DateTime _pickCreatedAt(Map<String, dynamic> data) {
    final v = data['createdAt'];

    if (v is DateTime) return v;
    if (v is String && v.trim().isNotEmpty) {
      final dt = DateTime.tryParse(v);
      if (dt != null) return dt;
      try {
        return DateFormat('yyyy-MM-dd HH:mm').parseStrict(v);
      } catch (_) {}
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  Widget _roleWithColorChip(Map<String, dynamic> data) {
    final role = s(data['role']);
    final colorHex = (data['managerColor'] ?? data['color'])?.toString();

    return Row(
      children: [
        Text(role),
        const SizedBox(width: 6),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: _parseManagerColor(colorHex),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  int _limit = 25;
  String _query = '';

  String formatDate(dynamic v) {
    if (v == null) return '-';
    if (v is DateTime) {
      return DateFormat('yyyy-MM-dd HH:mm').format(v);
    }
    if (v is String && v.isNotEmpty) {
      final dt = DateTime.tryParse(v);
      if (dt != null) {
        return DateFormat('yyyy-MM-dd HH:mm').format(dt);
      }
    }
    return '-';
  }

  bool _matchQuery(Map<String, dynamic> data) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;

    return [
      s(data['name']),
      s(data['email']),
      s(data['phone']),
      s(data['role']),
    ].any((v) => v.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    return WebListScaffold(
      limit: _limit,
      onLimitChanged: (v) => setState(() => _limit = v),
      searchHint: '이름/이메일 검색',
      onSearchChanged: (v) => setState(() => _query = v),
      onDeleteTap: null,
      showRegisterButton: false,
      childTable: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('users')
            .stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final uid = Supabase.instance.client.auth.currentUser?.id;
            return Center(
              child: Text(
                '오류 발생: ${snapshot.error}\nuid: $uid',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rawDocs = List<Map<String, dynamic>>.from(snapshot.data!);

          rawDocs.sort((a, b) {
            final A = _pickCreatedAt(a);
            final B = _pickCreatedAt(b);
            return B.compareTo(A);
          });

          final docs = rawDocs
              .where((data) => _matchQuery(data))
              .toList();

          final limitedDocs = docs.take(_limit).toList();

          if (limitedDocs.isEmpty) {
            return const Center(child: Text('표시할 사용자 데이터가 없습니다.'));
          }

          return DataTable(
            headingRowColor: WidgetStateColor.resolveWith((_) => Colors.grey[200]!),
            columns: const [
              DataColumn(label: Text('이름')),
              DataColumn(label: Text('이메일')),
              DataColumn(label: Text('연락처')),
              DataColumn(label: Text('권한/역할')),
              DataColumn(label: Text('최근로그인')),
              DataColumn(label: Text('등록일')),
              DataColumn(label: Text('수정')),
            ],
            rows: List.generate(limitedDocs.length, (index) {
              final data = limitedDocs[index];
              final docId = s(data['id']);

              return DataRow(
                cells: [
                  DataCell(Text(s(data['name']))),
                  DataCell(Text(s(data['email']))),
                  DataCell(Text(s(data['phone']))),
                  DataCell(_roleWithColorChip(data)),
                  DataCell(Text(formatDate(data['lastLoginAt']))),
                  DataCell(Text(formatDate(data['createdAt']))),
                  DataCell(
                    TextButton(
                      onPressed: () => widget.onEditTap?.call(docId),
                      child: const Text('수정'),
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
