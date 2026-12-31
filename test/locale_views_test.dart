import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/language.dart';
import 'package:jeongganbo_studio/main.dart';
import 'package:jeongganbo_studio/collection_store.dart';
import 'package:jeongganbo_studio/editor_screen.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/appearance.dart';
import 'page_layout_test.dart' show makeScore, size;

void main() {
  test('Translation coverage, interpolation and user labels', () {
    addTearDown(() => language.value = 0);
    for (final row in translations.entries) {
      expect(row.value.length, languages.length - 1, reason: row.key);
      expect(row.value.every((v) => v.trim().isNotEmpty), isTrue,
          reason: row.key);
    }
    for (int i = 1; i < languages.length; i++) {
      language.value = i;
      for (final text in [
        '10박 · 2줄',
        '1 / 12 페이지',
        '음정',
        '첫 각  ·  3박 선택',
        '전체 문서 용지 설정',
        '정간 설정',
        '열기 전 악보 복사본',
        '현재 쪽',
        '2열 3행',
        '위치와 크기',
        '6박 자동 배치 · 3줄로 변경',
        '음원 출처',
        '오류 제보',
        '화면 테마',
        '검색 결과 17개'
      ]) {
        expect(tr(text), isNot(text), reason: text);
      }
      expect(tr('“추가” 악보의 모든 페이지를 삭제하시겠습니까?'), contains('추가'));
      expect(tr('4열 5행'), contains('5'));
      expect(tr('검색 결과 17개'), contains('17'));
      expect(tr('黃'), '黃');
    }
  });
  for (int locale = 1; locale < languages.length; locale++) {
    testWidgets('Library, help and editor in ${languages[locale]}', (t) async {
      size(t);
      language.value = locale;
      addTearDown(() => language.value = 0);
      await t.pumpWidget(JeongganboApp(store: MemoryCollectionStore()));
      await t.pumpAndSettle();
      expect(find.text(tr('새 악보')), findsWidgets);
      await t.tap(find.byKey(const ValueKey('new-document')));
      await t.pumpAndSettle();
      expect(find.text(tr('새 악보 설정')), findsWidgets);
      await t.tap(find.byTooltip(tr('도움말')));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const ValueKey('help-search')), tr('텍스트 입력'));
      await t.pumpAndSettle();
      expect(find.textContaining(tr('텍스트 입력')), findsWidgets);
      await t.pumpWidget(StudioAppearance(
          choice: StudioLook.somok,
          choose: (_) {},
          child: MaterialApp(
              home: EditorScreen(
                  document: ScoreDocument(
                      id: 't',
                      title: '악보',
                      paper: const PaperSpec(),
                      pages: [makeScore()]),
                  onSave: () async {}))));
      await t.pumpAndSettle();
      for (final w in [400, 540, 765, 800, 960, 1050, 1200]) {
        t.view.physicalSize = Size(w.toDouble(), 720);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: '$w');
      }
    });
  }
}
