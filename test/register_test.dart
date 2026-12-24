import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'entry_test.dart' show setup, by;

void main() {
  test('60 glyphs, aliases and registers', () {
    expect(registers.expand((r) => r).toSet().length, 60);
    for (int r = 0; r < 5; r++) {
      for (int i = 0; i < 12; i++) {
        final g = registers[r][i];
        expect(parseNotes(prefixes[r] + names[i]), [g]);
        expect(parseNotes(prefixes[r] + names[i][0]), [g]);
        expect(parseNotes(g), [g]);
        expect(shiftPitch(g, 1), r == 4 ? null : registers[r + 1][i]);
        expect(shiftPitch(g, -1), r == 0 ? null : registers[r - 1][i]);
      }
    }
    expect(parseNotes('하배황종 하배황 중청태 청협종'), ['㣴', '㣴', '㳲', '浹']);
    expect(parseNotes('중 청태'), ['仲', '汰']);
    expect(parseNotes('청협종배유빈중청대려'), ['浹', '𠐭', '𣴘']);
  });
  testWidgets('octaves change one note, subbeat and whole cell', (t) async {
    final s = await setup(t);
    await t.tap(by('fold-정간 설정'));
    await t.pumpAndSettle();
    final root = s.cells.first.first;
    await t.tap(by('cell-0-0-0'));
    await t.pumpAndSettle();
    t.testTextInput.enterText('황종 청협종');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    root.children[1].text = '△';
    root.children[2].text = '南';
    Future<void> octave(LogicalKeyboardKey k) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await t.sendKeyEvent(k);
      await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await t.pumpAndSettle();
    }

    List<String> notes() => root.timeline().map((e) => e.note.text).toList();
    await t.tap(by('cell-0-0-0.0'));
    await t.pumpAndSettle();
    await octave(LogicalKeyboardKey.arrowUp);
    expect(notes(), ['潢', '浹', '△', '南']);
    await t.tap(find.text('소박'));
    await t.pumpAndSettle();
    await octave(LogicalKeyboardKey.arrowDown);
    expect(notes(), ['黃', '夾', '△', '南']);
    await t.tap(find.text('정간 전체'));
    await t.pumpAndSettle();
    await octave(LogicalKeyboardKey.arrowDown);
    expect(notes(), ['僙', '俠', '△', '㑲']);
  });
  testWidgets('blank sheet opens editor and movement mode drags text',
      (t) async {
    final s = await setup(t);
    await t.tapAt(t.getTopLeft(by('blank-page')) + const Offset(8, 8));
    await t.pumpAndSettle();
    await t.enterText(by('caption-input'), '글');
    await t.tap(find.text('적용'));
    await t.pumpAndSettle();
    await t.tap(find.text('텍스트 이동'));
    await t.pumpAndSettle();
    await t.drag(by('caption-0'), const Offset(45, 10));
    await t.pumpAndSettle();
    expect(s.style.boxes.single.x, greaterThan(0));
    expect(by('caption-input'), findsNothing);
  });
}
