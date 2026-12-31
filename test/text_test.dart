import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/text_tools.dart';

void main() {
  test('transparent black highlight and custom stroke weight round trip', () {
    final b = CaptionBox('곡명', 0, 0, .2, .4)
      ..transparentBlackHighlight = true
      ..weight = 3
      ..family = 'MONUN Custom: Test';
    final restored = CaptionBox.read(b.toJson());
    expect(restored.hasHighlight, isTrue);
    expect(restored.highlight, 0);
    expect(restored.effectiveWeight, 3);
    expect(restored.family, b.family);
    expect(restored.toJson(), b.toJson());
  });

  testWidgets('color disk, HEX and highlight opacity are synchronized', (t) async {
    t.view.physicalSize = const Size(1460, 1040);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final box = CaptionBox('곡명', 0, 0, .2, .4);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
          onPressed: () => editCaption(context, box, creating: false),
          child: const Text('open-format'))))));
    await t.tap(find.text('open-format'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'Caption formatting dialog');
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'Widget action: $f');
    }
    await tap(find.byKey(const ValueKey('custom-color-false')));
    expect(find.byKey(const ValueKey('custom-color-dialog')), findsOneWidget);
    final disk = find.byKey(const ValueKey('color-disk'));
    final hex = find.byKey(const ValueKey('custom-color-hex'));
    final oldHex = t.widget<TextField>(hex).controller!.text;
    await t.tapAt(t.getCenter(disk) + const Offset(70, 0));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'Color wheel pointer');
    expect(t.widget<TextField>(hex).controller!.text, isNot(oldHex));
    await t.enterText(hex, '#315F91');
    await tap(find.byKey(const ValueKey('custom-color-apply')));
    expect(box.ink, 0xff315f91);
    await tap(find.byKey(ValueKey('color-true-${0xffffea89}')));
    final field = find.byKey(const ValueKey('highlight-opacity-value'));
    await t.ensureVisible(field);
    await t.pumpAndSettle();
    await t.enterText(field, '40');
    await t.pumpAndSettle();
    expect(box.highlight, 0x66ffea89);
    final opacitySlider = find.byKey(const ValueKey('highlight-opacity-slider'));
    expect(t.widget<Slider>(opacitySlider).value, 40);
    await tap(opacitySlider);
    final changed = t.widget<Slider>(opacitySlider).value.round();
    expect(t.widget<TextField>(field).controller!.text, '$changed');
    expect((box.highlight >> 24) & 255, (changed * 255 / 100).round());
    await t.ensureVisible(field);
    await t.enterText(field, '40');
    await t.pumpAndSettle();
    expect(box.highlight, 0x66ffea89);
    await tap(find.byKey(const ValueKey('custom-color-true')));
    await t.enterText(hex, '#000000');
    await tap(find.byKey(const ValueKey('custom-color-apply')));
    expect(box.highlight, 0x66000000);
    await t.ensureVisible(field);
    await t.enterText(field, '0');
    await t.pumpAndSettle();
    expect(box.hasHighlight, isTrue);
    expect(box.highlight, 0);
    await tap(find.byKey(const ValueKey('color-true-0')));
    expect(box.hasHighlight, isFalse);
    await tap(find.text('적용'));
    expect(t.takeException(), isNull);
  });

  test('old text and new typography survive serialization', () {
    final b = CaptionBox.read({
      'text': '제목',
      'x': .2,
      'y': .1,
      'w': .25,
      'h': .6,
      'size': 18,
      'bold': false,
      'frame': false,
      'vertical': true
    });
    expect(b.highlight, 0);
    expect(b.angle, 0);
    b
      ..ink = 0xff123456
      ..highlight = 0xffb7dfff
      ..italic = true
      ..strike = true
      ..underline = true
      ..align = 2
      ..family = 'AppleMyungjo'
      ..angle = 53
      ..slant = -20
      ..spacing = 2
      ..lineHeight = 1.8
      ..size = 74;
    final s = JeongganScore.empty();
    s.style.boxes.add(b);
    final copy = JeongganScore.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(copy.style.boxes.single.toJson(), b.toJson());
  });
  testWidgets('help search and formatting, undo, cancel', (t) async {
    t.view.physicalSize = const Size(1460, 1040);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final d = ScoreDocument(
        id: 'test',
        title: '가곡',
        paper: const PaperSpec(),
        pages: [JeongganScore.empty()]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: d, onSave: () async {})));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.f1);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('help-search')), '하이라이트');
    await t.pumpAndSettle();
    expect(find.text('강조와 하이라이트'), findsOneWidget);
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.byTooltip('닫기'));
    await tap(find.text('텍스트 입력'));
    await t.enterText(find.byKey(const ValueKey('caption-input')), '제목\n한글');
    await t.pumpAndSettle();
    await tap(find.text('밑줄'));
    await tap(find.text('기울임'));
    await tap(find.byKey(const ValueKey('color-false-4288947766')));
    await tap(find.byKey(ValueKey('color-true-${0xffffea89}')));
    final slider = find.byKey(const ValueKey('비틀기'));
    await t.ensureVisible(slider);
    await t.pumpAndSettle();
    await t.drag(slider, const Offset(70, 0));
    await t.pumpAndSettle();
    await tap(find.text('적용'));
    final box = d.pages.first.style.boxes.single;
    expect(box.underline, true);
    expect(box.italic, true);
    expect(box.slant, greaterThan(0));
    expect(box.highlight, 0xffffea89);
    expect(box.ink, 0xffa42636);
    await tap(find.byKey(const ValueKey('caption-0')));
    await tap(find.text('밑줄'));
    await tap(find.text('취소'));
    expect(box.underline, true);
    await tap(find.byTooltip('실행 취소'));
    expect(d.pages.first.style.boxes, isEmpty);
    expect(t.takeException(), isNull);
  });
  testWidgets('rotated text and vertical underline render at small sizes',
      (t) async {
    final b = CaptionBox('가\n\n나', 0, 0, .2, .4, size: 90)
      ..angle = 135
      ..slant = -40
      ..underline = true
      ..highlight = 0xffbcead0;
    await t.pumpWidget(MaterialApp(
        home: Center(
            child: SizedBox(width: 28, height: 92, child: CaptionView(b)))));
    expect(t.takeException(), isNull);
  });
}
