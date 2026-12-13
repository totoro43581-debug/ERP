// lib/widget/ui/ui_segment.dart
// ===================================================================
// UiSegment (좌측 필터/세그먼트 공통)
// ✅ 수정1차: "무조건 한 줄" + 균등폭 세그 유지 가능
// ===================================================================

import 'package:flutter/material.dart';
import 'ui_tokens.dart';

class UiSegment extends StatelessWidget {
  final List<String> items;
  final int selectedIndex;
  final void Function(int index) onChanged;
  final bool forceSingleLine;

  const UiSegment({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.forceSingleLine = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: UiTokens.surface,
        border: UiTokens.border1(),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: List.generate(items.length, (i) {
          final bool selected = i == selectedIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? UiTokens.primary.withOpacity(0.10) : null,
                ),
                child: Text(
                  items[i],
                  maxLines: forceSingleLine ? 1 : null,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? UiTokens.primary : UiTokens.subText,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
