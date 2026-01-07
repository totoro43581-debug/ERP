// lib/service/string_ext.dart
// ===================================================================
// StringExt
// ✅ 수정1차: 빈 문자열 폴백 공통 확장
// ===================================================================

extension StringExt on String {
  String ifEmpty(String other) => trim().isEmpty ? other : this;
}
