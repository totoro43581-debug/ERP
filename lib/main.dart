import 'layout/main_layout.dart';
import 'features/reception/reception_page.dart';
import 'features/reception/reception_repository.dart';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lwijgjpusgifmxnbmzqf.supabase.co',
  );
  const key = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_hDi4ckhRkGB3wYocCg6NNQ_hwHaP1mm',
  );
  if (!url.startsWith('https://') || !key.startsWith('sb_publishable_')) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('ERP 프로젝트 URL과 sb_publishable_ 공개 키를 확인하세요.'),
          ),
        ),
      ),
    );
    return;
  }
  await Supabase.initialize(url: url, publishableKey: key);
  runApp(
    MaterialApp(
      title: 'HOHO ERP | 접수 테스트',
      theme: ThemeData(colorSchemeSeed: Colors.green),
      home: const HohoApp(),
    ),
  );
}

class HohoApp extends StatefulWidget {
  const HohoApp({super.key});
  @override
  State<HohoApp> createState() => _HohoAppState();
}

class _HohoAppState extends State<HohoApp> {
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
    setState(() {
      busy = true;
      message = '';
    });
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
    final profile = await db
        .from('hoho_staff')
        .select('display_name')
        .eq('id', db.auth.currentUser!.id)
        .maybeSingle();
    if (profile == null) {
      message = '관리자의 직원 등록 또는 활성화가 필요합니다.';
      return;
    }
    staff = profile['display_name'] as String;
    rows = await ReceptionRepository(db).recent();
  }

  Future<void> login() async {
    final secret = password.text;
    password.clear();
    await db.auth.signInWithPassword(
      email: email.text.trim(),
      password: secret,
    );
    await refresh();
  }

  Future<void> save() async {
    if (customer.text.trim().isEmpty) {
      message = '고객명을 입력하세요.';
      return;
    }
    await ReceptionRepository(
      db,
    ).add(customer.text.trim(), project.text.trim());
    if (!mounted) return;
    customer.clear();
    project.clear();
    await refresh();
  }

  Widget field(String label, TextEditingController controller) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      enabled: !busy,
      obscureText: controller == password,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = db.auth.currentUser != null;
    if (signedIn && staff != null) {
      return MainLayout(
        name: staff!,
        logout: busy
            ? null
            : () => run(() async {
                staff = null;
                rows = [];
                customer.clear();
                project.clear();
                await db.auth.signOut(scope: SignOutScope.local);
              }),
        reception: (_) => ReceptionPage(
          customer: customer,
          project: project,
          rows: rows,
          message: message,
          save: busy ? null : () => run(save),
          refresh: busy ? null : () => run(refresh),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('호호  /  접수 테스트'),
        actions: [
          if (signedIn)
            TextButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      staff = null;
                      rows = [];
                      customer.clear();
                      project.clear();
                      await db.auth.signOut(scope: SignOutScope.local);
                    }),
              child: const Text('로그아웃'),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (message.isNotEmpty)
                Text(message, style: const TextStyle(color: Colors.deepOrange)),
              if (!signedIn) ...[
                field('직원 이메일', email),
                field('비밀번호', password),
                FilledButton(
                  onPressed: busy ? null : () => run(login),
                  child: const Text('로그인'),
                ),
              ] else ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : () => run(refresh),
                    child: const Text('새로고침'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
