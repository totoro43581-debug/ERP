import 'package:flutter/material.dart';

/// =====================================================================
/// OverlayRegistry
/// - 화면 전체에서 "열려있는 오버레이/드롭다운"을 한 번에 닫기 위한 레지스트리
/// - 여러 화면/위젯에서 공통 사용
/// =====================================================================
class OverlayRegistry {
  static bool get hasOpen => _closers.isNotEmpty;
  static final List<VoidCallback> _closers = [];

  static void register(VoidCallback closer) {
    _closers.add(closer);
  }

  static void unregister(VoidCallback closer) {
    _closers.remove(closer);
  }

  static void closeAll() {
    final list = _closers.reversed.toList();
    _closers.clear();
    for (final c in list) {
      try {
        c();
      } catch (_) {}
    }
  }
}
