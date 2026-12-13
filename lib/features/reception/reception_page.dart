import 'package:material_ui/material_ui.dart';

class ReceptionPage extends StatelessWidget {
  const ReceptionPage({
    super.key,
    required this.customer,
    required this.project,
    required this.rows,
    required this.save,
    required this.refresh,
    required this.message,
  });
  final TextEditingController customer, project;
  final List<Map<String, dynamic>> rows;
  final VoidCallback? save, refresh;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 940),
      child: ListView.builder(
        key: const PageStorageKey<String>('hoho-recent'),
        padding: const EdgeInsets.all(24),
        itemCount: rows.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('접수 등록', style: Theme.of(context).textTheme.titleLarge),
                const Text('테스트 데이터만 입력하세요.'),
                if (save == null) const LinearProgressIndicator(),
                if (message.isNotEmpty)
                  Text(
                    message,
                    style: const TextStyle(color: Colors.deepOrange),
                  ),
                TextField(
                  controller: customer,
                  enabled: save != null,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: '고객명'),
                ),
                TextField(
                  controller: project,
                  enabled: save != null,
                  decoration: const InputDecoration(labelText: '프로젝트명'),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: save, child: const Text('접수 등록')),
                const Divider(height: 40),
                Row(
                  children: [
                    const Expanded(child: Text('최근 접수 25건')),
                    TextButton(onPressed: refresh, child: const Text('새로고침')),
                  ],
                ),
                if (rows.isEmpty && save != null) const Text('등록된 접수가 없습니다.'),
              ],
            );
          }
          final row = rows[index - 1];
          return ListTile(
            title: Text(row['customer_name'] as String),
            subtitle: Text(row['project'] as String),
            trailing: Text(
              DateTime.parse(
                row['created_at'] as String,
              ).toLocal().toString().substring(0, 16),
            ),
          );
        },
      ),
    ),
  );
}
