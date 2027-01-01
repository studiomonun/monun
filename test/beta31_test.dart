import 'dart:ffi' show Abi;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/color_picker.dart';
import 'package:jeongganbo_studio/updates.dart';
import 'package:jeongganbo_studio/ensemble.dart';

import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/text_tools.dart';

void main() {
  testWidgets('Actual editor renders readable vertical ensemble names', (t) async {
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final page = JeongganScore.empty()
      ..arrangeVoices(['향피리', '대금'], displayNames: ['향피리독주', '대금']);
    final doc = ScoreDocument(
      id: 'ensemble-visual', title: '총보',
      paper: const PaperSpec(kind: PaperKind.a4), pages: [page],
    );
    await t.pumpWidget(MaterialApp(home: EditorScreen(
      document: doc, onSave: () async {},
    )));
    await t.pumpAndSettle();
    final label = find.byKey(const ValueKey('ensemble-name-0-0-0')).first;
    expect(t.widget<Text>(label).data, '향\n피\n리\n독\n주');
    final area = find.byKey(const ValueKey('ensemble-label-area-0-0-0')).first;
    expect(t.getSize(area).height, greaterThan(17));
    final shortLabel = find.byKey(const ValueKey('ensemble-name-0-0-1')).first;
    final shortArea = find.byKey(const ValueKey('ensemble-label-area-0-0-1')).first;
    expect(t.widget<Text>(shortLabel).data, '대\n금');
    expect(t.getSize(shortArea).height, closeTo(t.getSize(area).height, .01));
    expect(t.getTopLeft(shortArea).dy, closeTo(t.getTopLeft(area).dy, .01));
    expect(t.getTopLeft(label).dy, closeTo(t.getTopLeft(area).dy, .01));
    expect(t.getTopLeft(shortLabel).dy, closeTo(t.getTopLeft(label).dy, .01));
    expect(t.takeException(), isNull);
  });

  testWidgets('Caption format dialog opens RGB and applies ink and transparent highlight', (t) async {
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final box = CaptionBox('제목', .1, .1, .2, .3)..highlight = 0x80808080;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () => editCaption(context, box, creating: false),
        child: const Text('format'))))));
    await t.tap(find.text('format'));
    await t.pumpAndSettle();
    Future<void> pick(bool highlight, String value) async {
      final entry = find.byKey(ValueKey('custom-color-$highlight'));
      await t.ensureVisible(entry);
      await t.tap(entry);
      await t.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('color-rgb-$i')), findsOneWidget);
      }
      final hex = find.byKey(const ValueKey('custom-color-hex'));
      await t.ensureVisible(hex);
      await t.enterText(hex, value);
      await t.pumpAndSettle();
      final apply = find.byKey(const ValueKey('custom-color-apply'));
      await t.ensureVisible(apply);
      await t.tap(apply);
      await t.pumpAndSettle();
    }
    await pick(false, '#123456');
    expect(box.ink, 0xff123456);
    await pick(true, '#654321');
    expect(box.highlight, 0x80654321);
    await t.tap(find.text('적용'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('Display name is independent of playback, editable and compatible', () {
    final score = JeongganScore.empty()
      ..arrangeVoices(['대금', '해금'], displayNames: ['Solo flute', '']);
    final restored = JeongganScore.fromJson(score.toJson());
    expect(restored.voices, ['대금', '해금']);
    expect(restored.voiceName(0), 'Solo flute');
    expect(restored.voiceName(1), '');
    final legacy = JeongganScore.fromJson(score.toJson()..remove('voiceNames'));
    expect(legacy.voiceName(0), '대금');
    expect(legacy.voiceName(1), '해금');
    restored.arrangeVoices(['가야금', '해금'], displayNames: ['Solo flute', '해금 II']);
    expect(restored.voiceName(0), 'Solo flute');
    expect(restored.voices[0], '가야금');
  });

  test('New fixed title starts at a quarter; legacy titles are unchanged', () {
    final style = PageStyle();
    style.toggleTitle(true, '제목');
    expect(style.songBox!.startAtQuarter, true);
    expect(style.clone().songBox!.startAtQuarter, true);
    final old = CaptionBox.read(style.songBox!.toJson()..remove('startAtQuarter'));
    expect(old.startAtQuarter, false);
    expect(old.align, 1);
  });

  testWidgets('Custom names in selector do not change sound IDs', (t) async {
    EnsembleChoice? result;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async { result = await chooseEnsemble(context, ['대금', '해금']); },
        child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final field = find.byKey(const ValueKey('ensemble-name-0-0'));
    await t.ensureVisible(field);
    await t.enterText(field, 'Flute I');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ensemble-apply')));
    await t.pumpAndSettle();
    expect(result!.names.first, 'Flute I');
    expect(result!.voices.first, '대금');
  });

  testWidgets('Reselecting an active ensemble preserves saved names and playback IDs', (t) async {
    var score = JeongganScore.empty()
      ..arrangeVoices(['대금', '가야금'], displayNames: ['대금 독주', '']);
    EnsembleChoice? result;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        result = await chooseEnsemble(context, score.voices, oldNames: score.voiceNames);
        if (result != null) {
          score.arrangeVoices(result!.voices, displayNames: result!.names);
          score = JeongganScore.fromJson(score.toJson());
        }
      }, child: const Text('open'))))));
    final duet = find.byKey(const ValueKey('ensemble-이중주'));
    final trio = find.byKey(const ValueKey('ensemble-삼중주'));
    final apply = find.byKey(const ValueKey('ensemble-apply'));
    Future<void> open() async {
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }
    await open();
    await t.tap(duet);
    await t.pumpAndSettle();
    await t.tap(apply);
    await t.pumpAndSettle();
    expect(result!.voices, ['대금', '가야금']);
    expect(result!.names, ['대금 독주', '']);
    expect(score.voiceNames, ['대금 독주', '']);
    // A genuine preset change still alters the lineup; cancel preserves
    // the original persisted arrangement and both names.
    await open();
    await t.tap(trio);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('ensemble-voice-2')), findsOneWidget);
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    expect(result, isNull);
    expect(score.voices, ['대금', '가야금']);
    expect(score.voiceNames, ['대금 독주', '']);
    await open();
    await t.tap(trio);
    await t.pumpAndSettle();
    await t.tap(apply);
    await t.pumpAndSettle();
    expect(result!.voices, ['대금', '해금', '가야금']);
    expect(result!.names, [null, null, null]);
  });

  testWidgets('RGB sliders and HSV/HEX share one color', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () => pickCustomColor(context, 0xff000000),
        child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final red = find.byKey(const ValueKey('color-rgb-0'));
    await t.ensureVisible(red);
    t.widget<Slider>(red).onChanged!(255);
    await t.pumpAndSettle();
    final hex = find.byKey(const ValueKey('custom-color-hex'));
    expect(t.widget<TextField>(hex).controller!.text, '#FF0000');
    await t.ensureVisible(find.text('HSV'));
    await t.tap(find.text('HSV'));
    await t.pumpAndSettle();
    expect(t.widget<Slider>(find.byKey(const ValueKey('color-saturation'))).value, 100);
    await t.ensureVisible(hex);
    await t.enterText(hex, '#808080');
    await t.pumpAndSettle();
    expect(t.widget<Slider>(find.byKey(const ValueKey('color-saturation'))).value, 0);
    expect(t.takeException(), isNull);
  });

  test('Version and platform matching reject wrong channel, missing hashes and URLs', () {
    const current = 'v0.11.1-beta.3.1';
    Map release(String tag, String suffix, {bool checksum = true, bool wrong = false}) {
      final name = 'MONUN-$tag$suffix';
      final url = 'https://github.com/studiomonun/monun/releases/download/$tag/$name';
      return {'tag_name': tag, 'draft': false, 'prerelease': true, 'assets': [
        {'name': name, 'state': 'uploaded', 'browser_download_url': wrong ? 'https://example.org/$name' : url},
        if (checksum) {'name': '$name.sha256', 'state': 'uploaded', 'browser_download_url': '$url.sha256'},
      ]};
    }
    final candidates = [
      release(current, '-Linux-x64.deb'),
      release('v0.11.1-beta.3.5', '-Windows-x64-Setup.exe'),
      release('v0.11.1-beta.3.4', '-Linux-x64.deb', checksum: false),
      release('v0.11.1-beta.3.3', '-Linux-x64.deb', wrong: true),
      release('v0.11.1-beta.3.2', '-Linux-x64.deb'),
    ];
    expect(chooseUpdate(candidates, current, Abi.linuxX64)!.tag, 'v0.11.1-beta.3.2');
    expect(chooseUpdate(candidates, current, Abi.linuxArm64), isNull);
    final hash = List.filled(64, 'a').join();
    expect(checksumFor('$hash  file.deb\n', 'file.deb'), hash);
    expect(() => checksumFor('$hash  another.deb', 'file.deb'), throwsFormatException);
  });
}
