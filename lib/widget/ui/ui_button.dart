// lib/widget/ui/ui_button.dart
// ===================================================================
// UiButton (Primary / Secondary / Danger)
// ✅ 수정1차: 버튼 스타일 통일 + disabled 처리
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

enum UiButtonStyle { primary, secondary, danger }

class UiButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final UiButtonStyle style;
  final double height;
  final EdgeInsets padding;

  const UiButton({
    super.key,
    required this.text,
    required this.onTap,
    this.style = UiButtonStyle.primary,
    this.height = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;

    Color bg() {
      if (!enabled) return UiTokens.selected;
      switch (style) {
        case UiButtonStyle.primary:
          return UiTokens.primary;
        case UiButtonStyle.secondary:
          return UiTokens.surface;
        case UiButtonStyle.danger:
          return UiTokens.danger;
      }
    }

    Color fg() {
      if (!enabled) return UiTokens.disabled;
      switch (style) {
        case UiButtonStyle.primary:
          return Colors.white;
        case UiButtonStyle.secondary:
          return UiTokens.text;
        case UiButtonStyle.danger:
          return Colors.white;
      }
    }

    BoxBorder? border() {
      if (style == UiButtonStyle.secondary) {
        return Border.all(color: UiTokens.line, width: 1);
      }
      return null;
    }

    return SizedBox(
      height: height,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UiTokens.controlRadius),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: bg(),
            border: border(),
            borderRadius: BorderRadius.circular(UiTokens.controlRadius),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg(),
            ),
          ),
        ),
      ),
    );
  }
}
