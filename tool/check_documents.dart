import 'dart:convert';

import '../lib/document_model.dart';
import '../lib/score_model.dart';

void check(bool result, String message) {
  if (!result) throw StateError(message);
}

void main() {
  int checked = 0;
  for (final kind in PaperKind.values) {
    for (final landscape in [true, false]) {
      for (final margin in [5.0, 15.0, 30.0]) {
        final paper = PaperSpec(
          kind: kind,
          landscape: landscape,
          marginMm: margin,
        );
        for (final rows in [1, 4, 12, 32]) {
          for (final columns in [1, 6, 16, 32]) {
            final score = JeongganScore.empty(rows: rows, columns: columns);
            final root = score.cells.first.first;
            root.setParts(9, depth: 0);
            root.children.first.setParts(3, depth: 1);
            root.children.first.children.first.setParts(3, depth: 2);
            final fit = PageLayout.fit(paper, score);
            check(
              fit.cellWidth > 0 && fit.cellHeight > 0,
              'positive cell size',
            );
            check(
              fit.cellWidth * columns <= paper.contentWidth + 1e-8,
              'width overflow',
            );
            check(
              fit.cellHeight * rows + PageLayout.header + PageLayout.footer <=
                  paper.contentHeight + 1e-8,
              'height overflow',
            );
            checked++;
          }
        }
      }
    }
  }
  final root = ScoreFolder(id: 'f1', name: '대금');
  final sub = ScoreFolder(id: 'f2', name: '정악', parentId: root.id);
  final page = JeongganScore.empty(title: '타령');
  page.cells.first.first.text = '黃';
  page.cells.first.first.ornaments.add(
    const Ornament(id: 'tteoi_e088', name: '니레표', text: '\uE088'),
  );
  final doc = ScoreDocument(
    id: 'doc',
    folderId: sub.id,
    title: '타령',
    paper: const PaperSpec(kind: PaperKind.b4, landscape: true),
    pages: [
      page,
      JeongganScore.empty(title: '타령'),
    ],
    defaultParts: 3,
  );
  final collection = ScoreCollection(folders: [root, sub], documents: [doc]);
  final result = ScoreCollection.fromJson(
    jsonDecode(jsonEncode(collection.toJson())),
  );
  check(result.documents.single.pages.length == 2, 'page count');
  check(result.documents.single.paper.widthMm == 364, 'B4 landscape');
  check(result.documents.single.defaultParts == 3, 'initial subdivision');
  check(
    result
            .documents
            .single
            .pages
            .first
            .cells
            .first
            .first
            .ornaments
            .single
            .text ==
        '\uE088',
    'ornament round trip',
  );
  check(result.documents.single.folderId == 'f2', 'folder relationship');
  check(result.folders.last.parentId == 'f1', 'nested folder');
  print('PASS: $checked paper-fit cases, collection and multipage round-trip.');
}
