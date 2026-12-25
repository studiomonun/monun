import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/music.dart';
import 'package:jeongganbo_studio/player.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'entry_test.dart' show setup, by;

void main() {
  test('20 educational forms, held syllables and 60 pitches', () {
    for (final p in patterns) {
      final root =
          arrange(p, [for (final n in '黃太仲林南潢'.split('')) BeatNode(text: n)]);
      final s = JeongganScore.empty(rows: 1, columns: 1);
      s.cells.first.first = root;
      final a = Music([s], const Tuning());
      expect(a.events.length, RegExp('[1-6]').allMatches(p).length);
      expect(a.events.last.end, closeTo(1, 1e-9));
    }
    expect(patterns.length, 20);
    expect(pitch('배탁성황종'), -24);
    expect(pitch('탁황'), -12);
    expect(pitch('중성황종'), 0);
    expect(pitch('중청태'), 26);
  });
  test('mixed gak and tuning survive save, note and drum timing across pages',
      () {
    final s = JeongganScore.empty(rows: 10, columns: 2);
    s.style.meters[1] = [2, 1, 1, 2];
    s.style.rhythms.add({0: '\ue011', 9: '\ue012'});
    s.cells[0][0] = arrange(
        '1/23/4', ['黃', '太', '仲', '林'].map((n) => BeatNode(text: n)).toList());
    s.cells[1][0].text = '－';
    s.cells[2][0].text = '△';
    final doc = ScoreDocument(
        id: 'a', title: '연습', paper: const PaperSpec(), pages: [s, s])
      ..sound = const Tuning(hz: 300, voice: '가야금').json();
    final saved = ScoreDocument.fromJson(doc.toJson());
    final m = Music(saved.pages, Tuning.read(saved.sound));
    expect(m.tuning.hz, 300);
    expect(m.tuning.voice, '가야금');
    expect(m.beats, 32);
    expect(m.events.where((e) => e.drum).map((e) => e.start),
        [0, 9, 10, 16, 25, 26]);
    final notes = m.events.where((e) => !e.drum).toList();
    expect(notes[2].start, .5);
    expect(notes[3].end, 2);
    expect(Music(saved.pages, m.tuning, page: 1, column: 1, row: 3).beats, 3);
  });
  test('MIDI note, WAV duration, and microtone', () {
    final s = JeongganScore.empty(rows: 1, columns: 1);
    s.cells.first.first.text = '黃';
    final track = Music([s], const Tuning(bpm: 60, hz: 300, voice: '순음'));
    final raw = audio(track, const Bank({}));
    expect(raw.length, 44144);
    final a = ByteData.sublistView(raw);
    int crossings = 0;
    for (int i = 46; i < raw.length; i += 2) {
      if (a.getInt16(i - 2, Endian.little) <= 0 &&
          a.getInt16(i, Endian.little) > 0) crossings++;
    }
    expect(crossings, closeTo(300, 1));
    final seq = midi(track);
    expect(seq.sublist(0, 4), 'MThd'.codeUnits);
    expect(seq, containsAllInOrder([224, 144, 62, 90, 128, 62, 0, 255, 47, 0]));
  });
  testWidgets('Asset bank and sound export from the editor', (t) async {
    final s = await setup(t);
    s.cells[0][0].children[0].text = '黃';
    final bank = await loadBank();
    expect(bank.samples.length, 148);
    expect(
        audio(Music([s], const Tuning(), single: true), bank)
            .skip(44)
            .any((b) => b != 0),
        true);
    const bridge = MethodChannel('monun/audio');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Uint8List? bytes;
    messenger.setMockMethodCallHandler(bridge, (call) async {
      if (call.method == 'mid') bytes = call.arguments as Uint8List;
      return call.method == 'mid' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(bridge, null));
    await t.tap(by('music'));
    await t.pumpAndSettle();
    await t.tap(find.text('아악·당악 C4'));
    await t.pumpAndSettle();
    await t.tap(find.text('MIDI 저장'));
    await t.pumpAndSettle();
    expect(bytes, containsAllInOrder([144, 60, 90]));
    await t.enterText(by('hz'), '308.4');
    await t.tap(find.text('설정 적용'));
    await t.pumpAndSettle();
    await t.tap(by('music'));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(by('hz')).controller!.text, '308.4000');
  });
  testWidgets('Meter changes cell hitboxes and a pattern can be applied',
      (t) async {
    await setup(t);
    await t.tap(find.text('정간 설정').first);
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(by('choose-meter'));
    await tap(find.textContaining('삼현도드리').first);
    await tap(find.text('적용').last);
    expect(
        t
            .widget<ScoreSheet>(find.byType(ScoreSheet).first)
            .score
            .style
            .meters[0],
        [2, 1, 1, 2]);
    expect(by('cell-6-0-'), findsNothing);
    await tap(by('choose-pattern'));
    await tap(by('form-1/23/4'));
    expect(by('cell-0-0-1.1'), findsOneWidget);
  });
}
