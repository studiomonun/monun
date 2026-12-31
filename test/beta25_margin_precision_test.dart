import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/gap_marks.dart';
import 'package:jeongganbo_studio/design_handles.dart';

const symbol = Ornament(
    id: 'test-mark', name: '기호', text: '∧', scale: .85);

void main() {
  test('breaths occupy distinct musical boundaries, including nested leaves', () {
    final score = JeongganScore.empty(rows: 2, columns: 2);
    score.cells[0][0].setParts(3, depth: 0);
    score.cells[0][0].at([1]).setParts(3, depth: 1);
    final first = score.breathAfter(0, 0, [0])!;
    final nested = score.breathAfter(0, 0, [1, 0])!;
    final last = score.breathAfter(0, 0, [2])!;
    expect(first.end, closeTo(1 / 3, 1e-10));
    expect(nested.end, closeTo(4 / 9, 1e-10));
    expect(last.end, 1);
    expect(first.intersects(nested), isFalse);
    expect(first.intersects(last), isFalse);
    final legacy = GapMark(1, 0, last.symbol);
    expect(last.intersects(legacy), isTrue);
    score.gapMarks.addAll([first, nested, legacy]);
    expect(score.breathAfter(1, 0, []), isNull);
    score.cells[1][0].setParts(3, depth: 0);
    expect(score.breathAfter(1, 0, [0])!.end, closeTo(4 / 3, 1e-10));
    expect(score.breathAfter(1, 0, [2]), isNull);
    final restored = JeongganScore.fromJson(jsonDecode(jsonEncode(score.toJson())));
    expect(restored.gapMarks.map((m) => m.toJson()),
        score.gapMarks.map((m) => m.toJson()));
    expect(() => GapMark.readList([
      ...score.gapMarks.map((m) => m.toJson()), last.toJson()
    ], 2, 2), throwsFormatException);
  });

  test('three subbeats in ONE jeonggan have disjoint, persistent margins', () {
    final score = JeongganScore.empty(rows: 4, columns: 2);
    score.cells[0][0].setParts(3, depth: 0);
    for (final position in [1 / 6, .5, 5 / 6]) {
      score.gapMarks.add(score.gapSlotAt(1, position, symbol));
    }
    expect(score.gapMarks.map((m) => m.row), [0, 0, 0]);
    expect(score.gapMarks[0].intersects(score.gapMarks[1]), isFalse);
    expect(score.gapMarks[1].intersects(score.gapMarks[2]), isFalse);
    expect(score.gapMarks[1].start, closeTo(1 / 3, 1e-10));
    expect(score.gapMarks[1].end, closeTo(2 / 3, 1e-10));
    final restored = JeongganScore.fromJson(
        jsonDecode(jsonEncode(score.toJson())));
    expect(restored.gapMarks.map((m) => m.toJson()),
        score.gapMarks.map((m) => m.toJson()));
    final overlap = score.gapMarks.first.copyWith();
    expect(() => GapMark.readList([
      ...score.gapMarks.map((m) => m.toJson()), overlap.toJson()
    ], 4, 2), throwsFormatException);
  });

  test('nested subbeats, leading margins and mixed meter have exact slots', () {
    final score = JeongganScore.empty(rows: 4, columns: 2);
    score.style.meters[0] = [3];
    score.cells[0][0].setParts(3, depth: 0);
    score.cells[0][0].at([1]).setParts(3, depth: 1);
    expect(score.gapRowCount(0), 3);
    expect(score.gapRowCount(-1), 3);
    final m = score.gapSlotAt(0, .5, symbol);
    expect(m.start, closeTo(4 / 9, 1e-10));
    expect(m.end, closeTo(5 / 9, 1e-10));
    expect(score.gapSlotAt(0, m.end, symbol).start,
        closeTo(m.end, 1e-10));
    expect(score.gapSlotAt(0, 3, symbol).row, 2);
  });

  test('old whole-row marks and partial wave lengths remain compatible', () {
    final old = const GapMark(1, 1, waveSymbol, span: 2);
    expect(old.toJson().containsKey('startOffset'), isFalse);
    final restored = GapMark.readList([old.toJson()], 4, 2).single;
    expect(restored.start, 1);
    expect(restored.end, 3);
    final wave = GapMark.interval(1, 1 / 3, 4 / 3, waveSymbol);
    expect(wave.span, 2);
    expect(wave.duration, closeTo(1, 1e-10));
    expect(GapMark.readList([wave.toJson()], 4, 2).single.end,
        closeTo(4 / 3, 1e-10));
    expect(() => GapMark.readList([
      {...wave.toJson(), 'endOffset': -1}
    ], 4, 2), throwsFormatException);
  });

  test('ornament size may vary from 20 to 240 percent, nested notes +30%', () {
    for (final scale in [Ornament.minScale, Ornament.maxScale]) {
      expect(Ornament.fromJson(symbol.copyWith(scale: scale).toJson()).scale,
          scale);
    }
    expect(() => Ornament.fromJson(symbol.copyWith(scale: 2.41).toJson()),
        throwsFormatException);
    expect(noteGlyphPointSize(0), closeTo(15.3, 1e-10));
    expect(noteGlyphPointSize(1), 42.5);
    expect(noteGlyphPointSize(2), closeTo(55.25, 1e-10));
  });

  test('free and proportional corner drags retain their opposite anchor', () {
    final score = JeongganScore.empty();
    const rect = Rect.fromLTWH(.2, .2, .4, .4);
    const page = Size(500, 700);
    final free = resizeFrame(score, -1, rect, const Offset(.1, .04),
        page, Grip.se, proportional: false, snap: false).rect;
    expect(free.topLeft, rect.topLeft);
    expect(free.width, closeTo(.5, 1e-10));
    expect(free.height, closeTo(.44, 1e-10));
    final locked = resizeFrame(score, -1, rect, const Offset(.1, .04),
        page, Grip.se, proportional: true, snap: false).rect;
    expect(locked.topLeft, rect.topLeft);
    expect(locked.width / locked.height, closeTo(1, 1e-10));
  });

  testWidgets('three margin glyphs render in separate vertical leaf bands', (t) async {
    final score = JeongganScore.empty(rows: 1, columns: 1);
    score.cells[0][0].setParts(3, depth: 0);
    for (final y in [.1, .5, .9]) {
      score.gapMarks.add(score.gapSlotAt(1, y, symbol));
    }
    await t.pumpWidget(MaterialApp(home: Center(child: SizedBox(
        width: 60, height: 120,
        child: GapLayer(score: score,
            lanes: const {1: Rect.fromLTWH(0, 0, 60, 120)})))));
    final rects = [
      for (var i = 0; i < 3; i++)
        t.getRect(find.byKey(ValueKey('gap-mark-$i')))
    ];
    expect(rects[0].height, closeTo(40, .001));
    expect(rects[1].top, closeTo(rects[0].bottom, .001));
    expect(rects[2].top, closeTo(rects[1].bottom, .001));
  });
}
