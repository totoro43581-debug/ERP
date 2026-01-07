import 'package:flutter/material.dart';
import 'overlay_registry.dart';

/// =====================================================================
/// AnchoredPopover
/// - GlobalKey(앵커)의 위치 기준으로 OverlayEntry를 띄우는 공통 팝오버
/// - 바깥 클릭 시 자동 닫힘
/// - 화면 밖으로 넘치지 않도록 위치 보정
/// =====================================================================
class AnchoredPopoverController {
  OverlayEntry? _entry;

  bool get isOpen => _entry != null;

  void close() {
    _entry?.remove();
    _entry = null;
    OverlayRegistry.unregister(close);
  }

  Rect _anchorRect(GlobalKey key) {
    final box = key.currentContext!.findRenderObject() as RenderBox;
    final offset = box.localToGlobal(Offset.zero);
    return offset & box.size;
  }

  void show({
    required BuildContext context,
    required GlobalKey anchorKey,
    required double width,
    double? height,
    required Widget child,
  }) {
    // 다른 오버레이 전부 닫고 시작
    OverlayRegistry.closeAll();
    close();

    final anchor = _anchorRect(anchorKey);

    final media = MediaQuery.of(context);
    final viewW = media.size.width;
    final viewH = media.size.height;

    const margin = 12.0;
    final desiredH = (height ?? 480).toDouble();

    final belowTop = anchor.bottom + 6;
    final spaceBelow = viewH - belowTop - margin;
    final spaceAbove = anchor.top - margin;

    double top;
    if (spaceBelow >= desiredH) {
      top = belowTop;
    } else if (spaceAbove >= desiredH) {
      top = anchor.top - 6 - desiredH;
    } else {
      top = (viewH - desiredH) / 2;
    }

    final left = (anchor.left + width + 8 > viewW)
        ? (viewW - width - margin)
        : anchor.left;

    final maxH = desiredH.clamp(280.0, viewH - margin * 2);

    _entry = OverlayEntry(
      builder: (_) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: close,
                child: const SizedBox.shrink(),
              ),
            ),
            Positioned(
              left: left.clamp(margin, viewW - width - margin),
              top: top.clamp(margin, viewH - margin),
              child: Material(
                elevation: 12,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE6E6EA)),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: width,
                    maxWidth: width,
                    minHeight: maxH,
                    maxHeight: maxH,
                  ),
                  child: SingleChildScrollView(child: child),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_entry!);
    OverlayRegistry.register(close);
  }
}
