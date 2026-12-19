part of '../../estimate_register_screen_web.dart';

// ===================================================================
// ✅ 수정1차: 휴대폰 자동 하이픈 포맷터 (010-1234-5678 / 011-123-4567 등)
// - digitsOnly와 함께 사용
// ===================================================================
class _PhoneAutoDashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String formatted;
    if (digits.length <= 3) {
      formatted = digits;
    } else if (digits.length <= 7) {
      formatted = '${digits.substring(0, 3)}-${digits.substring(3)}';
    } else if (digits.length <= 11) {
      // 010-1234-5678
      formatted = '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    } else {
      // 너무 길면 11자리까지만
      final cut = digits.substring(0, 11);
      formatted = '${cut.substring(0, 3)}-${cut.substring(3, 7)}-${cut.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
