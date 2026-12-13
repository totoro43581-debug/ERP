// lib/service/auth/register_service.dart
// ===================================================================
// RegisterService
// ✅ 수정1차(정리/확장 A안):
// - Screen(UI)에서 Firebase/Firestore 로직 분리
// - 회원가입(Auth) + users 문서 생성(기본 필드 세팅)
// - 실패 시 Auth 계정 롤백(가능한 범위)
// - createdAt/updatedAt, isActive, role, displayName 동기화
// - (옵션) 이메일 정규화/검증
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegisterService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  RegisterService({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  // ------------------------------------------------------------
  // 이메일 간단 검증 (너무 과하지 않게)
  // ------------------------------------------------------------
  bool isValidEmail(String email) {
    final e = email.trim();
    final reg = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return reg.hasMatch(e);
  }

  String normalizeEmail(String email) => email.trim().toLowerCase();

  // ------------------------------------------------------------
  // ✅ 핵심: 회원가입 + users 문서 생성
  // ------------------------------------------------------------
  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,

    // ✅ 확장 포인트(운영 기본값)
    String role = 'staff', // 예: admin / manager / staff
    bool isActive = true,

    // 지점/색상 등 기본값(필요 시)
    String? branch,
    String? color,
  }) async {
    final n = name.trim();
    final e = normalizeEmail(email);

    if (n.isEmpty) {
      throw ArgumentError('name is empty');
    }
    if (e.isEmpty) {
      throw ArgumentError('email is empty');
    }
    if (!isValidEmail(e)) {
      throw ArgumentError('email is invalid');
    }
    if (password.trim().isEmpty) {
      throw ArgumentError('password is empty');
    }

    UserCredential cred;

    try {
      // 1) Auth 계정 생성
      cred = await _auth.createUserWithEmailAndPassword(
        email: e,
        password: password,
      );

      final user = cred.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-null',
          message: '회원 생성에 실패했습니다.(user==null)',
        );
      }

      // 2) displayName 동기화
      await user.updateDisplayName(n);
      await user.reload();

      // 3) Firestore users 문서 생성 (운영 필드 포함)
      final uid = user.uid;
      final now = FieldValue.serverTimestamp();

      await _db.collection('users').doc(uid).set({
        'name': n, // ✅ 기존 코드와 동일 키 유지
        'email': e,
        'uid': uid,

        // ✅ 운영 기본값
        'role': role,
        'isActive': isActive,

        // (옵션) 지점/색상
        if (branch != null) 'branch': branch,
        if (color != null) 'color': color,

        'createdAt': now,
        'updatedAt': now,
      }, SetOptions(merge: true));

      return cred;
    } catch (e) {
      // 4) 롤백: Auth는 만들어졌는데 Firestore가 실패한 경우 등
      // - cred를 잡을 수 없는 케이스도 있으니 currentUser로 보조
      try {
        final u = _auth.currentUser;
        if (u != null) {
          // users 문서가 일부 생성됐을 수도 있으니 삭제 시도(선택)
          await _db.collection('users').doc(u.uid).delete().catchError((_) {});
          await u.delete();
        }
      } catch (_) {
        // 롤백 실패해도 원 에러를 던짐
      }
      rethrow;
    }
  }
}
