import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/main.dart';
import 'package:jeongganbo_studio/appearance.dart';
import 'package:jeongganbo_studio/collection_store.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/score_model.dart';
import 'package:jeongganbo_studio/sheet.dart';
import 'entry_test.dart' show by;

void main() {
  test(
      'Device appearance persists separately and invalid settings fall back safely',
      () async {
    final dir = await Directory.systemTemp.createTemp('studio-look');
    addTearDown(() => dir.delete(recursive: true));
    final prefs = AppearanceStore(directory: dir);
    expect(await prefs.read(), StudioLook.somok);
    final store = LocalCollectionStore(directory: dir);
    await store.save(ScoreCollection());
    final collection = File('${dir.path}/JeongganboStudio/collection-v1.json');
    final before = await collection.readAsString();
    await Future.wait(
        [prefs.write(StudioLook.baek), prefs.write(StudioLook.muk)]);
    expect(await AppearanceStore(directory: dir).read(), StudioLook.muk);
    await File('${dir.path}/JeongganboStudio/appearance-v1.txt')
        .writeAsString('unknown');
    expect(await prefs.read(), StudioLook.somok);
    expect(await collection.readAsString(), before);
  });

  Future<void> choose(WidgetTester t, String choice) async {
    await t.tap(by('appearance'));
    await t.pumpAndSettle();
    await t.ensureVisible(by('look-$choice'));
    await t.pumpAndSettle();
    await t.tap(by('look-$choice'));
    await t.pumpAndSettle();
  }

  void size(WidgetTester t, Size value) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = value;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets(
      'Appearance switches in place and preserves pending pitch and undo',
      (t) async {
    size(t, const Size(800, 600));
    final store = MemoryCollectionStore();
    final saved = <StudioLook>[];
    await t.pumpWidget(JeongganboApp(
        store: store,
        saveLook: (v) async {
          saved.add(v);
        }));
    await t.pumpAndSettle();
    expect(find.text('모눈 설정'), findsNothing);
    expect(by('appearance'), findsOneWidget);
    expect(find.byTooltip('모눈 설정'), findsOneWidget);
    await choose(t, 'baek');
    await t.tap(by('new-document'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, '기억할 곡');
    await choose(t, 'muk');
    expect(find.text('기억할 곡'), findsWidgets);
    expect(by('create-document').hitTestable(), findsOneWidget);
    await t.tap(by('create-document'));
    await t.pumpAndSettle();
    await t.tap(by('note-黃'));
    await t.pumpAndSettle();
    await t.enterText(by('pitch-input'), '청협종');
    await choose(t, 'somok');
    expect(t.widget<TextField>(by('pitch-input')).controller!.text, '청협종');
    expect(saved, [StudioLook.baek, StudioLook.muk, StudioLook.somok]);
    expect(
        (await store.load())
            .documents
            .single
            .pages
            .first
            .cells
            .first
            .first
            .timeline()
            .first
            .note
            .text,
        "黃");
    await t.tap(find.byTooltip('실행 취소'));
    await t.pumpAndSettle();
    expect(
        (await store.load())
            .documents
            .single
            .pages
            .first
            .cells
            .first
            .first
            .hasContent,
        isFalse);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'Dark mode retains light paper, dark page numbers and white proof',
      (t) async {
    size(t, const Size(1180, 800));
    final store = MemoryCollectionStore();
    await store.save(ScoreCollection(documents: [
      ScoreDocument(
          id: 'test',
          title: '묵 테스트',
          paper: const PaperSpec(),
          pages: [JeongganScore.empty()])
    ]));
    await t
        .pumpWidget(JeongganboApp(store: store, initialLook: StudioLook.muk));
    await t.pumpAndSettle();
    await t.tap(find.text('묵 테스트'));
    await t.pumpAndSettle();
    Color paper() =>
        (t.widget<SizedBox>(by('physical-paper')).child! as ColoredBox).color;
    expect(paper(), StudioPalette.muk.paper);
    expect(t.widget<Text>(by('printed-number')).style!.color, sheetInk);
    await t.tap(find.text('인쇄 미리보기'));
    await t.pumpAndSettle();
    expect(t.widget<ScoreSheet>(by('proof-0')).proof, isTrue);
    expect(paper(), Colors.white);
    await t.tap(find.byTooltip('미리보기 닫기'));
    await t.pumpAndSettle();
    expect(paper(), StudioPalette.muk.paper);
    await choose(t, 'baek');
    expect(paper(), Colors.white);
    await choose(t, 'somok');
    expect(paper(), StudioPalette.somok.paper);
    expect(t.takeException(), isNull);
  });
  testWidgets('System mode follows platform brightness without replacing form',
      (t) async {
    size(t, const Size(800, 600));
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await t.pumpWidget(JeongganboApp(
        store: MemoryCollectionStore(), initialLook: StudioLook.system));
    await t.pumpAndSettle();
    expect(t.element(by('appearance')).studio, StudioPalette.baek);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await t.pumpAndSettle();
    expect(t.element(by('appearance')).studio, StudioPalette.muk);
    await choose(t, 'somok');
    expect(t.element(by('appearance')).studio, StudioPalette.somok);
  });
  testWidgets(
      'Adaptive editor can resize with all sections, preserving theme and pitch',
      (t) async {
    size(t, const Size(800, 600));
    final store = MemoryCollectionStore();
    await store.save(ScoreCollection(documents: [
      ScoreDocument(
          id: 'test',
          title: '축소 테스트',
          paper: const PaperSpec(),
          pages: [JeongganScore.empty()])
    ]));
    await t
        .pumpWidget(JeongganboApp(store: store, initialLook: StudioLook.muk));
    await t.pumpAndSettle();
    await t.tap(find.text('축소 테스트'));
    await t.pumpAndSettle();
    await t.tap(by('note-黃'));
    await t.pumpAndSettle();
    for (final name in ['정간 설정', '음정', '장단', '시김새', '악상기호', '정간 배열']) {
      expect(by('fold-$name').hitTestable(), findsOneWidget);
    }
    await t.tap(find.byTooltip('모두 펼치기'));
    await t.pumpAndSettle();
    for (final width in [720, 980, 1200, 1440, 800, 520, 390, 800]) {
      t.view.physicalSize = Size(width.toDouble(), 670);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.widget<TextField>(by('pitch-input')).controller!.text, '黃');
    }
  });
}
