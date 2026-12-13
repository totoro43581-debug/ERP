// lib/widget/ui/ui_table.dart
// ===================================================================
// UiTableFrame (리스트/테이블 외곽 프레임 통일)
// ✅ 수정1차: 접수/상담 리스트 동일 UI 기반으로 재사용
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

class UiTableFrame extends StatelessWidget {
  final Widget child;
  const UiTableFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: UiTokens.surface,
        border: UiTokens.border1(),
        borderRadius: BorderRadius.circular(UiTokens.r16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(UiTokens.r16),
        child: child,
      ),
    );
  }
}
