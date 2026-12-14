// lib/screen/register/register_screen_web.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'package:hoho/service/auth/register_service.dart';
import 'package:hoho/widget/auth/auth_form_card_web.dart';
import 'package:hoho/widget/auth/auth_text_field_web.dart';
import 'package:hoho/widget/common/snack_utils.dart';

class RegisterScreenWeb extends StatefulWidget {
  const RegisterScreenWeb({super.key});

  @override
  State<RegisterScreenWeb> createState() => _RegisterScreenWebState();
}

class _RegisterScreenWebState extends State<RegisterScreenWeb> {
  // ✅ 수정1차: 입력 컨트롤러 유지(로직만 서비스로 분리)
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // ✅ 수정1차: 서비스 주입
  final RegisterService _service = RegisterService();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      SnackUtils.show(context, '모든 필드를 입력해주세요.');
      return false;
    }

    if (password != confirmPassword) {
      SnackUtils.show(context, '비밀번호가 일치하지 않습니다.');
      return false;
    }

    return true;
  }

  Future<void> _register() async {
    if (!_validate()) return;

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      await _service.register(
        name: name,
        email: email,
        password: password,
      );

      if (!mounted) return;
      SnackUtils.show(context, '가입 신청이 접수되었습니다. 이메일 확인 및 직원 승인 후 로그인하세요.');
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      SnackUtils.show(context, switch (e.code) {
        'user_already_exists' || 'email_exists' => '이미 가입된 이메일입니다. 로그인해 주세요.',
        'weak_password' => '더 안전한 비밀번호를 입력해 주세요.',
        'over_email_send_rate_limit' => '이메일 발송 한도를 초과했습니다. 잠시 후 다시 시도해 주세요.',
        _ => '회원가입 실패: ${e.message}',
      });
    } catch (e) {
      if (!mounted) return;
      SnackUtils.show(context, '오류 발생: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: AuthFormCardWeb(
        title: '회원가입',
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AuthTextFieldWeb(
              controller: _nameController,
              label: '이름',
            ),
            const SizedBox(height: 16),

            AuthTextFieldWeb(
              controller: _emailController,
              label: '이메일',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),

            AuthTextFieldWeb(
              controller: _passwordController,
              label: '비밀번호',
              obscureText: true,
            ),
            const SizedBox(height: 16),

            AuthTextFieldWeb(
              controller: _confirmPasswordController,
              label: '비밀번호 확인',
              obscureText: true,
            ),
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF000000),
                      foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _isLoading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
                  : const Text('회원가입'),
            ),
          ],
        ),
      ),
    );
  }
}
