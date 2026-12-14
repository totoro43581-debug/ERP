import 'package:hoho/widget/backspace_region.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'package:hoho/screen/register/register_screen_web.dart';
import 'package:hoho/screen/home/home_screen_web.dart';

// ✅ 수정1차: service 분리 적용
import 'package:hoho/service/auth/auth_service.dart';
import 'package:hoho/service/local/email_storage_service.dart';

class LoginScreenWeb extends StatefulWidget {
  const LoginScreenWeb({super.key});

  @override
  State<LoginScreenWeb> createState() => _LoginScreenWebState();
}

class _LoginScreenWebState extends State<LoginScreenWeb> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _rememberEmail = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  // ✅ 수정1차: 컨트롤러 dispose
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ✅ 수정1차: EmailStorageService 사용
  Future<void> _loadSavedEmail() async {
    final saved = await EmailStorageService.instance.getSavedEmail();
    if (saved != null && saved.trim().isNotEmpty) {
      _emailController.text = saved;
      if (mounted) setState(() => _rememberEmail = true);
    }
  }

  Future<void> _login() async {
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      await AuthService.instance.signInWithEmail(
        email: email,
        password: password,
        useLocalPersistence: true, // 웹 권장
      );

      await EmailStorageService.instance.setRememberedEmail(
        remember: _rememberEmail,
        email: email,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$email 로그인 성공')),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreenWeb()),
      );
    } on AuthException catch (e) {
      final msg = AuthService.instance.mapLoginError(e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('로그인 오류: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Center(
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(32.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6.0),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10.0,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('로그인해 주세요.', style: TextStyle(fontSize: 16.0)),
              const SizedBox(height: 24.0),

              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: '아이디 또는 이메일',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16.0),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '비밀번호',
                  prefixIcon: Icon(Icons.lock),
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) {
                  if (!_isLoading) _login();
                },
              ),
              const SizedBox(height: 16.0),

              Row(
                children: [
                  Checkbox(
                    value: _rememberEmail,
                    onChanged: (value) {
                      setState(() => _rememberEmail = value ?? false);
                    },
                  ),
                  const Text('이메일 저장'),
                  const Spacer(),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF000000),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 12.0),
                    ),
                    onPressed: _isLoading ? null : _login,
                    child: Text(_isLoading ? '처리중...' : '로그인'),
                  ),
                ],
              ),
              const SizedBox(height: 12.0),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (ctx) => BackspaceRegion(confirm:true,onBack:()=>Navigator.of(ctx).maybePop(),child:const RegisterScreenWeb())),
                  );
                },
                child: const Text(
                  '회원이 아니시면 회원가입해주세요.',
                  style: TextStyle(fontSize: 13.0, color: Colors.black54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
