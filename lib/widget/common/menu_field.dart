import 'package:flutter/material.dart';
import '../overlay/overlay_registry.dart';

/// =====================================================================
/// MenuField<T>
/// - 시간/분 선택, 간단 선택 메뉴를 "오버레이 드롭다운"으로 공통화
/// - 기존 reception_register_screen_web.dart의 _MenuField/_DropdownOverlayRegistry 대체
///
/// ✅ 수정1차
/// - _open()에서 OverlayRegistry.closeAll() 호출 금지
///   (부모 팝오버까지 같이 닫히는 문제 해결)
/// - 대신 자기 메뉴만 닫고(_close) 다시 오픈
/// =====================================================================
class MenuField<T> extends StatefulWidget {
  final String label;
  final T value;
  final List<T> items;
  final String Function(T) toText;
  final ValueChanged<T> onSelected;

  const MenuField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.toText,
    required this.onSelected,
  });

  @override
  State<MenuField<T>> createState() => _MenuFieldState<T>();
}

class _MenuFieldState<T> extends State<MenuField<T>> {
  OverlayEntry? _entry;

  void _close() {
    _entry?.remove();
    _entry = null;
    OverlayRegistry.unregister(_close);
  }

  void _open() {
    // ✅ 수정1차(핵심)
    // OverlayRegistry.closeAll();  // ❌ 이거 호출하면 부모 팝오버도 같이 닫힘
    _close(); // ✅ 자기 메뉴만 닫고 다시 열기

    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;

    final fieldOffset = box.localToGlobal(Offset.zero);
    final fieldSize = box.size;

    final media = MediaQuery.of(context);
    final viewW = media.size.width;
    final viewH = media.size.height;

    const menuMinWidth = 160.0;
    const menuMaxHeight = 320.0;
    const itemHeight = 40.0;

    final menuWidth = fieldSize.width.clamp(menuMinWidth, viewW - 24);
    final desiredHeight =
    (widget.items.length * itemHeight).clamp(itemHeight, menuMaxHeight);

    final spaceBelow = viewH - (fieldOffset.dy + fieldSize.height) - 12;
    final openBelow = spaceBelow >= desiredHeight;

    final left = fieldOffset.dx.clamp(12.0, viewW - menuWidth - 12.0);
    final top = openBelow
        ? (fieldOffset.dy + fieldSize.height)
        : (fieldOffset.dy - desiredHeight);

    _entry = OverlayEntry(
      builder: (_) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: const SizedBox.shrink(),
              ),
            ),
            Positioned(
              left: left,
              top: top.clamp(12.0, viewH - desiredHeight - 12.0),
              width: menuWidth,
              height: desiredHeight,
              child: Material(
                elevation: 10,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: Color(0xFFE6E6EA)),
                ),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemExtent: itemHeight,
                  itemCount: widget.items.length,
                  itemBuilder: (_, i) {
                    final v = widget.items[i];
                    final text = widget.toText(v);
                    final selected = v == widget.value;
                    return InkWell(
                      onTap: () {
                        widget.onSelected(v);
                        _close();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(child: Text(text)),
                            if (selected) const Icon(Icons.check, size: 18),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context, rootOverlay: true)!.insert(_entry!);
    OverlayRegistry.register(_close);
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _open,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: const InputDecoration(
          isDense: true,
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ).copyWith(labelText: widget.label),
        child: Row(
          children: [
            Expanded(child: Text(widget.toText(widget.value))),
            const Icon(Icons.expand_more, size: 20),
          ],
        ),
      ),
    );
  }
}
