// lib/widget/web_common_button.dart
// ===================================================================
// WebCommonButton
// ✅ 수정1차: pill() 유지 + 버튼 톤/사이즈 소형화(업무용)
// - delete: 빨강/흰글씨
// - register: 초록/흰글씨
// - edit: 흰/검(테두리)
// - 기본 높이 28, 폰트 12
// ===================================================================

import 'package:flutter/material.dart';

enum WebButtonType { delete, register, edit, neutral }

class WebCommonButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final WebButtonType type;

  final double height;
  final double radius;
  final double minWidth;
  final EdgeInsets padding;

  const WebCommonButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.type = WebButtonType.neutral,
    this.height = 28,
    this.radius = 999,
    this.minWidth = 70,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
  });

  // ✅ 기존 코드 호환: pill 유지
  factory WebCommonButton.pill({
    Key? key,
    required String text,
    required VoidCallback? onPressed,
    WebButtonType type = WebButtonType.neutral,
    double height = 28,
    double radius = 999,
    double minWidth = 70,
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 10),
  }) {
    return WebCommonButton(
      key: key,
      text: text,
      onPressed: onPressed,
      type: type,
      height: height,
      radius: radius,
      minWidth: minWidth,
      padding: padding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;

    Color bg;
    Color fg;
    Color border;

    switch (type) {
      case WebButtonType.delete:
        bg = const Color(0xFFB42318);
        fg = Colors.white;
        border = const Color(0xFFB42318);
        break;
      case WebButtonType.register:
        bg = const Color(0xFF35685F);
        fg = Colors.white;
        border = const Color(0xFF35685F);
        break;
      case WebButtonType.edit:
        bg = Colors.white;
        fg = Colors.black87;
        border = const Color(0xFFDDE5E3);
        break;
      case WebButtonType.neutral:
        bg = const Color(0xFFEAF0EE);
        fg = const Color(0xFF183D37);
        border = const Color(0xFFDDE5E3);
        break;
    }

    if (disabled) {
      bg = const Color(0xFFF5F8F7);
      fg = const Color(0xFF64748B);
      border = const Color(0xFFDDE5E3);
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth),
      child: SizedBox(
        height: height,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: bg,
            foregroundColor: fg,
            padding: padding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: border, width: 1),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
          child: Text(text),
        ),
      ),
    );
  }
}
