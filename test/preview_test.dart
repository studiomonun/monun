import 'package:material_ui/material_ui.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'entry_test.dart' show setup, by;
import 'commands_test.dart' show cmd;

void main() {
  testWidgets('800x600 Mac startup shows six tools and preview', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(800, 600);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = JeongganScore.empty();
    final doc = ScoreDocument(
        id: 'A', title: '곡', paper: const PaperSpec(), pages: [s]);
    await t.pumpWidget(
        MaterialApp(home: EditorScreen(document: doc, onSave: () async {})));
    await t.pumpAndSettle();
    expect(by('score-title'), findsOneWidget);
    expect(find.text('접힘'), findsNothing);
    expect(find.text('펼침'), findsNothing);
    expect(t.getCenter(find.text('크기')).dy, greaterThan(550));
    expect(find.text('악보 구성').hitTestable(), findsOneWidget);
    for (final name in ['정간 설정', '음정', '장단', '시김새', '악상기호', '정간 배열']) {
      expect(by('fold-$name').hitTestable(), findsOneWidget);
      expect(t.getCenter(by('fold-$name')).dx, lessThan(310));
    }
    await t.tap(find.text('장단'));
    await t.pumpAndSettle();
    expect(by('rhythm-search'), findsOneWidget);
    await t.tap(by('toggle-toolbox'));
    await t.pumpAndSettle();
    expect(by('fold-장단'), findsNothing);
    await t.tap(by('toggle-toolbox'));
    await t.pumpAndSettle();
    expect(by('rhythm-search'), findsOneWidget);
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    expect(by('primary-settings'), findsOneWidget);
    await t.tap(find.byTooltip('모두 접기'));
    await t.pumpAndSettle();
    await t.tap(find.text('인쇄 미리보기'));
    await t.pumpAndSettle();
    expect(by('proof-0'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('fold tools independently and restore panel state', (t) async {
    await setup(t);
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    await t.tap(by('fold-정간 설정'));
    await t.pumpAndSettle();
    expect(by('primary-settings'), findsNothing);
    expect(
        find.byWidgetPredicate(
            (w) => w is Icon && w.icon == Icons.chevron_right && w.size == 20),
        findsOneWidget);
    await t.tap(find.byTooltip('모두 접기'));
    await t.pumpAndSettle();
    expect(
        find.byWidgetPredicate(
            (w) => w is Icon && w.icon == Icons.chevron_right && w.size == 20),
        findsNWidgets(6));
    await t.tap(by('fold-장단'));
    await t.pumpAndSettle();
    expect(by('rhythm-search'), findsOneWidget);
    await t.tap(by('toggle-toolbox'));
    await t.pumpAndSettle();
    expect(by('fold-장단'), findsNothing);
    await cmd(t, LogicalKeyboardKey.backslash);
    expect(by('rhythm-search'), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (w) => w is Icon && w.icon == Icons.chevron_right && w.size == 20),
        findsNWidgets(5));
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    expect(by('primary-settings'), findsOneWidget);
  });
  testWidgets('preview current page, navigate without changing editor, escape',
      (t) async {
    await setup(t);
    await t.tap(by('add-page'));
    await t.pumpAndSettle();
    await t.tap(by('toggle-number'));
    await t.pumpAndSettle();
    await cmd(t, LogicalKeyboardKey.keyP);
    expect(by('proof-1'), findsOneWidget);
    expect(by('printed-number'), findsNothing);
    expect(by('drag-right-rule'), findsNothing);
    expect(by('cell-0-0-0'), findsNothing);
    await t.tap(find.byTooltip('미리보기 이전 쪽'));
    await t.pumpAndSettle();
    expect(by('proof-0'), findsOneWidget);
    expect(by('printed-number'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    await t.tap(find.text('인쇄 미리보기'));
    await t.pumpAndSettle();
    expect(by('proof-1'), findsOneWidget);
    await t.tap(find.byTooltip('미리보기 닫기'));
    await t.pumpAndSettle();
    expect(find.byTooltip('악보 편집'), findsOneWidget);
  });
}
