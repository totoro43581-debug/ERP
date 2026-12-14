import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screen/login/login_screen_web.dart';
import 'screen/home/home_screen_web.dart';
import 'screen/reception/reception_register_screen_web.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Supabase 초기화
  await Supabase.initialize(
    url: 'https://lwijgjpusgifmxnbmzqf.supabase.co',
    publishableKey: 'sb_publishable_hDi4ckhRkGB3wYocCg6NNQ_hwHaP1mm',
  );

  // ignore: avoid_print
  print('SUPABASE_URL = https://lwijgjpusgifmxnbmzqf.supabase.co');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hoho ERP',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Pretendard',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.light,
        ).copyWith(
          surface: Colors.white,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Colors.white,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: Colors.white,
        ),
        dropdownMenuTheme: const DropdownMenuThemeData(
          menuStyle: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(Colors.white),
          ),
        ),
      ),
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      navigatorObservers: [RouteTrackingObserver()],

      // ✅ 로그인 분기 로직
      home: const AuthGate(),

      // ✅ 명시적인 라우트 등록
      routes: {
        '/home': (context) => const HomeScreenWeb(),
        '/reception-register': (context) => ReceptionRegisterScreenWeb(
          onCancel: () => Navigator.of(context).pushReplacementNamed('/home'),
        ),
      },
    );
  }
}

// ✅ 로그인 여부 확인 위젯
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      return const LoginScreenWeb();
    } else {
      return const HomeScreenWeb();
    }
  }
}

// ✅ 현재 라우트 기억용
class RouteTrackingObserver extends NavigatorObserver {
  void _saveRoute(String? name) async {
    if (name == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_route', name);
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    // ignore: avoid_print
    print('🔴 didPush: ${route.settings.name ?? route}');
    _saveRoute(route.settings.name);
    super.didPush(route, previousRoute);
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    _saveRoute(newRoute?.settings.name);
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    // ignore: avoid_print
    print('🟠 didPop: ${route.settings.name ?? route}');
    super.didPop(route, previousRoute);
  }
}
