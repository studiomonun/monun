import 'notation.dart';
import 'score_geometry.dart';
import 'appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'score_model.dart';

/// All coordinates are relative to the printable area, excluding the footer.
class Placement {
  final Rect rect;
  final double? x, y;
  const Placement(this.rect, this.x, this.y);
}

Placement alignFrame(JeongganScore score, int index, Rect raw, Size page,
    {bool resize = false,
    bool snap = true,
    bool collectGuides = true,
    bool fromLeft = false,
    bool fromTop = false}) {
  // A free drag can explicitly skip alignment candidates. With snapping off
  // but guides enabled, preserve the original non-magnetic guide behavior.
  if (!snap && !collectGuides) {
    final min = index < 0 ? .20 : .01;
    final w = raw.width.clamp(min, 1.0).toDouble();
    final h = raw.height.clamp(min, 1.0).toDouble();
    return Placement(Rect.fromLTWH(
        raw.left.clamp(0.0, 1 - w).toDouble(),
        raw.top.clamp(0.0, 1 - h).toDouble(), w, h), null, null);
  }
  final s = score.style;
  final xs = <double>[0, .5, 1, .25, .75], ys = <double>[0, .5, 1, .25, .75];
  for (var i = 0; i < s.boxes.length; i++) {
    if (i == index) continue;
    final b = s.boxes[i];
    xs.addAll([b.x, b.x + b.w / 2, b.x + b.w]);
    ys.addAll([b.y, b.y + b.h / 2, b.y + b.h]);
  }
  if (index >= 0) {
    final width = s.width * (1 - s.inner - s.outer);
    final top = s.y + s.height * s.top;
    final height = s.height * s.body;
    xs.addAll(
        [s.x, s.x + s.width / 2, s.x + s.width, s.x + s.width * (1 - s.outer)]);
    ys.addAll([s.y, s.y + s.height / 2, s.y + s.height]);
    final g = ScoreGeometry(score, s.width, s.height);
    xs.addAll([s.x + width, s.x + g.end, s.x + g.rule]);
    ys.addAll([(s.y + top) / 2, top + height + s.bottom * s.height / 2]);
    for (int k = 0; k < s.lines; k++) {
      final cw = g.cell(k);
      for (int c = 0; c < g.across; c++) {
        final x = s.x + g.left(k, c);
        xs.addAll([x, x + cw * .5, x + cw, x - g.gaps[c] * cw * .5]);
      }
      for (int r = 0; r <= score.rows; r++) {
        final y = s.y + g.lineTop(k) + r * g.beatHeight;
        ys.add(y);
        if (r < score.rows) ys.add(y + g.beatHeight / 2);
      }
      if (k > 0) ys.add(s.y + g.lineTop(k) - g.space * .5);
    }
  }
  (double, double, double?) axis(
      double origin, double length, List<double> lines, double extent) {
    final min = index < 0 ? .20 : .01;
    if (resize) {
      length = length.clamp(min, 1 - origin + 1e-12).toDouble();
    } else {
      origin = origin.clamp(0.0, 1 - length).toDouble();
    }
    double? guide;
    double best = 4 / extent;
    double correction = 0;
    for (final line in lines) {
      for (final point in [
        if (!resize) origin + length / 2,
        if (!resize) origin,
        origin + length
      ]) {
        final d = line - point;
        if (d.abs() >= best) continue;
        if ((!resize && origin + d < -1e-10) ||
            origin + length + d > 1 + 1e-10 ||
            (resize && length + d < min)) continue;
        best = d.abs();
        correction = d;
        guide = line;
      }
    }
    if (snap) {
      if (resize) {
        length += correction;
      } else {
        origin += correction;
      }
    }
    length = length.clamp(min, 1.0).toDouble();
    return (origin.clamp(0.0, 1 - length).toDouble(), length, guide);
  }

  (double, double, double?) edge(double origin, double length,
      List<double> points, double extent, bool reverse) {
    if (!reverse) return axis(origin, length, points, extent);
    final (start, size, line) = axis(
        1 - origin - length, length, [for (final p in points) 1 - p], extent);
    return (1 - start - size, size, line == null ? null : 1 - line);
  }

  final x = edge(raw.left, raw.width, xs, page.width, fromLeft);
  final y = edge(raw.top, raw.height, ys, page.height, fromTop);
  return Placement(Rect.fromLTWH(x.$1, y.$1, x.$2, y.$2), x.$3, y.$3);
}

class GuideOverlay extends StatelessWidget {
  final Placement position;
  const GuideOverlay(this.position, {super.key});
  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth, h = c.maxHeight, r = position.rect;
        return Stack(children: [
          for (final n in [.25, .5, .75]) ...[
            Positioned(
                left: n * w - .4,
                top: 0,
                bottom: 0,
                width: .8,
                child: const ColoredBox(color: guideInk)),
            Positioned(
                top: n * h - .4,
                left: 0,
                right: 0,
                height: .8,
                child: const ColoredBox(color: guideInk))
          ],
          Positioned(
              left: r.left * w,
              top: r.top * h,
              width: r.width * w,
              height: r.height * h,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      border: Border.all(color: sheetAccent, width: 1.2)))),
          if (position.x != null)
            Positioned(
                left: position.x! * w - .65,
                top: 0,
                bottom: 0,
                width: 1.3,
                child: const ColoredBox(color: snapInk)),
          if (position.y != null)
            Positioned(
                top: position.y! * h - .65,
                left: 0,
                right: 0,
                height: 1.3,
                child: const ColoredBox(color: snapInk)),
        ]);
      }));
}

/// Free a tall title from its original full-height column on first drag.
bool isTallTitle(CaptionBox b) =>
    (b.role == '대곡명란' || b.role == '악곡명란') && b.h > .50 && !b.frame;

Rect textBounds(CaptionBox b, Size page, {bool shrinkOnly = false}) {
  final lines = b.text.split('\n');
  final n = lines.fold<int>(
      1, (k, l) => k > l.characters.length ? k : l.characters.length);
  final along =
      (b.size * (b.vertical ? b.lineHeight : 1.08) + b.spacing) * n + 7;
  final across =
      (b.size * (b.vertical ? 1.22 : b.lineHeight)) * lines.length + 6;
  final width = ((b.vertical ? across : along) / page.width)
      .clamp(.01, shrinkOnly ? b.w : 1.0)
      .toDouble();
  final height = ((b.vertical ? along : across) / page.height)
      .clamp(.01, shrinkOnly ? b.h : 1.0)
      .toDouble();
  return Rect.fromCenter(
      center: Offset(b.x + b.w / 2, b.y + b.h / 2),
      width: width,
      height: height);
}

