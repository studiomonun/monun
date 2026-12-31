import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jeongganbo_studio/designer.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/guides.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/score_geometry.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'package:jeongganbo_studio/text_tools.dart';

PageStyle linkedStyle() {
  final s = PageStyle.blank()
    ..outer = .15
    ..inner = .12;
  s.boxes.addAll([
    CaptionBox('대곡명', s.titleJoint, s.y, s.width * s.outer, s.height,
        frame: true)..role = '대곡명란',
    CaptionBox('악곡명', s.titleScoreEdge, s.y + s.top * s.height,
        s.width * s.inner, s.height * s.body, frame: true)..role = '악곡명란',
  ]);
  return s;
}
void expectLinked(PageStyle s) {
  final outer = s.boxes[0], inner = s.boxes[1];
  expect(s.titleColumnOf(outer), TitleColumn.outer);
  expect(s.titleColumnOf(inner), TitleColumn.inner);
  expect(inner.x + inner.w, closeTo(outer.x, 1e-10));
  expect(outer.x + outer.w, closeTo(s.rightEdge, 1e-10));
  expect(inner.x, closeTo(s.titleScoreEdge, 1e-10));
}

void main() {
  test('shared title joint redistributes two columns without moving outer edges', () {
    final s = linkedStyle();
    final left = s.titleScoreEdge, right = s.rightEdge;
    final total = s.outer + s.inner;
    final joint = s.titleJoint;
    s.moveTitleBoundary(TitleBoundary.joint, joint - .03);
    expectLinked(s);
    expect(s.titleJoint, closeTo(joint - .03, 1e-10));
    expect(s.titleScoreEdge, closeTo(left, 1e-10));
    expect(s.rightEdge, right);
    expect(s.outer + s.inner, closeTo(total, 1e-10));
    s.moveTitleBoundary(TitleBoundary.joint, joint);
    expect(s.titleJoint, closeTo(joint, 1e-10));
    expectLinked(PageStyle.read(jsonDecode(jsonEncode(s.toJson()))));
  });

  test('grid boundary and width sliders preserve attachment and minimum width', () {
    final s = linkedStyle();
    final joint = s.titleJoint;
    s.moveTitleBoundary(TitleBoundary.score, s.titleScoreEdge - .04);
    expectLinked(s);
    expect(s.titleJoint, closeTo(joint, 1e-10));
    final independent = CaptionBox('자유', .1, .1, .1, .2)..role = '악곡명란';
    s.boxes.add(independent);
    s.setOuterWidth(.2);
    s.setInnerWidth(0);
    expectLinked(s);
    expect(s.boxes[1].w, greaterThanOrEqualTo(.01 - 1e-10));
    expect(independent.x, .1);
    expect(independent.w, .1);
    // Persisted widths remain in the valid 0..0.30 bounds.
    s.moveTitleBoundary(TitleBoundary.joint, -100);
    expectLinked(s);
    expect(s.outer, lessThanOrEqualTo(.3));
    expect(s.inner, lessThanOrEqualTo(.3));
  });

  test('shared borders paint once but free caption borders are untouched', () {
    final s = linkedStyle();
    expect(sharedCaptionEdges(s, s.boxes[0]), CaptionEdge.values.toSet());
    expect(sharedCaptionEdges(s, s.boxes[1]), CaptionEdge.values.toSet());
    s.boxes[1].x -= .02;
    expect(sharedCaptionEdges(s, s.boxes[1]), isEmpty);
  });

  test('free designer movement can skip candidate guides', () {
    final score = JeongganScore.empty(layout: linkedStyle());
    final p = alignFrame(score, 0, const Rect.fromLTWH(.151, .121, .1, .2),
        const Size(500, 700), snap: false, collectGuides: false);
    expect(p.rect.left, closeTo(.151, 1e-10));
    expect(p.rect.top, closeTo(.121, 1e-10));
    expect(p.x, isNull);
    expect(p.y, isNull);
  });

  test('notation font is per document and old projects retain default', () {
    final doc = ScoreDocument(id: 'font-test', title: '악보',
        paper: const PaperSpec(), pages: [JeongganScore.empty()]);
    final old = doc.toJson();
    expect(old.containsKey('notationFont'), isFalse);
    expect(ScoreDocument.fromJson(old).notationFont, ScoreDocument.defaultNotationFont);
    doc.notationFont = 'MONUN Sans';
    final restored = ScoreDocument.fromJson(jsonDecode(jsonEncode(doc.toJson())));
    expect(restored.notationFont, 'MONUN Sans');
    expect(ScoreDocument.fromJson({...old, 'notationFont': 'unknown'}).notationFont,
        ScoreDocument.defaultNotationFont);
  });

  testWidgets('drag shared boundary, zoom and pan without changing score geometry', (t) async {
    t.view.physicalSize = const Size(1400, 1050);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final score = JeongganScore.empty(rows: 6, columns: 5, layout: linkedStyle());
    await t.pumpWidget(MaterialApp(home: SheetDesigner(
        score: score, paper: const PaperSpec())));
    await t.pumpAndSettle();
    PageStyle current() => t.widget<ScoreSheet>(find.byType(ScoreSheet).first).score.style;
    final start = current().titleJoint;
    final surface = find.byKey(const ValueKey('drag-title-joint'));
    final hit = t.getRect(surface);
    await t.dragFrom(Offset(hit.center.dx, hit.top + hit.height * .27), const Offset(-30, 0));
    await t.pumpAndSettle();
    expect(current().titleJoint, lessThan(start));
    expectLinked(current());
    final saved = jsonEncode(current().toJson());
    final paper = find.byKey(const ValueKey('physical-paper')).first;
    final before = t.getRect(paper);
    final zoom = find.byKey(const ValueKey('design-zoom'));
    t.widget<Slider>(zoom).onChanged!(3);
    await t.pumpAndSettle();
    final enlarged = t.getRect(paper);
    expect(enlarged.width / before.width, closeTo(3, .01));
    await t.tap(find.byKey(const ValueKey('design-hand-tool')));
    await t.pumpAndSettle();
    await t.drag(find.byKey(const ValueKey('design-pan-surface')), const Offset(70, 40));
    await t.pumpAndSettle();
    final moved = t.getRect(paper);
    expect(moved.center.dx, greaterThan(enlarged.center.dx));
    expect(jsonEncode(current().toJson()), saved);
    await t.tap(find.byKey(const ValueKey('design-zoom-reset')));
    await t.pumpAndSettle();
    expect(t.getRect(paper).width, closeTo(before.width, .01));
  });

  testWidgets('breath tip is on the shared vertex of a mixed-meter second system', (t) async {
    final layout = PageStyle.blank()
      ..lines = 2
      ..meters[2] = [3];
    final score = JeongganScore.empty(rows: 6, columns: 2, layout: layout);
    score.gapMarks.add(const GapMark(3, 0, Ornament(id: 'studio-breath',
        name: '숨표', text: '<')));
    const paper = PaperSpec();
    await t.pumpWidget(MaterialApp(home: FittedBox(
        child: ScoreSheet(score: score, paper: paper))));
    await t.pumpAndSettle();
    final frame = t.getRect(find.byKey(const ValueKey('physical-paper')));
    final breath = t.getRect(find.byKey(const ValueKey('breath-3-0')));
    final scale = frame.width / paper.width;
    final g = ScoreGeometry(score, paper.contentWidth * layout.width,
        (paper.contentHeight - 20) * layout.height);
    expect(breath.left,
        closeTo(frame.left + scale * (paper.margin + layout.x * paper.contentWidth
            + g.left(1, 0) + g.cell(1)), .01));
    expect(breath.center.dy,
        closeTo(frame.top + scale * (paper.margin +
            layout.y * (paper.contentHeight - 20) + g.lineTop(1) + g.lineHeight / 3), .01));
    expect(breath.width, closeTo(scale * breathMarkSize, .01));
    score.cells[0][2].setParts(3, depth: 0);
    score.gapMarks.add(score.breathAfter(0, 2, [0])!);
    await t.pumpWidget(MaterialApp(home: FittedBox(
        child: ScoreSheet(score: score, paper: paper))));
    await t.pumpAndSettle();
    final sub = t.getRect(find.byKey(
        const ValueKey('breath-3-0-0.333333333')));
    expect(sub.left, closeTo(breath.left, .01));
    expect(sub.center.dy, closeTo(breath.center.dy - scale * g.lineHeight * 2 / 9, .01));
    expect(t.takeException(), isNull);
  });
}
