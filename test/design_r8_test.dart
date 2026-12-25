import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/documents_screen.dart';
import 'page_layout_test.dart' show open, design, makeScore, current, tap, size;
import 'entry_test.dart' show by;

void main() {
  testWidgets('R8 reversed title insertion and deletion restore the layout',
      (t) async {
    await open(t, makeScore());
    await design(t);
    for (final role in ['악곡명란', '대곡명란']) {
      await tap(t, 'add-window');
      await tap(t, 'window-$role');
      await t.enterText(by('design-text'), role);
      await t.tap(find.text('확인'));
      await t.pumpAndSettle();
    }
    await tap(t, 'design-apply');
    final s = PageStyle.read(current(t).style.toJson());
    final a = s.boxes.first;
    expect(a.x + a.w, closeTo(s.boxes.last.x, .00001));
    s.removeCaption(1);
    expect(a.x + a.w, closeTo(s.x + s.width, .00001));
    s.removeCaption(0);
    expect(s.outer + s.inner, 0);
  });

  testWidgets('R8 change existing score meter, keep notes and manual lines',
      (t) async {
    final initial = makeScore(beats: 20);
    initial.cells[0][3].text = '黃';
    await open(t, initial);
    await design(t);
    for (final (meter, lines) in [(10, 2), (4, 4), (6, 3)]) {
      await tap(t, 'meter-$meter');
      expect(current(t).rows, meter);
      expect(current(t).columns, lines * 5);
      expect(current(t).style.lines, lines);
    }
    await tap(t, 'lines-2');
    expect(current(t).columns, 10);
    expect(initial.rows, 20);
    await tap(t, 'design-apply');
    expect(current(t).rows, 6);
    expect(current(t).columns, 10);
    expect(current(t).cells[0][3].text, '黃');
    await design(t);
    expect(current(t).style.lines, 2);
    await tap(t, 'lines-0');
    expect(current(t).columns, 15);
  });
  testWidgets('R8 section shortcuts and saved title window', (t) async {
    await open(t, makeScore());
    await design(t);
    await t.tap(find.byTooltip('모두 접기'));
    await t.pumpAndSettle();
    for (final name in [
      '줄 배치',
      '대강',
      '창',
      '장단',
      '텍스트',
      '행간과 여백',
      '크기와 표시',
      '정렬과 보조선'
    ]) {
      expect(by('section-$name'), findsOneWidget);
    }
    expect(by('meter-6'), findsNothing);
    await tap(t, 'jump-창');
    await tap(t, 'add-window');
    await tap(t, 'window-대곡명란');
    await t.enterText(by('design-text'), '연습곡 모음');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    await tap(t, 'design-apply');
    final b = PageStyle.read(current(t).style.toJson()).boxes.single;
    expect(b.role, '대곡명란');
    expect(b.text, '연습곡 모음');
  });
  testWidgets('R8 new document and designer use same meter', (t) async {
    size(t);
    await t.pumpWidget(
        const MaterialApp(home: NewDocumentScreen(folderName: '연습')));
    await t.pumpAndSettle();
    await tap(t, 'new-meter-10');
    expect(current(t).style.lines, 2);
    await tap(t, 'designer');
    await tap(t, 'meter-4');
    await tap(t, 'design-apply');
    expect(current(t).rows, 4);
    expect(current(t).style.lines, 4);
  });
}
