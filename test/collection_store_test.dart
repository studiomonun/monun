import 'dart:io';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/gap_marks.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/collection_store.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/score_model.dart';

void main() {
  test('multi-line score, title, drum and ornaments survive reopening',
      () async {
    final dir = await Directory.systemTemp.createTemp('studio-layout-');
    addTearDown(() => dir.delete(recursive: true));
    final style = PageStyle.blank()
      ..lines = 3
      ..toggleTitle(true, '연습')
      ..rhythms.add({0: '\ue010', 4: '\ue012'})
      ..groups = [3, 3];
    final page = JeongganScore.empty(rows: 6, columns: 5, layout: style);
    page.cells[3][14].text = '林';
    page.gapMarks.add(const GapMark(10, 2, waveSymbol, span: 2));
    final store = LocalCollectionStore(directory: dir);
    await store.save(ScoreCollection(documents: [
      ScoreDocument(
          id: 'abc', title: '연습', paper: const PaperSpec(), pages: [page])
    ]));
    final doc =
        (await LocalCollectionStore(directory: dir).load()).documents.single;
    final result = doc.pages.single;
    expect(result.style.songBox!.text, '연습');
    expect(result.style.rhythms.single[4], '\ue012');
    expect(result.cells[3][14].text, '林');
    expect(result.gapMarks.single.span, 2);
    expect(result.perLine, 5);
    expect(result.style.lines, 3);
    result.style.toggleTitle(false, '연습');
    expect(result.style.leading, .6);
  });

  test(
    'local collection survives reopening and serializes consecutive writes',
    () async {
      final dir = await Directory.systemTemp.createTemp('jeongganbo-test');
      addTearDown(() => dir.delete(recursive: true));
      final store = LocalCollectionStore(directory: dir);
      final collection = await store.load();
      expect(collection.documents, isEmpty);
      final folder = ScoreFolder(id: 'folder', name: '대금');
      collection.folders.add(folder);
      final doc = ScoreDocument(
        id: 'test',
        folderId: folder.id,
        title: '타령',
        paper: const PaperSpec(kind: PaperKind.b3),
        pages: [JeongganScore.empty(title: '타령')],
      );
      collection.documents.add(doc);
      final first = store.save(collection);
      doc.pages.first.cells.first.first.text = '黃';
      final second = store.save(collection);
      await Future.wait([first, second]);
      final loaded = await LocalCollectionStore(directory: dir).load();
      expect(loaded.folders.single.name, '대금');
      expect(loaded.documents.single.pages.first.cells.first.first.text, '黃');
      expect(loaded.documents.single.paper.kind, PaperKind.b3);
    },
  );
}
