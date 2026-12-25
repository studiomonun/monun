import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'entry_test.dart' show setup, by;
import 'package:jeongganbo_studio/sheet.dart';

void main() {
  testWidgets('separate tools and put janggu alone or next to pitch',
      (t) async {
    final score = await setup(t);
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    final labels = ['정간 설정', '음정', '장단', '시김새', '악상기호'];
    for (final s in labels) {
      expect(find.text(s), findsWidgets);
    }
    for (int i = 0; i < 4; i++) {
      expect(t.getTopLeft(find.text(labels[i]).first).dy,
          lessThan(t.getTopLeft(find.text(labels[i + 1]).first).dy));
    }
    final root = score.cells.first.first;
    Future<void> tapKey(String k) async {
      await t.ensureVisible(by(k));
      await t.pumpAndSettle();
      await t.tap(by(k));
      await t.pumpAndSettle();
    }

    await tapKey('symbol-tteoi_e011');
    expect(root.children.first.text, '\ue011');
    await tapKey('note-黃');
    await tapKey('symbol-tteoi_e013');
    expect(root.children.first.text, '黃');
    expect(root.children.first.ornaments.single.text, '\ue013');
    await t.ensureVisible(by('ornament-search'));
    await t.enterText(by('ornament-search'), '니레');
    await t.pumpAndSettle();
    expect(by('symbol-tteoi_e088'), findsOneWidget);
    expect(
        t.widget<TextField>(by('expression-search')).controller!.text, isEmpty);
  });
  for (final design in [true, false]) {
    testWidgets('drag right rule with bounds and undo design=$design',
        (t) async {
      await setup(t, design: design);
      final rule = by('right-rule');
      final original = t.getRect(rule);
      final band = t.getRect(by('leading-band'));
      expect(original.top, closeTo(t.getRect(by('upper-band')).bottom, .01));
      expect(original.bottom, closeTo(t.getRect(by('lower-band')).top, .01));
      await t.dragFrom(
          original.topCenter + const Offset(0, 30), const Offset(-65, 3));
      await t.pumpAndSettle();
      final moved = t.getRect(rule);
      expect(moved.center.dx, lessThan(original.center.dx));
      expect(moved.center.dx, greaterThan(band.left));
      expect(moved.top, original.top);
      expect(moved.bottom, original.bottom);
      final style =
          t.widget<ScoreSheet>(find.byType(ScoreSheet).first).score.style;
      expect(style.clone().rulePosition, style.rulePosition);
      await t.tap(find.byTooltip(design ? '설계 실행 취소' : '실행 취소'));
      await t.pumpAndSettle();
      expect(t.getRect(rule).center.dx, closeTo(original.center.dx, .01));
    });
  }
  testWidgets('Drag margin handles and keep rule inside score body', (t) async {
    await setup(t, design: true);
    for (final item in [
      ('top', 'upper-band', const Offset(0, 50)),
      ('bottom', 'lower-band', const Offset(0, -42)),
      ('leading', 'leading-band', const Offset(-40, 0))
    ]) {
      final before = t.getSize(by(item.$2));
      await t.drag(by('margin-${item.$1}'), item.$3);
      await t.pumpAndSettle();
      final after = t.getSize(by(item.$2));
      expect(
          item.$1 == 'leading'
              ? after.width - before.width
              : after.height - before.height,
          greaterThan(25));
      final rule = t.getRect(by('right-rule'));
      expect(rule.top, closeTo(t.getRect(by('upper-band')).bottom, .01));
      expect(rule.bottom, closeTo(t.getRect(by('lower-band')).top, .01));
    }
    await t.tap(find.byTooltip('설계 실행 취소'));
    await t.pumpAndSettle();
    expect(t.widget<ScoreSheet>(find.byType(ScoreSheet)).score.style.leading,
        closeTo(.6, .001));
  });
  testWidgets('Draw and move a caption over the score', (t) async {
    await setup(t, design: true);
    await t.tap(find.text('위치와 크기를 지정해 텍스트 입력'));
    await t.pumpAndSettle();
    final center = t.getCenter(by('pick-caption'));
    await t.dragFrom(center, const Offset(130, 65));
    await t.pumpAndSettle();
    await t.enterText(by('design-text'), '가사');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    final rect = t.getRect(by('area-0'));
    expect(rect.width, closeTo(130, 1));
    expect(rect.height, closeTo(65, 1));
    expect((rect.topLeft - center).distance, lessThan(1));
    await t.drag(by('area-0'), const Offset(-100, -80));
    await t.pumpAndSettle();
    expect(t.getCenter(by('area-0')).dx, lessThan(rect.center.dx - 80));
  });
}
