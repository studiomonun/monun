import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/designer.dart';

Finder by(String k) => find.byKey(ValueKey(k));
Future<JeongganScore> setup(WidgetTester t, {bool design = false}) async {
  t.view.physicalSize = const Size(1400, 1050);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final s = JeongganScore.empty(rows: 10, columns: 6)
    ..style = PageStyle.blank();
  s.cells.first.first.setParts(3, depth: 0);
  final doc = ScoreDocument(
      id: 'abc', title: '악보', paper: const PaperSpec(), pages: [s]);
  await t.pumpWidget(MaterialApp(
      home: design
          ? SheetDesigner(score: s, paper: doc.paper)
          : EditorScreen(document: doc, onSave: () async {})));
  await t.pumpAndSettle();
  return s;
}

void main() {
  testWidgets('click, preview, enter, split, back and click to commit',
      (t) async {
    final s = await setup(t);
    await t.tap(by('cell-0-0-0'));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(by('pitch-input')).focusNode!.hasFocus, true);
    t.testTextInput.enterText('황종');
    await t.pump();
    expect(
        find.descendant(
            of: by('cell-0-0-0'), matching: find.text('黃', findRichText: true)),
        findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    final root = s.cells.first.first;
    expect(root.children.first.text, '黃');
    t.testTextInput.enterText('태 중');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(root.children[1].children.map((e) => e.text), ['太', '仲']);
    t.testTextInput.enterText('임종');
    await t.tap(by('cell-1-0-'));
    await t.pumpAndSettle();
    expect(root.children[2].text, '林');
    t.testTextInput.enterText('남');
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.pumpAndSettle();
    expect(s.cells[1][0].text, '南');
    expect(t.widget<TextField>(by('pitch-input')).controller!.text, '林');
  });
  testWidgets('bands and number survive reopening', (t) async {
    final s = await setup(t);
    expect(t.getRect(by('leading-band')).left,
        closeTo(t.getRect(by('cell-0-0-0')).right, 1));
    expect(t.getSize(by('lower-band')).height, greaterThan(20));
    expect(t.getSize(by('upper-band')).height, greaterThan(20));
    await t.tap(by('toggle-number'));
    await t.pumpAndSettle();
    expect(by('printed-number'), findsNothing);
    expect(s.style.clone().showNumber, false);
    await t.tap(by('toggle-number'));
    await t.pumpAndSettle();
    expect(by('printed-number'), findsOneWidget);
    final old = s.style.toJson()
      ..remove('bottom')
      ..remove('leading')
      ..remove('showNumber');
    expect(PageStyle.read(old).bottom, 0);
    expect(PageStyle.read(old).leading, 0);
  });
  testWidgets('place vertical text at score center', (t) async {
    await setup(t, design: true);
    await t.tap(find.text('위치와 크기를 지정해 텍스트 입력'));
    await t.pumpAndSettle();
    final center = t.getCenter(by('pick-caption'));
    await t.tapAt(center);
    await t.pumpAndSettle();
    await t.enterText(by('design-text'), '대금');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect((t.getCenter(by('area-0')) - center).distance, lessThan(1));
  });
}
