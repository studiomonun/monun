import 'dart:convert';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/documents_screen.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/gap_marks.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/score_geometry.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'commands_test.dart' show cmd;
import 'entry_test.dart' show by;

JeongganScore makeScore({int beats = 6, int? lines, int across = 5}) {
  final s = PageStyle.blank()
    ..rightRule = false
    ..automaticLines = lines == null
    ..lines = lines ?? suggestedLines(beats)
    ..groups = [beats ~/ 2, beats - beats ~/ 2];
  return JeongganScore.empty(
      title: '습작', rows: beats, columns: across, layout: s);
}

void size(WidgetTester t, [Size size = const Size(1260, 980)]) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Future<void> open(WidgetTester t, JeongganScore s) async {
  size(t);
  await t.pumpWidget(MaterialApp(
      home: EditorScreen(
          document: ScoreDocument(
              id: 's', title: s.title, paper: const PaperSpec(), pages: [s]),
          onSave: () async {})));
  await t.pumpAndSettle();
}

JeongganScore current(WidgetTester t) =>
    t.widget<ScoreSheet>(find.byType(ScoreSheet).first).score;
Future<void> tap(WidgetTester t, String k) async {
  await t.ensureVisible(by(k));
  await t.pumpAndSettle();
  await t.tap(by(k));
  await t.pumpAndSettle();
}

Future<void> design(WidgetTester t) async {
  await t.tap(find.text('악보 구성'));
  await t.pumpAndSettle();
}

