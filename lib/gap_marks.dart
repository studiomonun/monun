import 'language.dart';
import 'design_handles.dart';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'appearance.dart';
import 'score_model.dart';

const waveSymbol = Ornament(
    id: GapMark.waveId,
    name: '요성 물결선',
    text: '∿',
    side: OrnamentSide.right,
    scale: .85);

class GapTools {
  final Ornament? pending;
  final void Function(int lane, int row) choose;
  final ValueChanged<GapMark> place;
  final ValueChanged<int> edit;
  final void Function(int index, GapMark next) move;
  const GapTools(
      {required this.pending,
      required this.choose,
      required this.place,
      required this.edit,
      required this.move});
}

/// Uses the very same column edges as the printed sheet. Coordinates are local
/// to the score frame; page scaling, margins and zoom are handled by Flutter.
class GapLayer extends StatefulWidget {
  final Map<int, Rect> lanes;
  final JeongganScore score;
  final GapTools? tools;
  const GapLayer(
      {super.key, required this.lanes, required this.score, this.tools});
  @override
  State<GapLayer> createState() => _GapLayerState();
}

class _GapLayerState extends State<GapLayer> {
  int? moving;
  GapMark? preview;
  int? anchor;
  int count(int lane) => lane > 0
      ? widget.score.style.countAt(lane - 1, widget.score.rows)
      : widget.score.rows;
  Rect frame(GapMark m) {
    final box = widget.lanes[m.lane]!;
    final height = box.height / count(m.lane);
    return Rect.fromLTWH(
        box.left, box.top + height * m.row, box.width, height * m.span);
  }

  int rowAt(double y, Rect rect, int rows) =>
      ((y - rect.top) * rows / rect.height).floor().clamp(0, rows - 1).toInt();
  @override
  void didUpdateWidget(GapLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score ||
        oldWidget.tools?.pending != widget.tools?.pending ||
        widget.tools == null) {
      moving = null;
      preview = null;
      anchor = null;
    }
  }

  void reset() {
    if (mounted)
      setState(() {
        moving = null;
        preview = null;
        anchor = null;
      });
  }

  void dragSymbol(DragUpdateDetails d) {
    if (moving == null) return;
    final current = widget.score.gapMarks[moving!];
    final point = (context.findRenderObject()! as RenderBox)
        .globalToLocal(d.globalPosition);
    GapMark? next;
    for (final lane in widget.lanes.entries) {
      if (!lane.value.contains(point)) continue;
      final rows = count(lane.key);
      if (current.span > rows) continue;
      final row = (rowAt(point.dy, lane.value, rows) - (anchor ?? 0))
          .clamp(0, rows - current.span)
          .toInt();
      next = current.copyWith(lane: lane.key, row: row);
      break;
    }
    setState(() => preview = next);
  }

  Widget strip(int lane, Rect rect, GapTools actions) {
    final pending = actions.pending;
    int at(Offset p) => rowAt(p.dy + rect.top, rect, count(lane));
    final wave = pending?.id == GapMark.waveId;
    return Positioned.fromRect(
        rect: rect,
        child: MouseRegion(
            opaque: pending != null,
            hitTestBehavior: pending != null
                ? HitTestBehavior.opaque
                : HitTestBehavior.translucent,
            cursor: pending == null
                ? MouseCursor.defer
                : SystemMouseCursors.precise,
            child: GestureDetector(
              key: ValueKey('gap-$lane'),
              behavior: pending == null
                  ? HitTestBehavior.translucent
                  : HitTestBehavior.opaque,
              onSecondaryTapUp: (d) =>
                  actions.choose(lane, at(d.localPosition)),
              onLongPressStart: pending == null
                  ? (d) => actions.choose(lane, at(d.localPosition))
                  : null,
              onTapUp: pending == null
                  ? null
                  : (d) => actions
                      .place(GapMark(lane, at(d.localPosition), pending)),
              dragStartBehavior: DragStartBehavior.down,
              onVerticalDragStart: !wave
                  ? null
                  : (d) {
                      anchor = at(d.localPosition);
                      setState(
                          () => preview = GapMark(lane, anchor!, pending!));
                    },
              onVerticalDragUpdate: !wave
                  ? null
                  : (d) {
                      if (anchor == null) return;
                      final r = at(d.localPosition);
                      setState(() => preview = GapMark(
                          lane, math.min(r, anchor!), pending!,
                          span: (r - anchor!).abs() + 1));
                    },
              onVerticalDragCancel: wave ? reset : null,
              onVerticalDragEnd: !wave
                  ? null
                  : (_) {
                      final mark = preview;
                      reset();
                      if (mark != null) actions.place(mark);
                    },
              child: pending == null
                  ? null
                  : const ColoredBox(color: Color(0x26b67636)),
            )));
  }

  Widget placed(int index) {
    final mark = widget.score.gapMarks[index], actions = widget.tools;
    final bounds = frame(mark);
    Widget view = GapGlyph(mark, key: ValueKey('gap-mark-$index'));
    if (actions != null) {
      view = MouseRegion(
          cursor: movePointer(moving == index),
          child: Tooltip(
              message: trMaybe('${mark.symbol.name} · 클릭하여 편집, 끌어서 이동'),
              triggerMode: TooltipTriggerMode.manual,
              child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => actions.edit(index),
                  onSecondaryTap: () => actions.edit(index),
                  dragStartBehavior: DragStartBehavior.down,
                  onPanStart: (d) => setState(() {
                        moving = index;
                        anchor =
                            (d.localPosition.dy / bounds.height * mark.span)
                                .floor()
                                .clamp(0, mark.span - 1)
                                .toInt();
                        preview = mark;
                      }),
                  onPanUpdate: dragSymbol,
                  onPanEnd: (_) {
                    final next = preview;
                    reset();
                    if (next != null &&
                        (next.row != mark.row || next.lane != mark.lane))
                      actions.move(index, next);
                  },
                  onPanCancel: reset,
                  child: Opacity(
                      opacity: moving == index ? 0.25 : 1, child: view))));
    }
    return Positioned.fromRect(
        rect: bounds,
        child: actions == null ? IgnorePointer(child: view) : view);
  }

  @override
  Widget build(BuildContext context) {
    final actions = widget.tools;
    return MediaQuery(
        data: MediaQuery.of(context).copyWith(
            gestureSettings: const DeviceGestureSettings(touchSlop: 2)),
        child: Stack(children: [
          if (actions != null)
            for (final lane in widget.lanes.entries)
              strip(lane.key, lane.value, actions),
          for (int i = 0; i < widget.score.gapMarks.length; i++)
            if (!widget.score.gapMarks[i].isBreath && widget.lanes.containsKey(widget.score.gapMarks[i].lane))
              placed(i),
          if (preview != null && widget.lanes.containsKey(preview!.lane))
            Positioned.fromRect(
                rect: frame(preview!),
                child: IgnorePointer(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: context.studio.selection,
                            border: Border.all(color: sheetAccent)),
                        child: GapGlyph(preview!))))
        ]));
  }
}

