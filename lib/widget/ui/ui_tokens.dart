// lib/widget/ui/ui_tokens.dart
// ===================================================================
// UI Tokens (공통 디자인 토큰)
// ✅ 수정1차: 색/간격/라운드/테두리/타이포 통일용
// ===================================================================

import 'package:flutter/material.dart';

class UiTokens {
  // Color
  static const Color bg = Color(0xFFF6F7FB);
  static const Color surface = Colors.white;
  static const Color line = Color(0xFFE5E7EB);
  static const Color text = Color(0xFF111827);
  static const Color subText = Color(0xFF6B7280);
  static const Color disabled = Color(0xFF9CA3AF);

  // Accent (필요시 프로젝트 컬러로 변경)
  static const Color primary = Color(0xFF4F46E5); // indigo-ish
  static const Color danger = Color(0xFFDC2626);

  // Radius
  static const double r12 = 12.0;
  static const double r16 = 16.0;

  // Spacing
  static const double p8 = 8.0;
  static const double p12 = 12.0;
  static const double p16 = 16.0;
  static const double p20 = 20.0;
  static const double p24 = 24.0;

  // Border
  static Border border1() => Border.all(color: line, width: 1);

  // Shadow (웹 화이트 카드 톤)
  static List<BoxShadow> shadowSoft() => [
    const BoxShadow(
      blurRadius: 16,
      spreadRadius: 0,
      offset: Offset(0, 6),
      color: Color(0x14000000),
    ),
  ];

  // Typography
  static TextStyle h1() => const TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: text,
  );

  static TextStyle h2() => const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: text,
  );

  static TextStyle body() => const TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: text,
  );

  static TextStyle caption() => const TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: subText,
  );
}
