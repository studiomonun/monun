import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/main.dart';
import 'package:jeongganbo_studio/collection_store.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/score_model.dart';

void main() {
  testWidgets('editor starts and supports mixed 1/6 and 1/9 divisions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final doc = ScoreDocument(
      id: 'test',
      title: '새 정간보',
      paper: const PaperSpec(kind: PaperKind.a4),
      pages: [JeongganScore.empty()],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: EditorScreen(document: doc, onSave: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('악보 편집'), findsOneWidget);
    await tester.tap(find.byTooltip('모두 펼치기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('primary-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('primary-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('apply-primary')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('split-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cell-0-0-0.1')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('cell-0-0-1')));
    await tester.tap(find.byKey(const ValueKey('cell-0-0-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('split-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cell-0-0-1.2')), findsOneWidget);
    expect(find.textContaining('1/9박'), findsWidgets);
    final note = find.byKey(const ValueKey('note-黃'));
    await tester.ensureVisible(note);
    await tester.tap(note);
    await tester.pumpAndSettle();
    expect(find.text('黃', findRichText: true), findsWidgets);
    final search = find.byKey(const ValueKey('ornament-search'));
    await tester.ensureVisible(search);
    await tester.enterText(search, '니레표');
    await tester.pumpAndSettle();
    final sigimsae = find.byKey(const ValueKey('symbol-tteoi_e088'));
    await tester.ensureVisible(sigimsae);
    await tester.tap(sigimsae);
    await tester.pumpAndSettle();
    expect(find.text('\uE088黃', findRichText: true), findsOneWidget);
  });

  testWidgets(
    'new document workflow, fixed physical paper and page persistence',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryCollectionStore();
      await tester.pumpWidget(JeongganboApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('내 문서'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new-folder')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '대금');
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('대금'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('new-document')));
      await tester.pumpAndSettle();
      expect(find.text('새 악보 설정'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('paper-kind')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('B4 (JIS) · 257 × 364 mm').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('가로'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('create-document')));
      await tester.tap(find.byKey(const ValueKey('create-document')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byTooltip('악보 편집'), findsOneWidget);
      final page = tester.widget<SizedBox>(
        find.byKey(const ValueKey('physical-paper')),
      );
      expect(page.width, closeTo(364 * PaperSpec.pointsPerMm, .001));
      expect(page.height, closeTo(257 * PaperSpec.pointsPerMm, .001));
      await tester.tap(find.byKey(const ValueKey('add-page')));
      await tester.pumpAndSettle();
      final saved = await store.load();
      expect(saved.documents.single.pages.length, 2);
      expect(saved.documents.single.folderId, saved.folders.single.id);
      expect(saved.documents.single.paper.landscape, true);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey("save-exit")), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey("save-exit")));
      await tester.pumpAndSettle();
      expect(find.text('새 정간보'), findsWidgets);
      await tester.tap(find.text('새 정간보').last);
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 페이지'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
