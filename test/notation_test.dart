import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/score_model.dart';

void main() {
  test('pitch aliases and v3 layout round trip', () {
    expect(parseNotes('황종 황 태주중려'), ['黃', '黃', '太', '仲']);
    expect(parseNotes('상령산'), isNull);
    final s = JeongganScore.empty(rows: 20, columns: 8)
      ..style = (PageStyle.blank()
        ..groups = [6, 4, 4, 6]
        ..boxes = [CaptionBox('평조회상', .8, .2, .1, .2)]);
    s.style.widths[2] = 1.8;
    final copy = JeongganScore.fromJson(jsonDecode(jsonEncode(s.toJson())));
    expect(copy.style.groups, [6, 4, 4, 6]);
    expect(copy.style.boxes.first.text, '평조회상');
    expect(copy.style.widths[2], 1.8);
    final old = s.toJson()
      ..remove('layout')
      ..['version'] = 2;
    expect(JeongganScore.fromJson(old).style.boxes, isEmpty);
  });
  testWidgets('edit caption and enter three pitches in a third beat',
      (t) async {
    t.view.physicalSize = const Size(1400, 1050);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = JeongganScore.empty(rows: 20, columns: 8)
      ..style = (PageStyle.blank()
        ..groups = [6, 4, 4, 6]
        ..boxes = [CaptionBox('평조회상', .8, .2, .1, .2)]);
    final root = s.cells.first.first..setParts(3, depth: 0);
    final d = ScoreDocument(
        id: 's', title: '상령산', paper: const PaperSpec(), pages: [s]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: d, onSave: () async {})));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('caption-0')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('caption-input')), '새 제목');
    await t.tap(find.text('적용'));
    await t.pumpAndSettle();
    expect(s.style.boxes.first.text, '새 제목');
    final input = find.byKey(const ValueKey('pitch-input'));
    await t.ensureVisible(input);
    await t.enterText(input, '황종 태 중');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(root.children.first.children.map((n) => n.text), ['黃', '太', '仲']);
    expect(root.durationAt([0, 2]).toString(), '1/9');
    expect(t.takeException(), isNull);
  });

  testWidgets('four notes use nested divisions, cancellation and undo',
      (t) async {
    t.view.physicalSize = const Size(1400, 1050);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = JeongganScore.empty();
    final d = ScoreDocument(
        id: 'f', title: 'test', paper: const PaperSpec(), pages: [s]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: d, onSave: () async {})));
    await t.pumpAndSettle();
    Future<void> enter() async {
      final input = find.byKey(const ValueKey('pitch-input'));
      await t.ensureVisible(input);
      await t.enterText(input, '황 태 중 임');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
    }

    await enter();
    await t.tap(find.text('취소'));
    await t.pumpAndSettle();
    expect(s.cells.first.first.isLeaf, true);
    await enter();
    await t.tap(find.byKey(const ValueKey('group-121')));
    await t.pumpAndSettle();
    final root = d.pages.first.cells.first.first;
    expect(root.parts, 3);
    expect(root.timeline().map((l) => l.duration.toString()),
        ['1/3', '1/6', '1/6', '1/3']);
    expect(root.timeline().map((l) => l.note.text), ['黃', '太', '仲', '林']);
    await t.tap(find.byTooltip('실행 취소'));
    await t.pumpAndSettle();
    expect(d.pages.first.cells.first.first.isLeaf, true);
    await enter();
    await t.tap(find.text('2소박'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('group-31')));
    await t.pumpAndSettle();
    expect(
        d.pages.first.cells.first.first
            .timeline()
            .map((l) => l.duration.toString()),
        ['1/6', '1/6', '1/6', '1/2']);
  });
}
