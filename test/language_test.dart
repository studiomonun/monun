import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/language.dart';

void main() {
  testWidgets('All five languages display and changes update active labels',
      (t) async {
    addTearDown(() => language.value = 0);
    await t.pumpWidget(MaterialApp(home: LanguageStart(() {})));
    for (final name in languages) {
      expect(find.text(name), findsOneWidget);
    }
    await t
        .pumpWidget(const MaterialApp(home: Scaffold(body: UiLabel('새 악보'))));
    for (var i = 0; i < 5; i++) {
      language.value = i;
      await t.pump();
      expect(
          find.text(
              ['새 악보', 'New score', '新規楽譜', '新建乐谱', 'Nouvelle partition'][i]),
          findsOneWidget);
      expect(tr('黃'), '黃');
    }
  });
}
