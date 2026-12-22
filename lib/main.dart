import 'core/erp_typography.dart';
import 'widget/backspace_region.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, User;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoho/service/erp_store.dart';

import 'service/auth/auth_service.dart';
import 'screen/login/login_screen_web.dart';
import 'screen/home/home_screen_web.dart';
import 'screen/reception/reception_register_screen_web.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lwijgjpusgifmxnbmzqf.supabase.co',
  );
  const key = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_hDi4ckhRkGB3wYocCg6NNQ_hwHaP1mm',
  );
  await Supabase.initialize(url:url,publishableKey:key);
  debugPrint('HOHO ERP | Supabase | ${Uri.parse(url).host}');
  ErpStore.instance.listen();
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Text(
            '❌ Flutter ErrorWidget\n\n'
                '${details.exceptionAsString()}\n\n'
                '${details.stack ?? ''}',
            style: const TextStyle(fontSize: 12, color: Colors.black),
          ),
        ),
      ),
    );
  };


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
        scaffoldBackgroundColor: Colors.white,
        elevatedButtonTheme: ElevatedButtonThemeData(style:ElevatedButton.styleFrom(foregroundColor:Colors.white,backgroundColor:const Color(0xFF285B51))),
        fontFamily: 'Pretendard',
        textTheme: erpTypography,

        // ============================================================
        // 수정1차(누적): 팝업/다이얼로그 배경을 항상 White로 고정(에러 없는 안전 버전)
        // ============================================================
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF285B51),
          brightness: Brightness.light,
        ).copyWith(
          secondary: const Color(0xFF285B51), error: const Color(0xFFB42318), onError: Colors.white, surfaceContainerHighest: const Color(0xFFEAF0EE), surfaceContainerLow:Colors.white, surfaceContainer:Colors.white, surface: Colors.white, surfaceTint: Colors.transparent, primary: const Color(0xFF285B51), onPrimary: Colors.white, primaryContainer: const Color(0xFFEAF0EE), onPrimaryContainer: const Color(0xFF183D37), onSurface: const Color(0xFF202826), outline: const Color(0xFF829994), outlineVariant: const Color(0xFFDDE5E3),
        ),

        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), minimumSize: const Size(0, 32))),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), minimumSize: const Size(0, 32))),
        dialogTheme: const DialogThemeData(
          backgroundColor: Colors.white,
        ),

        popupMenuTheme: const PopupMenuThemeData(
          color: Colors.white,
        ),

        // DropdownMenu(Material3) 계열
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
        '/reception-register': (context) => _registration(context),
      },
    );
  }
}

// ✅ 로그인 여부 확인 위젯
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: AuthService.instance.restore(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreenWeb();
        } else {
          return const RouteRestorer(); // ✅ 로그인 상태면 복원 시도
        }
      },
    );
  }
}

// ✅ 마지막 경로 복원 위젯
class RouteRestorer extends StatefulWidget {
  const RouteRestorer({super.key});

  @override
  State<RouteRestorer> createState() => _RouteRestorerState();
}

class _RouteRestorerState extends State<RouteRestorer> {
  Widget? _screen;

  @override
  void initState() {
    super.initState();
    _restoreLastRoute();
  }

  Future<void> _restoreLastRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final route = prefs.getString('last_route') ?? '/home';

    setState(() {
      switch (route) {
        case '/home':
          _screen = const HomeScreenWeb();
          break;
        case '/reception-register':
          _screen = _registration(context);
          break;
        default:
          _screen = const HomeScreenWeb(); // fallback
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _screen ??
        const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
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
    // 🔴 push가 발생하면 무조건 콘솔에 출력 (원인 파일 찾기용)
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

Widget _registration(BuildContext context) {
  void home() => Navigator.of(context).pushReplacementNamed('/home');
  return BackspaceRegion(
    confirm: true,
    onBack: home,
    child: ReceptionRegisterScreenWeb(onCancel: home),
  );
}
