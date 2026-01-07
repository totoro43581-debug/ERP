// lib/widget/detail/web_detail_widgets.dart
// ===================================================================
// WebDetailWidgets
// ✅ 수정1차: 상세 화면 공통 UI(카드/타이틀/정보행/칩)
// - 상담상세/접수상세/기타 상세 Pane 공통 사용 목적
// ===================================================================

import 'package:flutter/material.dart';

class WebDetailStyle {
  static const double pagePadding = 24.0;
  static const double cardRadius = 16.0;
  static const Color borderColor = Color(0xFFE5E7EB);
}

class WebDetailCard extends StatelessWidget {
  final Widget child;
  const WebDetailCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(WebDetailStyle.cardRadius),
        border: Border.all(color: WebDetailStyle.borderColor),
      ),
      padding: const EdgeInsets.all(20),
      child: child,
    );
  }
}

class WebDetailTitleRow extends StatelessWidget {
  final String title;
  final Widget? right;
  const WebDetailTitleRow({super.key, required this.title, this.right});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const Spacer(),
        if (right != null) right!,
      ],
    );
  }
}

class WebDetailInfoRow extends StatelessWidget {
  final String label;
  final String value;
  const WebDetailInfoRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final v = value.trim().isEmpty ? '-' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: Color(0xFF6B7280))),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class WebDetailChip extends StatelessWidget {
  final String label;
  final String value;
  const WebDetailChip({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final v = value.trim().isEmpty ? '-' : value;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: WebDetailStyle.borderColor),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(color: Color(0xFF6B7280))),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
