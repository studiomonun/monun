import 'score_model.dart';
import 'notation.dart';

/// All scores, thumbnails and design handles use the same page coordinates.
/// Systems are stacked from the top. Each starts at its right edge.
class ScoreGeometry {
  final JeongganScore score;
  final double width, height;
  PageStyle get style => score.style;
  ScoreGeometry(this.score, this.width, this.height);
  int get across => score.perLine;
  late final gaps = List.generate(across, (i) => style.widths[i] ?? style.gap);
  late final units = across + gaps.fold<double>(0, (a, b) => a + b);
  late final grid = width * (1 - style.outer - style.inner);
  late final band = grid * style.leading / (units + style.leading);
  late final end = grid - band;
  late final rule = end + band * style.rulePosition;
  late final marginEnd = style.hasTitle ? rule : width * (1 - style.outer);
  late final top = height * style.top;
  late final body = height * style.body;
  late final space = body * style.lineGap;
  late final lineHeight = body * style.lineFraction;
  late final beatHeight = lineHeight / score.rows;
  double lineTop(int line) => top + line * (lineHeight + space);
  int tracks(int line) => line == 0 ? style.rhythms.length : 0;
  double cell(int line) => end / (units + tracks(line) * 1.18);
  double rhythmLeft(int index) => end - cell(0) * (index * 1.18 + 1);
  double left(int line, int c) =>
      end -
      cell(line) *
          (tracks(line) * 1.18 +
              1 +
              c +
              gaps.take(c).fold<double>(0, (a, b) => a + b));
}
