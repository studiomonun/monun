import 'desktop_keys.dart';
import 'help.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

mixin Commands<W extends StatefulWidget> on State<W> {
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_dispatch);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_dispatch);
    super.dispose();
  }

  bool get pageHelp => false;
  bool command(LogicalKeyboardKey key, bool shift, bool typing);
  KeyEventResult _dispatch(KeyEvent event) {
    if (!mounted ||
        event is! KeyDownEvent ||
        ModalRoute.of(context)?.isCurrent != true)
      return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final primary = DesktopKeys.primary(keys);
    final plain =
        !keys.isMetaPressed && !keys.isControlPressed && !keys.isAltPressed;
    if (pageHelp &&
        !keys.isShiftPressed &&
        ((plain && event.logicalKey == LogicalKeyboardKey.f1) ||
            (primary && event.logicalKey == LogicalKeyboardKey.slash))) {
      openHelp(context);
      return KeyEventResult.handled;
    }
    if (!primary) return KeyEventResult.ignored;
    final f = FocusManager.instance.primaryFocus?.context;
    final typing = f?.widget is EditableText ||
        f?.findAncestorWidgetOfExactType<EditableText>() != null;
    final redo = keys.isControlPressed &&
        !keys.isShiftPressed &&
        event.logicalKey == LogicalKeyboardKey.keyY;
    return command(redo ? LogicalKeyboardKey.keyZ : event.logicalKey,
            redo || keys.isShiftPressed, typing)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }
}

class Changes {
  final before = <VoidCallback>[], after = <VoidCallback>[];
  void remember(VoidCallback restore) {
    before.add(restore);
    if (before.length > 50) before.removeAt(0);
    after.clear();
  }

  void move(bool redo, VoidCallback Function() snapshot) {
    final from = redo ? after : before;
    if (from.isEmpty) return;
    (redo ? before : after).add(snapshot());
    from.removeLast()();
  }
}

class DraftBuilder extends StatefulWidget {
  final StatefulWidgetBuilder builder;
  final VoidCallback Function() snapshot;
  const DraftBuilder(
      {super.key, required this.builder, required this.snapshot});
  @override
  State<DraftBuilder> createState() => _Draft();
}

class _Draft extends State<DraftBuilder> with Commands<DraftBuilder> {
  final history = Changes();
  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (typing || k != LogicalKeyboardKey.keyZ) return false;
    setState(() => history.move(shift, widget.snapshot));
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.builder(
      context,
      (change) => setState(() {
            history.remember(widget.snapshot());
            change();
          }));
}
