import 'package:flutter/material.dart';

const _body = TextStyle(fontFamily: 'Pretendard', fontSize: 13, height: 1.45, color: Color(0xFF202826), letterSpacing: -0.15);
const _caption = TextStyle(fontFamily: 'Pretendard', fontSize: 12, height: 1.4, color: Color(0xFF66736F), letterSpacing: -0.15);
const _label = TextStyle(
    fontFamily: 'Pretendard', fontSize: 14, height: 1.4, fontWeight: FontWeight.w500, letterSpacing: -0.15);
const erpTypography = TextTheme(
  bodyLarge: _body,
  bodyMedium: _body,
  bodySmall: _caption,
  labelLarge: _label,
  labelMedium: _body,
  labelSmall: _caption,
  titleSmall: _label,
  titleMedium: TextStyle(fontFamily: 'Pretendard', fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
  titleLarge: TextStyle(fontFamily: 'Pretendard', fontSize: 18, fontWeight: FontWeight.w600, height: 1.35),
);
