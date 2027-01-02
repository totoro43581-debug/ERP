// lib/widget/ui/ui_text_field.dart
// ===================================================================
// UiTextField (폼 입력 공통)
// ✅ 수정1차: 높이/라벨/보더/포커스 톤 통일
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

class UiTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final int? maxLines;
  final Widget? suffix;

  const UiTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.readOnly = false,
    this.onTap,
    this.keyboardType,
    this.maxLines = 1,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: UiTokens.caption()),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(UiTokens.controlRadius),
              borderSide: const BorderSide(color: UiTokens.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(UiTokens.controlRadius),
              borderSide: const BorderSide(color: UiTokens.primary, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}
