import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (!url.startsWith('https://') || !key.startsWith('sb_publishable_')) {
    runApp(const MaterialApp(home: Scaffold(body: Center(
      child: Text('ERP 프로젝트 URL과 sb_publishable_ 공개 키를 확인하세요.'),
    ))));
    return;
  }
  await Supabase.initialize(url: url, anonKey: key);
  runApp(MaterialApp(
    title: 'HOHO ERP | 접수 테스트',
    theme: ThemeData(colorSchemeSeed: Colors.green),
    home: const Pilot(),
  ));
}

class Pilot extends StatefulWidget {
  const Pilot({super.key});
  @override
  State<Pilot> createState() => _PilotState();
}

class _PilotState extends State<Pilot> {
  final db = Supabase.instance.client;
  final email = TextEditingController();
  final password = TextEditingController();
  final customer = TextEditingController();
  final project = TextEditingController();
  String? staff;
  String message = '';
  bool busy = false;
  List<Map<String, dynamic>> rows = [];

  @override
  void initState() {
    super.initState();
    if (db.auth.currentUser != null) run(refresh);
  }

  @override
  void dispose() {
    for (final c in [email, password, customer, project]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() { busy = true; message = ''; });
    try {
      await action();
    } on AuthException {
      message = '계정 정보 또는 세션을 확인하세요.';
    } catch (_) {
      message = '작업 결과를 확인하지 못했습니다. 다시 저장하기 전에 새로고침해 주세요.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refresh() async {
    staff = null;
    rows = [];
    final profile = await db.from('hoho_staff').select('display_name')
        .eq('id', db.auth.currentUser!.id).maybeSingle();
    if (profile == null) {
      message = '관리자의 직원 등록 또는 활성화가 필요합니다.';
      return;
    }
    staff = profile['display_name'] as String;
    rows = await db.from('hoho_receptions')
        .select('customer_name,project,created_at')
        .order('created_at', ascending: false).limit(25);
  }

  Future<void> login() async {
    final secret = password.text;
    password.clear();
    await db.auth.signInWithPassword(email: email.text.trim(), password: secret);
    await refresh();
  }

  Future<void> save() async {
    if (customer.text.trim().isEmpty) {
      message = '고객명을 입력하세요.';
      return;
    }
    await db.from('hoho_receptions').insert({
      'customer_name': customer.text.trim(), 'project': project.text.trim(),
    });
    if (!mounted) return;
    customer.clear();
    project.clear();
    await refresh();
  }

  Widget field(String label, TextEditingController controller) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(controller: controller, enabled: !busy,
      obscureText: controller == password,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = db.auth.currentUser != null;
    return Scaffold(
      appBar: AppBar(title: const Text('호호  /  접수 테스트'), actions: [
        if (signedIn) TextButton(onPressed: busy ? null : () => run(() async {
          staff = null;
          rows = [];
          customer.clear();
          project.clear();
          await db.auth.signOut(scope: SignOutScope.local);
        }), child: const Text('로그아웃')),
      ]),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(padding: const EdgeInsets.all(24), children: [
          if (busy) const LinearProgressIndicator(),
          if (message.isNotEmpty) Text(message, style: const TextStyle(color: Colors.deepOrange)),
          if (!signedIn) ...[
            field('직원 이메일', email), field('비밀번호', password),
            FilledButton(onPressed: busy ? null : () => run(login), child: const Text('로그인')),
          ] else ...[
            Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: busy ? null : () => run(refresh), child: const Text('새로고침'))),
            if (staff != null) ...[
              Text('$staff 님 · 테스트 데이터만 입력하세요.'),
              const SizedBox(height: 16),
              field('고객명', customer), field('프로젝트명', project),
              FilledButton(onPressed: busy ? null : () => run(save), child: const Text('접수 등록')),
              const Divider(height: 40),
              const Text('최근 접수 25건'),
              if (rows.isEmpty) const Text('등록된 접수가 없습니다.'),
              for (final row in rows) ListTile(
                title: Text(row['customer_name'] as String),
                subtitle: Text(row['project'] as String),
                trailing: Text(DateTime.parse(row['created_at'] as String)
                    .toLocal().toString().substring(0, 16))),
            ],
          ],
        ]))),
    );
  }
}
