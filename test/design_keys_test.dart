import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/designer.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';

void wide(WidgetTester t) {
  t.view.physicalSize = const Size(1400, 1050);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('drag boundaries, resize score, move and mirror title',
      (t) async {
    wide(t);
    PageStyle? result;
    final score = JeongganScore.empty(rows: 20, columns: 8)
      ..style = PageStyle.blank();
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      result = await Navigator.push<PageStyle>(
                          ctx,
                          MaterialPageRoute(
                              builder: (_) => SheetDesigner(
                                  score: score, paper: const PaperSpec())));
                    },
                    child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    Future<void> tap(String k) async {
      await t.tap(find.byKey(ValueKey(k)));
      await t.pumpAndSettle();
    }

    await t.drag(
        find.byKey(const ValueKey('resize-area')), const Offset(-85, -90));
    await t.pumpAndSettle();
    await tap('more-groups');
    await t.drag(find.byKey(const ValueKey('boundary-0')), const Offset(0, 88));
    await t.pumpAndSettle();
    await tap('new-box');
    await t.enterText(find.byKey(const ValueKey('design-text')), '자유곡');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    await t.drag(find.byKey(const ValueKey('area-0')), const Offset(90, 40));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('좌우 대칭 복제'));
    await t.tap(find.text('좌우 대칭 복제'));
    await t.pumpAndSettle();
    await tap('design-apply');
    final s = result!.clone();
    expect(s.width, lessThan(.90));
    expect(s.groups.first, greaterThan(10));
    expect(s.groups.reduce((a, b) => a + b), 20);
    expect(s.boxes.length, 2);
    expect(s.boxes.first.vertical, isTrue);
    expect(s.boxes.first.x, greaterThan(.70));
    expect(
        s.boxes.last.x, closeTo(1 - s.boxes.first.x - s.boxes.first.w, .001));
    expect(score.style.groups, isEmpty);
  });
  testWidgets('navigate nested beats, enter next and cross columns', (t) async {
    wide(t);
    final s = JeongganScore.empty(rows: 2, columns: 2);
    final root = s.cells[0][0]..setParts(3, depth: 0);
    root.children[0].setParts(2, depth: 1);
    final d = ScoreDocument(
        id: 'a', title: 'test', paper: const PaperSpec(), pages: [s]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: d, onSave: () async {})));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cell-0-0-0.0')));
    await t.pumpAndSettle();
    Future<void> key(LogicalKeyboardKey k) async {
      await t.sendKeyEvent(k);
      await t.pumpAndSettle();
    }

    await key(LogicalKeyboardKey
        .escape); // Switch from Korean entry to score shortcuts.
    await key(LogicalKeyboardKey.enter);
    await key(LogicalKeyboardKey.keyR);
    expect(root.children.first.children.last.text, '△');
    await key(LogicalKeyboardKey.arrowUp);
    await key(LogicalKeyboardKey.arrowUp);
    await key(LogicalKeyboardKey.space);
    expect(root.children.first.children.first.text, '－');
    await key(LogicalKeyboardKey.arrowLeft);
    await key(LogicalKeyboardKey.keyR);
    expect(s.cells[0][1].text, '△');
    await key(LogicalKeyboardKey.arrowRight);
    await key(LogicalKeyboardKey.space);
    expect(s.cells[1][0].text, '－');
    final field = find.byKey(const ValueKey('pitch-input'));
    await t.ensureVisible(field);
    await t.enterText(field, '황종');
    await key(LogicalKeyboardKey.arrowLeft);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(s.cells[0][1].text, '黃');
    expect(t.widget<TextField>(field).focusNode!.hasFocus, true);
    t.testTextInput.enterText('남려');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(s.cells[1][1].text, '南');
    await key(LogicalKeyboardKey.escape);
    await key(LogicalKeyboardKey.arrowUp);
    await key(LogicalKeyboardKey.keyR);
    expect(s.cells[0][1].text, '△');
    expect(t.takeException(), isNull);
  });
}
