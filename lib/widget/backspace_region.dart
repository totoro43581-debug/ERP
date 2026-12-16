import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'overlay/overlay_registry.dart';

/// Process plain Backspace before browser navigation, except when editing text.
class BackspaceRegion extends StatefulWidget {
  final Widget child;
  final VoidCallback onBack;
  final bool confirm;
  const BackspaceRegion(
      {super.key,
      required this.child,
      required this.onBack,
      this.confirm = false});
  @override
  State<BackspaceRegion> createState() => _BackspaceRegionState();
}

class _BackspaceRegionState extends State<BackspaceRegion> {
  bool asking = false;
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(handle);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(handle);
    super.dispose();
  }

  KeyEventResult handle(KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (event.logicalKey != LogicalKeyboardKey.backspace ||
        event is KeyUpEvent ||
        keys.isControlPressed ||
        keys.isAltPressed ||
        keys.isMetaPressed ||
        keys.isShiftPressed ||
        !mounted) {
      return KeyEventResult.ignored;
    }
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    final route = ModalRoute.of(context);
    if (route?.isActive != true) return KeyEventResult.ignored;
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (OverlayRegistry.hasOpen) {
      OverlayRegistry.closeAll();
    } else if (!route!.isCurrent) {
      Navigator.of(context).maybePop();
    } else if (!asking) {
      if (widget.confirm) {
        ask();
      } else {
        widget.onBack();
      }
    }
    return KeyEventResult.handled;
  }

  Future<void> ask() async {
    asking = true;
    final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('이전 화면으로 돌아갈까요?'),
              content: const Text('저장하지 않은 내용은 사라집니다.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('계속 작성')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('돌아가기')),
              ],
            ));
    asking = false;
    if (mounted && leave == true) widget.onBack();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
