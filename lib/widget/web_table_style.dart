// lib/widget/list/web_table_style.dart
// ===================================================================
// WebTableStyle
// - 수정1차: DataTable 공통 스타일 정리
//   1) headingRowColor
//   2) headingTextStyle   ✅ 추가 (에러 원인 해결)
//   3) dataTextStyle      ✅ 추가 (에러 원인 해결)
// - 모든 리스트(DataTable)에서 동일한 톤/크기 사용
// ===================================================================

import 'package:flutter/material.dart';

class WebTableStyle {
  // ---------------------------------------------------------------
  // 헤더 배경색
  // ---------------------------------------------------------------
  static MaterialStateProperty<Color?> headingRowColor() {
    return MaterialStateProperty.all(const Color(0xFFF3F4F6));
  }

  // ---------------------------------------------------------------
  // 헤더 텍스트 스타일
  // ---------------------------------------------------------------
  static TextStyle headingTextStyle() {
    return const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: Color(0xFF374151),
    );
  }

  // ---------------------------------------------------------------
  // 데이터 텍스트 스타일
  // ---------------------------------------------------------------
  static TextStyle dataTextStyle() {
    return const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: Color(0xFF111827),
    );
  }
}
