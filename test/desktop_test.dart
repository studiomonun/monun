import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/design_handles.dart';
import 'package:jeongganbo_studio/desktop_keys.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'entry_test.dart' show setup, by;

Future<void> chord(WidgetTester t, LogicalKeyboardKey key,
    {bool shift = false, bool mac = false}) async {
  final modifier =
      mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
  await t.sendKeyDownEvent(modifier);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(key);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyUpEvent(modifier);
  await t.pumpAndSettle();
}

JeongganScore current(WidgetTester t) =>
    t.widget<ScoreSheet>(find.byType(ScoreSheet).first).score;
void main() {
  final win = TargetPlatformVariant({TargetPlatform.windows, TargetPlatform.linux});
  final desktops =
      TargetPlatformVariant({TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux});
  testWidgets(
      'F1 shows native key labels, platform switch only changes help and search',
      (t) async {
    await setup(t, design: true);
    final mac = DesktopKeys.device == DesktopKeys.mac;
    final native = mac ? '⌘ Z' : 'Ctrl+Z';
    final other = mac ? 'Ctrl+Z' : '⌘ Z';
    await t.sendKeyEvent(LogicalKeyboardKey.f1);
    await t.pumpAndSettle();
    expect(find.text(native), findsOneWidget);
    await t.tap(by(mac ? 'help-windows' : 'help-mac'));
    await t.pumpAndSettle();
    expect(find.text(other), findsOneWidget);
    expect(find.text(native), findsNothing);
    await t.enterText(by('help-search'), mac ? 'ctrl shift z' : 'cmd Shift Z');
    await t.pumpAndSettle();
    expect(find.text('다시 실행'), findsOneWidget);
    expect(find.text('실행 취소'), findsNothing);
    await t.tap(find.byTooltip('닫기'));
    await t.pumpAndSettle();
    await chord(t, LogicalKeyboardKey.slash, mac: mac);
    expect(find.text(native), findsOneWidget);
    expect(find.text(other), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(by('help-search'), findsNothing);
  }, variant: desktops);

  testWidgets('Native undo / redo while entering pitch and after commit',
      (t) async {
    await setup(t);
    final mac = DesktopKeys.device == DesktopKeys.mac;
    await t.tap(by('cell-0-0-0'));
    await t.pumpAndSettle();
    String pitch() => current(t).cells.first.first.children.first.text;
    String entry() => t.widget<TextField>(by('pitch-input')).controller!.text;
    t.testTextInput.enterText('황종');
    await t.pump();
    final redo = mac ? LogicalKeyboardKey.keyZ : LogicalKeyboardKey.keyY;
    await chord(t, LogicalKeyboardKey.keyZ, mac: mac);
    expect(entry(), isEmpty);
    await chord(t, redo, mac: mac, shift: mac);
    expect(entry(), '황종');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(pitch(), '黃');
    await chord(t, LogicalKeyboardKey.keyZ, mac: mac);
    expect(pitch(), isEmpty);
    await chord(t, redo, mac: mac, shift: mac);
    expect(pitch(), '黃');
    await chord(t, LogicalKeyboardKey.keyZ, mac: mac);
    await chord(t, LogicalKeyboardKey.keyZ, mac: mac, shift: true);
    expect(pitch(), '黃');
  }, variant: desktops);
  testWidgets('Windows Ctrl wheel, keypad zoom, reset and page navigation',
      (t) async {
    await setup(t);
    expect(by('right-rule-grip'), findsNothing);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendEventToBinding(PointerScrollEvent(
        position: t.getCenter(by('cell-0-0-0')),
        scrollDelta: const Offset(0, -45)));
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(find.text('110%'), findsOneWidget);
    await chord(t, LogicalKeyboardKey.numpadAdd);
    expect(find.text('120%'), findsOneWidget);
    await chord(t, LogicalKeyboardKey.digit0);
    expect(find.text('100%'), findsOneWidget);
    await chord(t, LogicalKeyboardKey.keyD, mac: true);
    expect(find.text('1 / 1 페이지'), findsOneWidget);
    await chord(t, LogicalKeyboardKey.keyD);
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await t.pumpAndSettle();
    expect(find.text('1 / 2 페이지'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await t.pumpAndSettle();
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    await chord(t, LogicalKeyboardKey.keyP);
    expect(by('proof-1'), findsOneWidget);
    expect(by('right-rule-grip'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await t.pumpAndSettle();
    expect(by('proof-0'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('2 / 2 페이지'), findsOneWidget);
  }, variant: win);

  testWidgets(
      'Hover cursors agree with resize handles and the title separator drags both ways',
      (t) async {
    await setup(t, design: true);
    await t.tap(by('add-song'));
    await t.pumpAndSettle();
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    Future<void> check(String key, MouseCursor expected) async {
      await mouse.moveTo(t.getCenter(by(key)));
      await t.pump();
      expect(t.binding.mouseTracker.debugDeviceActiveCursor(1), expected,
          reason: key);
    }

    await check('resize-left', SystemMouseCursors.resizeLeftRight);
    await check('resize-top', SystemMouseCursors.resizeUpDown);
    await check('resize-ne', SystemMouseCursors.resizeUpRightDownLeft);
    await check('resize-area', SystemMouseCursors.resizeUpLeftDownRight);
    await check('move-score', SystemMouseCursors.move);
    await check('right-rule-grip', SystemMouseCursors.resizeLeftRight);
    await mouse.removePointer();
    await t.pumpAndSettle();
    double x() => t.getCenter(by('right-rule')).dx;
    final start = x();
    await t.drag(by('right-rule-grip'), const Offset(-14, 0));
    await t.pumpAndSettle();
    final left = x();
    expect(left, lessThan(start));
    await t.drag(by('right-rule-grip'), const Offset(16, 0));
    await t.pumpAndSettle();
    expect(x(), greaterThan(left));
    expect(t.getRect(by('upper-band')).right, closeTo(x(), .01));
  }, variant: win);

  testWidgets(
      'Edge drags ignore other axis, Ctrl Y restores, Shift scales score and caption',
      (t) async {
    await setup(t, design: true);
    Rect frame() => t.widget<DesignHandles>(find.byType(DesignHandles)).area;
    final a = frame();
    await t.drag(by('resize-left'), const Offset(60, 40));
    await t.pumpAndSettle();
    final b = frame();
    expect(b.left, greaterThan(a.left));
    expect(b.right, closeTo(a.right, .00001));
    expect(b.height, closeTo(a.height, .00001));
    await chord(t, LogicalKeyboardKey.keyZ);
    expect(frame().left, closeTo(a.left, .00001));
    await chord(t, LogicalKeyboardKey.keyY);
    expect(frame().left, closeTo(b.left, .00001));
    await t.drag(by('resize-top'), const Offset(55, 80));
    await t.pumpAndSettle();
    expect(frame().width, closeTo(b.width, .00001));
    expect(frame().height, lessThan(b.height));
    Future<void> scale() async {
      final start = frame();
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.drag(by('resize-area'), const Offset(-30, -55));
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(frame().width, lessThan(start.width));
      expect(frame().width / frame().height,
          closeTo(start.width / start.height, .00001));
    }

    await scale();
    await t.tap(by('new-box'));
    await t.pumpAndSettle();
    await t.enterText(by('design-text'), '대금');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(t.widget<DesignHandles>(find.byType(DesignHandles)).grid, false);
    await scale();
  }, variant: win);

  testWidgets('Windows caption styling, undo and redo stay in dialog',
      (t) async {
    await setup(t, design: true);
    await t.tap(by('new-box'));
    await t.pumpAndSettle();
    await t.enterText(by('design-text'), '첫 장');
    await t.pumpAndSettle();
    await chord(t, LogicalKeyboardKey.keyU);
    await chord(t, LogicalKeyboardKey.keyI);
    await chord(t, LogicalKeyboardKey.keyZ);
    await chord(t, LogicalKeyboardKey.keyY);
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    final box = current(t).style.boxes.single;
    expect(box.text, '첫 장');
    expect(box.underline, isTrue);
    expect(box.italic, isTrue);
    await chord(t, LogicalKeyboardKey.keyD);
    expect(current(t).style.boxes, hasLength(2));
    await chord(t, LogicalKeyboardKey.keyZ);
    expect(current(t).style.boxes, hasLength(1));
  }, variant: win);

  testWidgets(
      'Mac reports both corner orientations and uses a grab cursor inside',
      (t) async {
    const channel = MethodChannel('jeongganbo/window');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final corners = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'cornerCursor') corners.add(call.arguments as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await setup(t, design: true);
    await t.tap(by('more-groups'));
    await t.pumpAndSettle();
    expect(t.getRect(by('resize-left')).overlaps(t.getRect(by('boundary-0'))),
        false);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    for (final k in ['resize-nw', 'resize-ne', 'move-score']) {
      await mouse.moveTo(t.getCenter(by(k)));
      await t.pump();
    }
    expect(corners, containsAllInOrder(['nwse', 'nesw']));
    expect(t.binding.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.grab);
    await mouse.removePointer();
    await t.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  test('All eight handles preserve anchors, fixed axes and paper bounds', () {
    final score = JeongganScore.empty();
    const start = Rect.fromLTWH(.12, .15, .68, .6);
    for (final g in Grip.values) {
      for (final d in [
        const Offset(-3, 2),
        const Offset(2, -4),
        const Offset(.12, .13),
        const Offset(-.27, -.16)
      ]) {
        for (final snap in [true, false]) {
          for (final preserve in [true, false]) {
            for (final selected in [-1, 0]) {
              final r = resizeFrame(
                      score, selected, start, d, const Size(500, 750), g,
                      proportional: preserve, snap: snap)
                  .rect;
              expect(r.left, greaterThanOrEqualTo(-1e-10));
              expect(r.top, greaterThanOrEqualTo(-1e-10));
              expect(r.right, lessThanOrEqualTo(1 + 1e-10));
              expect(r.bottom, lessThanOrEqualTo(1 + 1e-10));
              if (g.x <= 0) expect(r.right, closeTo(start.right, 1e-9));
              if (g.x >= 0) expect(r.left, closeTo(start.left, 1e-9));
              if (g.y <= 0) expect(r.bottom, closeTo(start.bottom, 1e-9));
              if (g.y >= 0) expect(r.top, closeTo(start.top, 1e-9));
              if (g.corner && preserve)
                expect(r.width / r.height,
                    closeTo(start.width / start.height, 1e-9));
            }
          }
        }
      }
    }
  });
}
