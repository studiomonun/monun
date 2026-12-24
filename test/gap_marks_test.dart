import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'package:jeongganbo_studio/gap_marks.dart';
import 'entry_test.dart' show setup, by;
import 'commands_test.dart' show cmd;

void main() {
  Future<void> tap(WidgetTester t, String key) async {
    await t.ensureVisible(by(key));
    await t.pumpAndSettle();
    await t.tap(by(key));
    await t.pumpAndSettle();
  }

  Offset point(WidgetTester t, int lane, int row) {
    final rect = t.getRect(by('gap-$lane'));
    return Offset(rect.center.dx, rect.top + rect.height * (row + .5) / 10);
  }

  JeongganScore current(WidgetTester t) =>
      t.widget<ScoreSheet>(find.byType(ScoreSheet).first).score;
  test('gap marks serialize with no impact on v3 timing or v1 and v2 loading',
      () {
    final score = JeongganScore.empty()
      ..gapMarks.add(const GapMark(1, 1, waveSymbol, span: 3));
    final restored =
        JeongganScore.fromJson(jsonDecode(jsonEncode(score.toJson())));
    expect(restored.gapMarks.single.span, 3);
    expect(restored.cells[1][0].hasContent, false);
    expect(restored.discardedMarks(3, 8), 1);
    expect(() => restored.resized(3, 8), throwsStateError);
    expect(restored.resized(3, 8, allowDiscard: true).gapMarks, isEmpty);
    expect(restored.resized(6, 8).gapMarks.single.row, 1);
    expect(restored.fitsGaps(restored.style.clone()..gap = 0), isFalse);
    final raw = score.toJson()..remove('gapMarks');
    expect(JeongganScore.fromJson(raw).gapMarks, isEmpty);
    raw['gapMarks'] = [
      score.gapMarks.single.toJson(),
      score.gapMarks.single.toJson()
    ];
    expect(() => JeongganScore.fromJson(raw), throwsFormatException);
    raw['gapMarks'] = [const GapMark(10, 0, waveSymbol).toJson()];
    expect(() => JeongganScore.fromJson(raw), throwsFormatException);
  });
  testWidgets('inline and side yoseong, drag, undo, redo, proof and clear',
      (t) async {
    final s = await setup(t);
    await tap(t, 'note-黃');
    await tap(t, 'fold-시김새');
    await tap(t, 'symbol-tteoi_e0c0');
    final target = s.cells.first.first.children.first;
    expect(target.ornaments.single.name, '요성표');
    await tap(t, 'target-gap');
    await tap(t, 'symbol-tteoi_e0c1');
    expect(by('cancel-gap'), findsOneWidget);
    await t.tapAt(point(t, 1, 0));
    await t.pumpAndSettle();
    expect(by('caption-input'), findsNothing);
    expect(s.gapMarks.single.symbol.name, '겹요성표');
    expect(s.gapMarks.single.lane, 1);
    expect(target.ornaments.length, 1);
    expect(target.text, '黃');
    expect(by('cancel-gap'), findsNothing);
    final first = t.getCenter(by('gap-mark-0'));
    await t.dragFrom(first, point(t, 2, 2) - first);
    await t.pumpAndSettle();
    expect(s.gapMarks.single.row, 2);
    expect(s.gapMarks.single.lane, 2);
    await cmd(t, LogicalKeyboardKey.keyZ);
    expect(current(t).gapMarks.single.row, 0);
    await cmd(t, LogicalKeyboardKey.keyZ, true);
    expect(current(t).gapMarks.single.row, 2);
    await cmd(t, LogicalKeyboardKey.keyP);
    expect(by('gap-mark-0'), findsOneWidget);
    expect(by('gap-1'), findsNothing);
    await t.tap(find.byTooltip('미리보기 닫기'));
    await t.pumpAndSettle();
    await tap(t, 'gap-mark-0');
    await tap(t, 'gap-delete');
    expect(current(t).gapMarks, isEmpty);
    expect(current(t).cells.first.first.children.first.ornaments.single.name,
        '요성표');
  });
  testWidgets(
      'blank text still works, quick picker on split leading band and new page',
      (t) async {
    final s = await setup(t);
    await t.tapAt(point(t, 1, 1));
    await t.pumpAndSettle();
    expect(by('caption-input'), findsOneWidget);
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    await t.tapAt(point(t, -1, 1), buttons: kSecondaryMouseButton);
    await t.pumpAndSettle();
    expect(by('gap-choice-tteoi_e0c0'), findsOneWidget);
    await tap(t, 'gap-apply');
    expect(s.gapMarks.single.lane, -1);
    expect(s.gapMarks.single.symbol.name, '요성표');
    await t.longPressAt(point(t, 0, 1));
    await t.pumpAndSettle();
    await tap(t, 'gap-choice-tteoi_e043');
    await tap(t, 'gap-apply');
    expect(s.gapMarks.last.symbol.name, '퇴성표');
    expect(s.gapMarks.last.lane, 0);
    await tap(t, 'add-page');
    expect(current(t).gapMarks, isEmpty);
    await t.tap(find.byTooltip('이전 페이지'));
    await t.pumpAndSettle();
    expect(current(t).gapMarks.length, 2);
  });
  testWidgets(
      'arm and cancel with Escape, draw continuous wave spanning rows and edit',
      (t) async {
    final s = await setup(t);
    await tap(t, 'fold-시김새');
    await tap(t, 'target-gap');
    await tap(t, 'arm-wave');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(by('cancel-gap'), findsNothing);
    await tap(t, 'arm-wave');
    final start = point(t, 1, 1);
    await t.dragFrom(start, point(t, 1, 3) - start);
    await t.pumpAndSettle();
    expect(s.gapMarks.single.span, 3);
    expect(s.gapMarks.single.row, 1);
    await tap(t, 'gap-mark-0');
    await t.tap(find.byTooltip('한 정간 줄이기'));
    await t.pumpAndSettle();
    await tap(t, 'gap-apply');
    expect(s.gapMarks.single.span, 2);
    await cmd(t, LogicalKeyboardKey.keyZ);
    expect(current(t).gapMarks.single.span, 3);
  });
  testWidgets(
      'compact editor stays still during placement and handles a collision',
      (t) async {
    final s = await setup(t);
    t.view.physicalSize = const Size(800, 600);
    await t.pumpAndSettle();
    final before = point(t, 1, 0);
    await t.tapAt(before, buttons: kSecondaryMouseButton);
    await t.pumpAndSettle();
    await tap(t, 'gap-choice-tteoi_e0c1');
    await tap(t, 'gap-apply');
    expect(s.gapMarks.single.symbol.name, '겹요성표');
    await tap(t, 'fold-시김새');
    await tap(t, 'target-gap');
    await tap(t, 'symbol-tteoi_e0c0');
    expect(point(t, 1, 0), before);
    final second = point(t, 1, 1);
    await t.tapAt(second);
    await t.pumpAndSettle();
    expect(point(t, 1, 0), before);
    expect(s.gapMarks.length, 2);
    await t.dragFrom(second, before - second);
    await t.pumpAndSettle();
    expect(s.gapMarks.last.row, 1);
    expect(find.textContaining('이미 기호가 있는 자리'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