void main() {
  test(
      'meter presets, page dimensions, capacity, and only first gak has drum strokes',
      () {
    for (final (meter, lines) in [(20, 1), (10, 2), (8, 2), (6, 3), (4, 4)]) {
      final score = makeScore(beats: meter);
      expect(score.columns, 5 * lines);
      expect(score.style.lines, lines);
      score.style
        ..toggleTitle(true, '연습곡')
        ..rhythms.add({0: '\ue011'});
      for (final kind in PaperKind.values) {
        for (final landscape in [true, false]) {
          final paper = PaperSpec(kind: kind, landscape: landscape);
          final g = ScoreGeometry(
              score, paper.contentWidth, paper.contentHeight - 20);
          expect(g.marginEnd, g.rule);
          expect(g.rule, greaterThan(g.end));
          expect(g.band, greaterThan(0));
          for (int k = 0; k < lines; k++) {
            expect(g.tracks(k), k == 0 ? 1 : 0);
            expect(g.left(k, 4) - g.gaps[4] * g.cell(k), closeTo(0, .001));
            expect(g.left(k, 0) + g.cell(k), lessThanOrEqualTo(g.end + .001));
            if (k > 0)
              expect(
                  g.lineTop(k) - g.lineTop(k - 1), greaterThan(g.lineHeight));
          }
          expect(g.lineTop(lines - 1) + g.lineHeight,
              closeTo(g.top + g.body, .001));
        }
      }
    }
  });
  test('round trip, reflow, old page compatibility and loss protection', () {
    final s = makeScore();
    s.cells[5][4].text = '黃';
    s.cells[0][5].text = '林';
    s.cells[0][14].text = '南';
    s.style
      ..toggleTitle(true, '연습')
      ..rhythms.add({0: '\ue010', 5: '\ue012'});
    s.gapMarks.addAll([
      const GapMark(-4, 0, waveSymbol, span: 3),
      const GapMark(7, 1, waveSymbol)
    ]);
    final restored = JeongganScore.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(restored.style.songBox!.text, '연습');
    expect(restored.style.songBox!.vertical, isTrue);
    expect(restored.style.rhythms.first[5], '\ue012');
    expect(restored.gapMarks.first.lane, -4);
    final next = restored.style.clone()
      ..lines = 2
      ..automaticLines = false;
    expect(restored.lostContent(6, 5, next), 2);
    expect(() => restored.resized(6, 5, layout: next), throwsStateError);
    final shorter = restored.resized(6, 5, layout: next, allowDiscard: true);
    expect(shorter.cells[0][5].text, '林');
    expect(shorter.gapMarks.single.lane, 7);
    expect(shorter.columns, 10);
    expect(shorter.perLine, 5);
    expect(() => restored.resized(4, 5), throwsStateError);
    final added = makeScore().resized(4, 5, parts: 3);
    expect(added.columns, 20);
    expect(added.cells[0][19].children.length, 3);
    final old = makeScore(lines: 1).toJson();
    (old['layout'] as Map)
      ..remove('lines')
      ..remove('autoLines')
      ..remove('lineGap');
    expect(JeongganScore.fromJson(old).style.lines, 1);
    final big = makeScore(beats: 4, across: 32);
    expect(JeongganScore.fromJson(big.toJson()).columns, 128);
  });
  testWidgets(
      'new document meter selector sets six beats and 5 by 3, with two-line override',
      (t) async {
    size(t);
    await t.pumpWidget(
        const MaterialApp(home: NewDocumentScreen(folderName: '연습')));
    await t.pumpAndSettle();
    await tap(t, '한 각의 정간 수-12');
    await t.tap(find.text('6').hitTestable().last);
    await t.pumpAndSettle();
    expect(current(t).rows, 6);
    expect(current(t).style.lines, 3);
    await tap(t, '한 줄의 각 수-6');
    await t.tap(find.text('5').hitTestable().last);
    await t.pumpAndSettle();
    expect(current(t).columns, 15);
    await tap(t, 'designer');
    await tap(t, 'lines-2');
    expect(current(t).columns, 10);
    await tap(t, 'design-apply');
    expect(current(t).columns, 10);
  });
  testWidgets(
      'drag title column, clip margins and daegang, edit text, fold sections and undo',
      (t) async {
    await open(t, makeScore());
    await design(t);
    await tap(t, 'section-줄 배치');
    expect(by('lines-3'), findsNothing);
    await tap(t, 'section-줄 배치');
    await tap(t, 'add-song');
    void checkEdges() {
      final rule = t.getRect(by('right-rule')),
          title = t.getRect(by('song-title'));
      for (final k in ['upper-band', 'lower-band', 'between-0', 'between-1']) {
        expect(t.getRect(by(k)).right, closeTo(rule.center.dx, .01));
      }
      expect(title.top, closeTo(t.getRect(by('upper-band')).top, .01));
      expect(title.bottom, closeTo(t.getRect(by('lower-band')).bottom, .01));
      for (int i = 0; i < 3; i++) {
        final end = t.getRect(by('daegang-$i-3')).right;
        expect(end, closeTo(t.getRect(by('leading-band')).left, .01));
        expect(end, lessThan(rule.left));
      }
    }

    checkEdges();
    final x = t.getCenter(by('right-rule')).dx;
    await t.drag(by('drag-right-rule'), const Offset(-16, 0));
    await t.pumpAndSettle();
    expect(t.getCenter(by('right-rule')).dx, lessThan(x));
    checkEdges();
    await tap(t, 'song-title');
    await t.enterText(by('design-text'), '대금 독주');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(current(t).style.songBox!.text, '대금 독주');
    await tap(t, 'design-apply');
    checkEdges();
    await cmd(t, LogicalKeyboardKey.keyZ);
    expect(by('song-title'), findsNothing);
    await cmd(t, LogicalKeyboardKey.keyZ, true);
    checkEdges();
  });
  testWidgets(
      'page first column keeps separate janggu data and proof has one column only',
      (t) async {
    final s = makeScore();
    s.cells[0][0].text = '黃';
    await open(t, s);
    await design(t);
    await tap(t, 'add-rhythm');
    await tap(t, 'rhythm-0-0');
    await tap(t, 'strike-tteoi_e011');
    await tap(t, 'strike-tteoi_e013');
    await cmd(t, LogicalKeyboardKey.keyZ);
    await tap(t, 'rhythm-apply');
    await tap(t, 'design-apply');
    expect(current(t).style.rhythms.single, {0: '\ue011'});
    expect(current(t).cells[0][0].text, '黃');
    expect(current(t).columns, 15);
    expect(t.getCenter(by('rhythm-0-0')).dx,
        greaterThan(t.getCenter(by('cell-0-0-')).dx));
    await tap(t, 'rhythm-0-1');
    await tap(t, 'strike-tteoi_e012');
    await tap(t, 'rhythm-apply');
    expect(current(t).style.rhythms.single[1], '\ue012');
    await cmd(t, LogicalKeyboardKey.keyP);
    expect(find.text('\ue011'), findsOneWidget);
    expect(find.text('\ue012'), findsOneWidget);
    expect(by('between-1'), findsOneWidget);
    await t.tap(find.byTooltip('미리보기 닫기'));
    await t.pumpAndSettle();
    await tap(t, 'add-page');
    expect(current(t).style.rhythms.single, isEmpty);
    expect(current(t).perLine, 5);
    await t.tap(find.byTooltip('이전 페이지'));
    await t.pumpAndSettle();
    expect(current(t).style.rhythms.single.length, 2);
  });
  testWidgets(
      '5th to 6th jangdan wraps from top left to lower right, marks stay on correct line',
      (t) async {
    final s = makeScore(lines: 2);
    await open(t, s);
    final last = t.getRect(by('cell-5-4-')), first = t.getRect(by('cell-0-5-'));
    expect(first.top, greaterThan(last.bottom));
    expect(first.left, greaterThan(last.right));
    await tap(t, 'cell-5-4-');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    await tap(t, 'note-黃');
    expect(current(t).cells[0][5].text, '黃');
    await t.ensureVisible(by('gap-6'));
    await t.pumpAndSettle();
    await t.tapAt(t.getCenter(by('gap-6')), buttons: kSecondaryMouseButton);
    await t.pumpAndSettle();
    await tap(t, 'gap-apply');
    expect(current(t).gapMarks.single.lane, 6);
    expect(t.getCenter(by('gap-mark-0')).dy,
        greaterThan(t.getRect(by('between-0')).bottom));
    await design(t);
    await tap(t, 'lines-1');
    await tap(t, 'design-apply');
    expect(find.text('줄 수 줄이기'), findsOneWidget);
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    await tap(t, 'lines-2');
    await tap(t, 'design-apply');
    expect(current(t).gapMarks.single.lane, 6);
    expect(current(t).cells[0][5].text, '黃');
  });
  testWidgets('compact 4-line design, title and drum field', (t) async {
    await open(t, makeScore(beats: 4));
    await design(t);
    t.view.physicalSize = const Size(800, 600);
    await t.pumpAndSettle();
    await tap(t, 'add-song');
    await tap(t, 'add-rhythm');
    await tap(t, 'edit-rhythm');
    await tap(t, 'strike-tteoi_e014');
    await tap(t, 'rhythm-apply');
    await t.tap(find.byTooltip('모두 접기'));
    await t.pumpAndSettle();
    expect(by('edit-rhythm'), findsNothing);
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    expect(by('between-2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
