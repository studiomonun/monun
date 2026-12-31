import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/language.dart';
import 'package:jeongganbo_studio/appearance.dart';

void main() {
  test('All locale rows and dynamic placeholder positions are complete', () {
    expect(translationCatalogProblems(), isEmpty);
  });

  testWidgets('German preference persists without changing the other locale IDs',
      (t) async {
    final dir = (await t.runAsync(() => Directory.systemTemp.createTemp('monun-language-')))!;
    addTearDown(() async {
      language.value = 0;
      await dir.delete(recursive: true);
    });
    final file = File('${dir.path}/language.txt');
    late BuildContext context;
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    await t.runAsync(() async {
      expect(languages.take(5), ['한국어', 'English', '日本語', '简体中文', 'Français']);
      await selectLanguage(context, languages.indexOf('Deutsch'), preferences: file);
      expect(await file.readAsString(), 'Deutsch');
      language.value = 0;
      expect(await loadLanguage(preferences: file), isTrue);
      expect(language.value, 5);
      expect(tr('새 악보'), 'Neue Partitur');
      expect(tr('黃'), '黃');
      expect(tr('“나의 악보” 악보의 모든 페이지를 삭제하시겠습니까?'), contains('나의 악보'));
      expect(tr('4열 5행'), 'Spalte 4 · Zeile 5');
      expect(tr('설치 파일 열기'), 'Installationsdatei öffnen');
    });
  });

  testWidgets('All six languages display and changes update active labels',
      (t) async {
    addTearDown(() => language.value = 0);
    await t.pumpWidget(MaterialApp(home: LanguageStart(() {})));
    for (final name in languages) {
      expect(find.text(name), findsOneWidget);
    }
    await t
        .pumpWidget(const MaterialApp(home: Scaffold(body: UiLabel('새 악보'))));
    for (var i = 0; i < languages.length; i++) {
      language.value = i;
      await t.pump();
      expect(
          find.text(
              ['새 악보', 'New score', '新規楽譜', '新建乐谱', 'Nouvelle partition', 'Neue Partitur'][i]),
          findsOneWidget);
      expect(tr('黃'), '黃');
    }
  });

  testWidgets('Somok theme description follows all six languages', (t) async {
    addTearDown(() => language.value = 0);
    language.value = 0;
    await t.pumpWidget(StudioAppearance(
        choice: StudioLook.somok,
        choose: (_) {},
        child: const MaterialApp(
            home: Scaffold(body: AppearanceButton()))));
    await t.tap(find.byKey(const ValueKey('appearance')));
    await t.pumpAndSettle();
    const expected = [
      '따뜻한 미색 지면과 차분한 갈색의 전통미',
      'Warm ivory and muted brown, inspired by tradition',
      '温かな生成りと落ち着いた茶色が織りなす伝統美',
      '温润的米白与沉静的棕色，呈现传统之美',
      'Ivoire chaleureux et brun doux, au charme traditionnel',
      'Warmes Elfenbein und gedecktes Braun, inspiriert von der Tradition'
    ];
    final tile = find.byKey(const ValueKey('look-somok'));
    for (var i = 0; i < languages.length; i++) {
      language.value = i;
      await t.pumpAndSettle();
      expect(find.descendant(of: tile, matching: find.text(expected[i])),
          findsOneWidget, reason: languages[i]);
    }
    expect(t.takeException(), isNull);
  });
}
