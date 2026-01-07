// lib/widget/ui/ui_card.dart
// ===================================================================
// UiCard (화이트 배경 + 라운드 + 보더 + 소프트 섀도우)
// ✅ 수정1차: 모든 화면의 기본 카드 컨테이너 통일
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

class UiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final bool shadow;
  final double radius;

  const UiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(UiTokens.p20),
    this.margin,
    this.shadow = false,
    this.radius = UiTokens.r16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: UiTokens.surface,
        border: UiTokens.border1(),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow ? UiTokens.shadowSoft() : null,
      ),
      padding: padding,
      child: child,
    );
  }
}
