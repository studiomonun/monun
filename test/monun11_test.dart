import 'package:jeongganbo_studio/appearance.dart';
import "package:jeongganbo_studio/sheet.dart";
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/documents_screen.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/export.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/player.dart';
import 'package:jeongganbo_studio/music.dart';
import 'entry_test.dart' show by;
import 'page_layout_test.dart' show open, size, makeScore, design, current, tap;
import 'commands_test.dart' show cmd;

void main() {
  testWidgets('Pick a solo instrument and reopen its credits', (t) async {
    await open(t, makeScore());
    await tap(t, 'music');
    await tap(t, 'voice-picker');
    await t.tap(find.text('해금').last);
    await t.pumpAndSettle();
    await t.tap(find.text('설정 적용'));
    await t.pumpAndSettle();
    await tap(t, 'music');
    expect(find.text('해금').hitTestable(), findsOneWidget);
    final credit = find.text('음원 출처');
    await t.ensureVisible(credit);
    await t.pumpAndSettle();
    await t.tap(credit);
    await t.pumpAndSettle();
    expect(find.text('음원 출처'), findsNWidgets(2));
  });
  testWidgets('Convert fixed title to a free caption without a duplicate',
      (t) async {
    final s = makeScore();
    s.style.toggleTitle(true, '이동할 제목');
    await open(t, s);
    await design(t);
    await tap(t, 'jump-창');
    await tap(t, 'free-title');
    await tap(t, 'design-apply');
    expect(current(t).style.hasTitle, isFalse);
    expect(current(t).style.boxes.single.text, '이동할 제목');
  });

  test('Hold across an ensemble page boundary, repeat shared rhythm once', () {
    final a = makeScore(beats: 4, across: 1, lines: 1)
      ..arrangeVoices(['단소', '소금']);
    final b = makeScore(beats: 4, across: 1, lines: 1)
      ..arrangeVoices(['단소', '소금']);
    for (final p in [a, b]) p.style.rhythms.add({0: '\ue011'});
    a.layer(1)[3][0].text = '仲';
    b.layer(1)[0][0].text = '－';
    b.layer(1)[2][0].text = '\ue012';
    final score = Music([a, b], const Tuning());
    expect(score.events.singleWhere((e) => !e.drum).end, 5);
    expect(score.events.where((e) => e.drum).length, 3);
    expect(score.points[4].$2, startsWith('2쪽'));
    expect(Music([a, b], const Tuning(), page: 1).points.first.$2,
        startsWith('2쪽'));
  });
  testWidgets('Compact editor keeps settings to the right of help', (t) async {
    size(t);
    await t.pumpWidget(StudioAppearance(
        choice: StudioLook.somok,
        choose: (_) {},
        child: MaterialApp(
            home: EditorScreen(
                document: ScoreDocument(
                    id: 'a',
                    title: '편집',
                    paper: const PaperSpec(),
                    pages: [makeScore()]),
                onSave: () async {}))));
    await t.pumpAndSettle();
    for (final w in [400, 420, 540, 620, 680, 765, 800, 960, 990, 1050, 1200]) {
      t.view.physicalSize = Size(w.toDouble(), 720);
      await t.pumpAndSettle();
      expect(t.getCenter(by('appearance')).dx,
          greaterThan(t.getCenter(find.byTooltip('도움말')).dx));
      expect(t.takeException(), isNull, reason: "width $w");
    }
  });

  test(
      'Preserve three parts on resize, export and reload. Align starts and share drums.',
      () {
    final s = makeScore(across: 2, lines: 1)
      ..arrangeVoices(['대금', '해금', '가야금']);
    for (int k = 0; k < 3; k++) s.layer(k)[0][0].text = ['黃', '仲', '林'][k];
    s.style.rhythms.add({0: '\ue011'});
    final bigger = s.resized(7, 3);
    expect(bigger.layer(1)[0][0].text, '仲');
    final d = ScoreDocument(
        id: 's', title: '새 곡', paper: const PaperSpec(), pages: [s]);
    final p = readProject(projectFile(d, [s]), null).pages.single;
    expect(p.partCount, 3);
    final mix = Music([p], const Tuning());
    expect(mix.beats, 12);
    expect(mix.events.where((e) => e.drum).length, 2);
    expect(mix.events.where((e) => !e.drum && e.start == 0).map((e) => e.tone),
        unorderedEquals([0, 5, 7]));
    final one = Music([p], const Tuning(drums: false), solo: 1);
    expect(one.events.single.voice, '해금');
    expect(one.beats, mix.beats);
    expect(midi(mix), containsAll([0x90, 0x91, 0x92, 0x99]));
    final part = readProject(
        projectFile(d, [s.singlePart(2)], voice: s.voices[2]), null);
    expect(part.pages.single.ensemble, isFalse);
    expect(part.pages.single.cells[0][0].text, '林');
    expect(part.sound['voice'], '가야금');
  });
  testWidgets(
      '12 sample instruments produce distinct notes and preserve WAV credits',
      (t) async {
    final s = makeScore(across: 1, lines: 1);
    s.cells[0][0].text = '黃';
    final bank = await loadBank(), signatures = <String>{};
    expect(voiceOffsets.length, 12);
    for (final entry in voiceOffsets.entries) {
      expect(
          bank.samples.keys
              .any((k) => k >= entry.value && k < entry.value + 128),
          isTrue);
      final m = Music([s], Tuning(voice: entry.key, bpm: 240));
      final pcm = audio(m, bank);
      expect(pcm.skip(44).any((e) => e != 0), isTrue);
      signatures.add(base64Encode(pcm.sublist(44, 4000)));
      final file = creditedWave(pcm, m);
      final label = utf8.decode(file.sublist(pcm.length + 20));
      expect(label, contains('공공누리 제1유형'));
      expect(label, contains(voiceLabels[entry.key]!));
    }
    expect(signatures.length, 12);
  });
  testWidgets('New trio defaults to at most two vertical groups per line',
      (t) async {
    size(t);
    await t.pumpWidget(
        const MaterialApp(home: NewDocumentScreen(folderName: '열기')));
    await t.pumpAndSettle();
    await tap(t, 'new-ensemble');
    await tap(t, 'ensemble-삼중주');
    await tap(t, 'ensemble-apply');
    expect(current(t).partCount, 3);
    expect(current(t).perLine, lessThanOrEqualTo(2));
  });
  testWidgets('Edit one ensemble part without changing the other and undo',
      (t) async {
    await open(t, makeScore(across: 2));
    await tap(t, 'ensemble');
    await tap(t, 'ensemble-삼중주');
    await tap(t, 'ensemble-apply');
    await tap(t, 'part-1');
    await tap(t, 'cell-0-0-');
    t.testTextInput.enterText('황종');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(current(t).layer(1)[0][0].text, '黃');
    expect(current(t).cells[0][0].hasContent, isFalse);
    await tap(t, 'music');
    expect(find.text('함께 듣기'), findsOneWidget);
    await t.tap(find.text('닫기').last);
    await t.pumpAndSettle();
    await tap(t, 'export');
    await tap(t, 'export-part');
    await t.tap(find.text('2 · 해금').last);
    await t.pumpAndSettle();
    expect(t.widget<ScoreSheet>(by("export-page-0")).score.ensemble, isFalse);
    await t.tap(find.text('취소').last);
    await t.pumpAndSettle();
    await cmd(t, LogicalKeyboardKey.keyZ);
    expect(current(t).layer(1)[0][0].hasContent, isFalse);
    await cmd(t, LogicalKeyboardKey.keyZ);
    expect(current(t).ensemble, isFalse);
  });
  testWidgets('Move title without resizing, nudge, place in mm, apply to sheet',
      (t) async {
    await open(t, makeScore());
    await design(t);
    await tap(t, 'jump-창');
    await tap(t, 'add-window');
    await tap(t, 'window-대곡명란');
    await t.enterText(by('design-text'), '자유 배치');
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    final old = t.getSize(by('area-0'));
    await tap(t, 'move-window');
    await t.tap(by('pick-caption'));
    await t.pumpAndSettle();
    // Relocating a title must not shrink it; resizing is a separate action.
    final moved = t.getSize(by('area-0'));
    expect(moved.width, closeTo(old.width, .001));
    expect(moved.height, closeTo(old.height, .001));
    final x = t.getCenter(by('area-0')).dx;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect(t.getCenter(by('area-0')).dx, greaterThan(x));
    await tap(t, 'exact-window');
    await t.enterText(by('distance-0'), '18');
    // 26 mm is slightly outside the printable area for this 90%-height title.
    // Preserve its height and clamp at the bottom; then test a valid mm value.
    await t.enterText(by('distance-1'), '26');
    await tap(t, 'distance-apply');
    final bounded = current(t).style.boxes.single;
    expect(bounded.y + bounded.h, closeTo(1, 1e-10));
    await tap(t, 'exact-window');
    await t.enterText(by('distance-1'), '25');
    await tap(t, 'distance-apply');
    await tap(t, 'design-apply');
    final b = current(t).style.boxes.single;
    expect(b.x, closeTo(.1, .000001));
    expect(b.y, closeTo(25 / (267 - 20 / PaperSpec.pointsPerMm), .000001));
    expect(b.h, closeTo(.90, 1e-10));
  });
  testWidgets('Exit, stay, discard to manual save and commit unsubmitted pitch',
      (t) async {
    size(t);
    final s = makeScore(across: 1, lines: 1);
    final d = ScoreDocument(
        id: 'e', title: s.title, paper: const PaperSpec(), pages: [s]);
    bool fail = false;
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (ctx) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => EditorScreen(
                                document: d,
                                onSave: () async {
                                  if (fail) throw StateError('write');
                                }))),
                    child: const Text('open'))))));
    Future<void> go() async {
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    Future<void> exit(String k) async {
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, k);
    }

    await go();
    await tap(t, 'note-黃');
    await cmd(t, LogicalKeyboardKey.keyS);
    await tap(t, 'cell-0-0-');
    await tap(t, 'note-仲');
    expect(d.pages.single.cells[0][0].text, '仲');
    await exit('stay');
    expect(find.byType(EditorScreen), findsOneWidget);
    fail = true;
    await exit('discard');
    expect(find.byType(EditorScreen), findsOneWidget);
    expect(d.pages.single.cells[0][0].text, '仲');
    fail = false;
    await exit('discard');
    expect(find.text('open'), findsOneWidget);
    expect(d.pages.single.cells[0][0].text, '黃');
    await go();
    await tap(t, 'cell-0-0-');
    t.testTextInput.enterText('임종');
    await t.pump();
    await exit('save-exit');
    expect(find.text('open'), findsOneWidget);
    expect(d.pages.single.cells[0][0].text, '林');
  });
}
