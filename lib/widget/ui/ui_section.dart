// lib/widget/ui/ui_section.dart
// ===================================================================
// UiSection / UiSectionHeader
// ✅ 수정1차: 폼/리스트/캘린더 등 섹션 구획 통일
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

class UiSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const UiSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: UiTokens.h2()),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, style: UiTokens.caption()),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class UiSection extends StatelessWidget {
  final UiSectionHeader header;
  final Widget child;
  final EdgeInsets padding;

  const UiSection({
    super.key,
    required this.header,
    required this.child,
    this.padding = const EdgeInsets.all(UiTokens.p20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: UiTokens.surface,
        border: UiTokens.border1(),
        borderRadius: BorderRadius.circular(UiTokens.r16),
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: UiTokens.p16),
          child,
        ],
      ),
    );
  }
}
