// lib/widget/ui/ui_tokens.dart
// ===================================================================
// UI Tokens (공통 디자인 토큰)
// ✅ 수정1차: 색/간격/라운드/테두리/타이포 통일용
// ===================================================================

import 'package:flutter/material.dart';

class UiTokens {
  // Color
  static const Color bg = Color(0xFFF5F8F7);
  static const Color surface = Colors.white;
  static const Color line = Color(0xFFDDE5E3);
  static const Color text = Color(0xFF202826);
  static const Color subText = Color(0xFF66736F);
  static const Color disabled = Color(0xFF66736F);

  // Accent (필요시 프로젝트 컬러로 변경)
  static const Color primary = Color(0xFF285B51);
  static const Color deep = Color(0xFF183D37);
  static const Color outline = Color(0xFF829994);
  static const Color hover = Color(0xFFF0F5F3);
  static const double controlRadius = 8;
  static const double panelRadius = 12;
  static const Color selected = Color(0xFFEAF0EE);
  static const Color danger = Color(0xFFB42318);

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
