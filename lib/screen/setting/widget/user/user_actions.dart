part of '../../user_edit_screen_web.dart';

extension _UserActions on _UserEditScreenWebState {
  Future<void> _load() async {
    _updateView(() => _loading = true);
    try {
      // ✅ 수정4차: 현재 로그인 사용자 role 조회 → 관리자 여부 결정
      final current = Supabase.instance.client.auth.currentUser;
      if (current != null) {
        final meSnap =
        await ErpStore.instance.collection('users').doc(current.id).get();
        final me = meSnap.data() ?? {};
        final myRole = (me['role'] ?? me['accountStatus'] ?? '').toString();
        _isAdmin = _isAdminRole(myRole);
      } else {
        _isAdmin = false;
      }

      final snap = await ErpStore.instance.collection('users').doc(widget.userId).get();
      final data = snap.data() ?? {};

      _emailController.text = (data['email'] ?? '').toString();
      _nameController.text = (data['name'] ?? '').toString();
      _phoneController.text = (data['phone'] ?? '').toString();
      _managerColorController.text = (data['managerColor'] ?? '').toString();

      _isActive = (data['isActive'] ?? true) == true;

      _accountStatus = (data['role'] ?? data['accountStatus'] ?? _accountStatus).toString();
      _branchAuth = (data['branchAuth'] ?? _branchAuth).toString();
      _spaceAuth = (data['spaceAuth'] ?? _spaceAuth).toString();
      _team = (data['team'] ?? _team).toString();
      _workType = (data['workType'] ?? _workType).toString();
      _workLogType = (data['workLogType'] ?? _workLogType).toString();
    } catch (_) {
      // 유지
    } finally {
      if (mounted) _updateView(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final managerColor = _normalizeHex(_managerColorController.text);

    try {
      await ErpStore.instance.collection('users').doc(widget.userId).set({
        'email': _emailController.text.trim(),
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'managerColor': managerColor,
        'isActive': _isActive,
        'role': _accountStatus,
        'branchAuth': _branchAuth,
        'spaceAuth': _spaceAuth,
        'team': _team,
        'workType': _workType,
        'workLogType': _workLogType,
        'updatedAt': ErpStore.serverTime,
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('저장되었습니다.')),
      );

      // ✅ 수정1차(핵심): 저장 성공 후 목록으로 자동 복귀
      widget.onBack();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 실패: $e')),
      );
    }
  }


  // ============================================================
  // ✅ 수정3차(유지): 비밀번호 재설정 메일 보내기 (Blaze 없이)
  // ✅ 수정4차: 관리자만 실행 가능(보안)
  // ============================================================
  Future<void> _sendPasswordResetEmail() async {
    if (!_isAdmin) {
      _showSnack('권한이 없습니다.');
      return;
    }

    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnack('이메일이 비어있습니다.');
      return;
    }

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      _showSnack('비밀번호 재설정 메일을 발송했습니다.');
    } on AuthException catch (e) {
      _showSnack('메일 발송 실패: ${e.message}');
    } catch (e) {
      _showSnack('메일 발송 실패: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  // ---------------------------
  // 라디오 UI (기존 구조 유지)
  // ---------------------------
}
