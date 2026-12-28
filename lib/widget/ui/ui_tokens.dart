// lib/widget/ui/ui_tokens.dart
// ===================================================================
// UI Tokens (공통 디자인 토큰)
// ✅ 수정1차: 색/간격/라운드/테두리/타이포 통일용
// ===================================================================

import 'package:flutter/material.dart';

class UiTokens {
  // Color
  static const Color bg = Color(0xFFF6F8F8);
  static const Color surface = Colors.white;
  static const Color line = Color(0xFFDCE5E3);
  static const Color text = Color(0xFF263332);
  static const Color subText = Color(0xFF536865);
  static const Color disabled = Color(0xFF71817F);

  // Accent (필요시 프로젝트 컬러로 변경)
  static const Color primary = Color(0xFF527F7B);
  static const Color selected = Color(0xFFE8F0EF);
  static const Color danger = Color(0xFFB34A4A);

  // Radius
  static const double r12 = 6.0;
  static const double r16 = 6.0;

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
      blurRadius: 4,
      spreadRadius: 0,
      offset: Offset(0, 1),
      color: Color(0x08000000),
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
