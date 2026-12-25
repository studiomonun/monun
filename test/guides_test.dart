import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/guides.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/score_model.dart';

void main() {
  test(
      'guides find gap centers, boundaries and other text without self-snapping',
      () {
    final score = JeongganScore.empty(rows: 10, columns: 2)
      ..style = PageStyle(top: 0, gap: 1, leading: 0, bottom: 0);
    score.style.boxes.addAll(
        [CaptionBox('a', .35, .3, .05, .1), CaptionBox('b', .61, .62, .1, .1)]);
    const page = Size(500, 700);
    const r = Rect.fromLTWH(.603, .303, .04, .08);
    final a = alignFrame(score, 0, r, page);
    expect(a.rect.center.dx, closeTo(.625, .00001));
    expect(a.rect.top, closeTo(.30, .00001));
    final free = alignFrame(score, 0, r, page, snap: false);
    expect(free.rect, r);
    expect(free.x, .625);
    final b =
        alignFrame(score, 0, const Rect.fromLTWH(.609, .619, .02, .03), page);
    expect(b.rect.left, closeTo(.61, .0001));
    expect(b.rect.top, closeTo(.62, .0001));
  });
  testWidgets('text drag shows temporary guides and can undo', (t) async {
    t.view.physicalSize = const Size(1450, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final score = JeongganScore.empty();
    score.style.boxes.add(CaptionBox('대금', .25, .13, .1, .1));
    final doc = ScoreDocument(
        id: 'id', title: 't', paper: const PaperSpec(), pages: [score]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: doc, onSave: () async {})));
    await t.pumpAndSettle();
    final target = find.byKey(const ValueKey('caption-0'));
    Future<void> drag(bool visible) async {
      final g = await t.startGesture(t.getCenter(target));
      await g.moveBy(const Offset(25, 0));
      await t.pump();
      await g.moveBy(const Offset(41, 8));
      await t.pump();
      expect(
          find.byType(GuideOverlay), visible ? findsOneWidget : findsNothing);
      await g.up();
      await t.pumpAndSettle();
      expect(find.byType(GuideOverlay), findsNothing);
    }

    await drag(true);
    expect(doc.pages.first.style.boxes.first.x, greaterThan(.25));
    await t.tap(find.byTooltip('실행 취소'));
    await t.pumpAndSettle();
    expect(doc.pages.first.style.boxes.first.x, .25);
    await t.tap(find.byTooltip('텍스트 정렬'));
    await t.pumpAndSettle();
    await t.tap(find.text('보조선 표시'));
    await t.pumpAndSettle();
    await t.tap(find.text('닫기'));
    await t.pumpAndSettle();
    await drag(false);
    expect(t.takeException(), isNull);
  });
}
