import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/text_tools.dart';
import 'package:jeongganbo_studio/documents_screen.dart';
import 'package:jeongganbo_studio/collection_store.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'entry_test.dart' show setup, by;

class Store implements CollectionStore {
  final data = ScoreCollection();
  @override
  Future<ScoreCollection> load() async => data;
  @override
  Future<void> save(ScoreCollection collection) async {}
}

Future<void> cmd(WidgetTester t, LogicalKeyboardKey key,
    [bool shift = false]) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(key);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await t.pumpAndSettle();
}

void main() {
  const z = LogicalKeyboardKey.keyZ;
  testWidgets('entry undo plus duplicate, zoom and redo', (t) async {
    await setup(t);
    await t.tap(by('cell-0-0-0'));
    await t.pumpAndSettle();
    t.testTextInput.enterText('중청태');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    Finder note() => find.descendant(
        of: by('cell-0-0-0'), matching: find.text('㳲', findRichText: true));
    expect(note(), findsOneWidget);
    await cmd(t, z);
    expect(note(), findsNothing);
    await cmd(t, z, true);
    expect(note(), findsOneWidget);
    await cmd(t, LogicalKeyboardKey.keyD);
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    await cmd(t, z);
    expect(find.text('1 / 1 페이지'), findsOneWidget);
    await cmd(t, z, true);
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    await cmd(t, LogicalKeyboardKey.equal);
    expect(find.text('110%'), findsOneWidget);
    await cmd(t, LogicalKeyboardKey.digit0);
    expect(find.text('100%'), findsOneWidget);
  });
  testWidgets('text and format undo stay local', (t) async {
    await setup(t);
    await t.tap(find.text('텍스트 입력'));
    await t.pumpAndSettle();
    await t.enterText(by('caption-input'), '대금');
    bool bold() => t.widget<CaptionView>(find.byType(CaptionView).last).b.bold;
    final initial = bold();
    await cmd(t, LogicalKeyboardKey.keyB);
    expect(bold(), !initial);
    await cmd(t, z);
    expect(bold(), initial);
    await cmd(t, z, true);
    expect(bold(), !initial);
    await cmd(t, z);
    await cmd(t, z);
    expect(find.text('대금'), findsNothing);
  });
  testWidgets('designer groups undo redo', (t) async {
    await setup(t, design: true);
    await t.tap(by('more-groups'));
    await t.pumpAndSettle();
    expect(by('boundary-0'), findsOneWidget);
    await cmd(t, z);
    expect(by('boundary-0'), findsNothing);
    await cmd(t, z, true);
    expect(by('boundary-0'), findsOneWidget);
  });
  testWidgets('new score and document shortcuts', (t) async {
    final store = Store();
    await t.pumpWidget(MaterialApp(home: DocumentsScreen(store: store)));
    await t.pumpAndSettle();
    await cmd(t, LogicalKeyboardKey.keyN);
    expect(find.text('새 악보 설정'), findsOneWidget);
    final title = find.byType(TextFormField).first;
    await t.enterText(title, '창작곡');
    await cmd(t, z);
    expect(find.text('새 정간보'), findsWidgets);
    await cmd(t, z, true);
    expect(find.text('창작곡'), findsWidgets);
    await t.pageBack();
    await t.pumpAndSettle();
    await cmd(t, LogicalKeyboardKey.keyN, true);
    await t.enterText(find.byType(TextFormField).last, '폴더');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(store.data.folders.length, 1);
    await cmd(t, z);
    expect(store.data.folders, isEmpty);
    await cmd(t, z, true);
    expect(store.data.folders.length, 1);
  });
}
