import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/score_model.dart';

void main() {
  for (final count in [4, 6, 9]) {
    test('Nested $count-way subdivision survives serialization', () {
      final root = BeatNode(text: '黃');
      root.setParts(2, depth: 0);
      root.at([0]).setParts(count, depth: 1);
      final restored = BeatNode.fromJson(root.toJson());
      expect(restored.at([0]).parts, count);
      expect(restored.at([0, 0]).text, '黃');
      expect(restored.leafCount, count + 1);
      final duration = restored.durationAt([0, 0]);
      expect(duration.numerator, 1);
      expect(duration.denominator, 2 * count);
    });
  }
  test('Nested merge protects populated notes', () {
    final root = BeatNode();
    root.setParts(2, depth: 0);
    final child = root.at([0]);
    child.setParts(9, depth: 1);
    child.at([0]).text = '黃';
    child.at([8]).text = '太';
    expect(() => child.setParts(1, depth: 1), throwsStateError);
    expect(child.parts, 9);
    child.setParts(1, depth: 1, allowDiscard: true);
    expect(child.text, '黃');
  });
}
