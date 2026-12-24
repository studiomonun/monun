import 'dart:convert';

import '../lib/score_model.dart';

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

void main() {
  final score = JeongganScore.empty(rows: 2, columns: 2);
  final root = score.cells[0][0];
  root.text = '黃';
  root.ornaments.add(
    const Ornament(
      id: 'tteoi_e088',
      name: '니레표',
      text: '\uE088',
      side: OrnamentSide.left,
    ),
  );
  root.setParts(3, depth: 0);
  check(root.children[0].text == '黃', 'split preserves original note');
  check(root.children[0].ornaments.length == 1, 'split preserves ornament');
  root.children[0].setParts(2, depth: 1);
  root.children[1].setParts(3, depth: 1);
  check(root.durationAt([0, 1]).toString() == '1/6', 'half of a third');
  check(root.durationAt([1, 2]).toString() == '1/9', 'third of a third');
  check(root.durationAt([2]).toString() == '1/3', 'unsplit third');
  final leaves = root.timeline().toList();
  check(leaves.length == 6, 'mixed: 2+3+1 leaves');
  check(
    leaves.map((n) => n.start.toString()).join(',') == '0,1/6,1/3,4/9,5/9,2/3',
    'exact chronological onset',
  );
  final sum = leaves.fold<BeatFraction>(
    BeatFraction.zero,
    (x, y) => x + y.duration,
  );
  check(sum.toString() == '1', 'all durations sum to one beat');
  root.children[0].children[1].text = '林';
  root.children[1].children[2].text = '仲';
  root.children[1].children[2].ornaments.add(
    const Ornament(id: 'tteoi_e06a', name: '니나표', text: '\uE06A'),
  );
  check(
    root.children[0].discardedFilledLeaves(1) == 1,
    'merge warns about lost note',
  );
  var protected = false;
  try {
    root.children[0].setParts(1, depth: 1);
  } on StateError {
    protected = true;
  }
  check(protected, 'merge requires permission when dropping data');
  final restored = JeongganScore.fromJson(
    jsonDecode(jsonEncode(score.toJson())),
  );
  check(restored.cells[0][0].at([1, 2]).text == '仲', 'v2 roundtrip');
  check(
    restored.cells[0][0].at([1, 2]).ornaments.single.text == '\uE06A',
    'v2 ornament roundtrip',
  );
  check(
    restored.cells[0][0].durationAt([1, 2]).toString() == '1/9',
    'v2 subdivision roundtrip',
  );
  final old = JeongganScore.fromJson({
    'format': 'jeongganbo-studio',
    'version': 1,
    'title': '기존',
    'rows': 1,
    'columns': 2,
    'cells': [
      ['黃', '林'],
    ],
  });
  check(old.cells[0][1].isLeaf && old.cells[0][1].text == '林', 'v1 migration');
  check(
    restored.resized(3, 3).cells[0][0].at([1, 2]).text == '仲',
    'resize preserves subdivision',
  );
  root.children[0].setParts(1, depth: 1, allowDiscard: true);
  check(
    root.children[0].text == '黃',
    'confirmed merge preserves first filled note',
  );
  check(
    root.children[0].ornaments.single.text == '\uE088',
    'confirmed merge preserves first ornament',
  );
  check(root.layoutUnits().width == 3, 'horizontal subbeat layout');
  try {
    BeatNode.fromJson({
      'children': [
        {'text': 'a'},
        {'text': 'b'},
        {'text': 'c'},
        {'text': 'd'},
      ],
    }, depth: 1);
    throw StateError('invalid branch accepted');
  } on FormatException {
    /* expected */
  }
  print(
    'All score model checks passed: 1/6 + 1/9, timing, independent ornaments, loss protection, JSON migration.',
  );
}