class GapGlyph extends StatelessWidget {
  final GapMark mark;
  final Color color;
  const GapGlyph(this.mark, {super.key, this.color = sheetInk});
  @override
  Widget build(BuildContext context) {
    final scale = mark.symbol.scale;
    return Semantics(
        label: '${mark.symbol.name}, ${mark.row + 1}행, ${mark.span}정간',
        child: ClipRect(child: LayoutBuilder(builder: (_, c) {
          if (mark.isWave) {
            return CustomPaint(
                painter: _WavePainter(mark.span, scale, color),
                size: c.biggest);
          }
          final size = math.min(c.maxHeight * .8, c.maxWidth * 1.22) * scale;
          return Center(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(mark.symbol.text,
                      maxLines: 1,
                      softWrap: false,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                          fontFamily: 'TteoiJeonggan',
                          fontFamilyFallback: notationFallback,
                          color: color,
                          height: 1.13,
                          fontSize: size))));
        })));
  }
}

/// An optional continuous line for a phrase. The two named glyphs still
/// use the original font outlines.
class _WavePainter extends CustomPainter {
  final int span;
  final double scale;
  final Color color;
  const _WavePainter(this.span, this.scale, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rowHeight = size.height / span;
    final w = math.min(size.width, rowHeight * .6);
    final amplitude = w * .245 * scale;
    final top = rowHeight * .05;
    final steps = span * 4;
    final step = (size.height - top * 2) / steps;
    final x = size.width / 2;
    final path = Path()..moveTo(x, top);
    for (int i = 0; i < steps; i++) {
      final y = top + i * step, dx = i.isEven ? amplitude : -amplitude;
      path.cubicTo(x + dx * 1.3, y + step * .3, x + dx * 1.3, y + step * .7, x,
          y + step);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = math.min(w * .14, 1.6) * scale
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.span != span ||
      oldDelegate.color != color;
}
