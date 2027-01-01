import 'language.dart';
import 'glyph_ink.dart';
import 'design_handles.dart';
import 'score_geometry.dart';
import 'gap_marks.dart';
import 'appearance.dart';
import 'package:flutter/gestures.dart';
import 'guides.dart';
import 'text_tools.dart';
import 'package:material_ui/material_ui.dart';
import 'document_model.dart';
import 'score_model.dart';

const double breathMarkSize = 9.639 * .90;

class ScoreSheet extends StatelessWidget {
  final JeongganScore score;
  final PaperSpec paper;
  final int number;
  final GapTools? gapTools;
  final VoidCallback? editTitle;
  final void Function(int track, int beat)? editRhythm;
  final bool proof, showRuleGrip, transparent;
  final List<Rect>? vectorLines;
  final Widget Function(int, int)? cell;
  final Widget Function(int, int, int)? partCell;
  final void Function(double, double, double, double, bool)? insert;
  final void Function(int)? edit;
  final void Function(int, Offset)? move;
  final ValueChanged<int>? startDrag;
  final VoidCallback? endDrag;
  final Placement? placement;
  final bool lockText;
  final bool moving;
  final VoidCallback? ruleStart, ruleEnd;
  final ValueChanged<double>? ruleChange;
  const ScoreSheet(
      {super.key,
      required this.score,
      required this.paper,
      this.number = 1,
      this.gapTools,
      this.editTitle,
      this.editRhythm,
      this.proof = false,
      this.transparent = false,
      this.vectorLines,
      this.showRuleGrip = false,
      this.cell,
      this.partCell,
      this.insert,
      this.edit,
      this.move,
      this.startDrag,
      this.placement,
      this.lockText = false,
      this.moving = false,
      this.ruleStart,
      this.ruleEnd,
      this.ruleChange,
      this.endDrag});
  @override
  Widget build(BuildContext context) {
    final s = score.style;
    final pw = paper.contentWidth, ph = paper.contentHeight - 20;
    final w = pw * s.width, h = ph * s.height;
    final g = ScoreGeometry(score, w, h);
    final grid = g.grid,
        top = g.top,
        body = g.body,
        band = g.band,
        ruleX = g.rule;
    final hit = (band * .48).clamp(4.0, 18.0).toDouble();
    final lanes = <int, Rect>{};
    final ruleTop = s.hasTitle ? 0.0 : top, ruleHeight = s.hasTitle ? h : body;
    for (int line = 0; line < s.lines; line++) {
      final start = g.lineTop(line), cw = g.cell(line);
      final outerLane = -2 * line - 1;
      final hasOuter = score.gapMarks.any((m) => m.lane == outerLane);
      final edge = s.hasTitle ? ruleX : grid;
      final split = hasOuter || (s.rightRule && !s.hasTitle);
      final cut = (!s.hasTitle && s.rightRule) ? ruleX : (edge + g.end) * .5;
      if (band > 0) {
        lanes[-2 * line] = Rect.fromLTRB(
            g.end, start, split ? cut : edge, start + g.lineHeight);
        if (split)
          lanes[outerLane] =
              Rect.fromLTRB(cut, start, edge, start + g.lineHeight);
      }
      for (int c = 0; c < g.across; c++) {
        final gap = g.gaps[c] * cw;
        if (gap > 0)
          lanes[line * g.across + c + 1] =
              Rect.fromLTWH(g.left(line, c) - gap, start, gap, g.lineHeight);
      }
    }
    lanes.removeWhere((_, rect) => rect.isEmpty);
    final boundaries = <int>[];
    int r = 0;
    for (final n in s.groups) {
      r += n;
      if (r < score.rows) boundaries.add(r);
    }
    Widget rect(
            double x, double y, double width, double height, Widget child) =>
        Positioned(left: x, top: y, width: width, height: height, child: child);
    vectorLines?.clear();
    Widget line(double x, double y, double width, double height) {
      if (vectorLines != null) {
        vectorLines!.add(Rect.fromLTWH(paper.margin + s.x * pw + x,
            paper.margin + s.y * ph + y, width, height));
        return const SizedBox.shrink();
      }
      return rect(x, y, width, height,
          const IgnorePointer(child: ColoredBox(color: sheetInk)));
    }

    Widget space(double x, double y, double width, double height, bool vertical,
            [String? id]) =>
        rect(
            x,
            y,
            width,
            height,
            GestureDetector(
                key: id == null ? null : ValueKey(id),
                behavior: HitTestBehavior.opaque,
                onTapUp: insert == null
                    ? null
                    : (d) {
                        final p = d.localPosition;
                        if (id == 'leading-band' &&
                            s.rightRule &&
                            !s.hasTitle) {
                          final cut = width * s.rulePosition;
                          final leftSide = p.dx < cut;
                          insert!(
                              s.x + (x + (leftSide ? 0 : cut)) / pw,
                              s.y + (y + p.dy) / ph,
                              (leftSide ? cut : width - cut) / pw,
                              .18,
                              true);
                          return;
                        }
                        insert!(
                            s.x +
                                (vertical
                                        ? x
                                        : x +
                                            (p.dx - width * .2)
                                                .clamp(0, width * .6)) /
                                    pw,
                            s.y + (vertical ? y + p.dy : y) / ph,
                            vertical ? width / pw : width * .4 / pw,
                            vertical ? .18 : height / ph,
                            vertical);
                      }));
    Widget keyLine(
            String id, double x, double y, double width, double height) =>
        vectorLines != null
            ? line(x, y, width, height)
            : rect(
                x,
                y,
                width,
                height,
                IgnorePointer(
                    key: ValueKey(id),
                    child: const ColoredBox(color: sheetInk)));
    List<Widget> system(int lineIndex) {
      final y = g.lineTop(lineIndex),
          cw = g.cell(lineIndex),
          ch = g.beatHeight,
          bh = g.lineHeight;
      final offset = lineIndex * g.across;
      final edge = s.hasTitle ? ruleX : grid;
      Widget rhythm(int i, int j) {
        final text = s.rhythms[i][j] ?? '';
        return rect(
            g.rhythmLeft(i),
            y + j * ch,
            cw,
            ch,
            Semantics(
                label: tr('장단 기호 ${i + 1}행 ${j + 1}박'),
                button: editRhythm != null,
                child: MouseRegion(
                    cursor: editRhythm == null
                        ? MouseCursor.defer
                        : SystemMouseCursors.click,
                    child: GestureDetector(
                        key: ValueKey('rhythm-$i-$j'),
                        behavior: HitTestBehavior.opaque,
                        onTap:
                            editRhythm == null ? null : () => editRhythm!(i, j),
                        child: ColoredBox(
                            color: editRhythm == null
                                ? Colors.transparent
                                : const Color(0x11a47e44),
                            child: Center(
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: GlyphInk(TextSpan(
                                        style: const TextStyle(
                                            fontFamily: 'TteoiJeonggan',
                                            fontFamilyFallback:
                                                notationFallback,
                                            fontSize: 24,
                                            color: sheetInk),
                                        children: [TextSpan(text: text)]),
                                        const [.012]))))))));
      }

      List<Widget> columnRules(double x, bool right) => [
            line(x, y, .7, bh),
            if (right) line(x + cw - .7, y, .7, bh),
            for (int j = 1; j < score.rows; j++)
              if (s.meters.isNotEmpty || !boundaries.contains(j))
                line(x, y + j * ch - .35, cw, .7),
          ];
      final mixed =
          List.generate(g.across, (i) => s.meters.containsKey(offset + i))
              .any((v) => v);
      List<Widget> custom(int c) {
        final x = g.left(lineIndex, c);
        final n = s.countAt(offset + c, score.rows);
        final h = bh / n;
        final cuts = <int>{};
        int sum = 0;
        for (final a in s.meters[offset + c] ?? s.groups) {
          sum += a;
          cuts.add(sum);
        }
        return [
          line(x, y, .7, bh),
          if (c == 0 || g.gaps[c - 1] > 0) line(x + cw - .7, y, .7, bh),
          for (int j = 1; j < n; j++)
            line(x, y + j * h - (cuts.contains(j) ? .65 : .35), cw,
                cuts.contains(j) ? 1.3 : .7),
        ];
      }

      // Use one label area per system, bounded by its existing header or
      // inter-system space. The longest name keeps its original area;
      // shorter names share its top edge instead of ending at the grid.
      final available = (lineIndex == 0 ? top : g.space)
          .clamp(0.0, double.infinity).toDouble();
      var desired = 17.0;
      if (score.ensemble) {
        for (var k = 0; k < score.partCount; k++) {
          final nameHeight = score.voiceName(k).characters.length * 12.0 + 2;
          if (nameHeight > desired) desired = nameHeight;
        }
      }
      final height = desired.clamp(0.0, available).toDouble();

      Widget ensembleLabel(int c, int k) {
        final name = score.voiceName(k);
        return rect(
            g.left(lineIndex, c) +
                cw * (score.partCount - 1 - k) / score.partCount,
            y - height,
            cw / score.partCount,
            height,
            IgnorePointer(
                child: Padding(
                    key: ValueKey('ensemble-label-area-$lineIndex-$c-$k'),
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: FittedBox(
                        alignment: Alignment.topCenter,
                        fit: BoxFit.scaleDown,
                        child: Text(name.characters.join('\n'),
                            key: ValueKey('ensemble-name-$lineIndex-$c-$k'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 11,
                                height: 1,
                                fontWeight: FontWeight.bold,
                                color: sheetInk))))));
      }

      return [
        if (s.leading > 0)
          space(g.end, y, edge - g.end, bh, true,
              lineIndex == 0 ? 'leading-band' : 'leading-band-$lineIndex'),
        for (int i = 0; i < g.tracks(lineIndex); i++) ...[
          for (int j = 0; j < score.rows; j++) rhythm(i, j),
          ...columnRules(g.rhythmLeft(i), true)
        ],
        for (int c = 0; c < g.across; c++) ...[
          if (score.ensemble) ...[
            for (int k = 1; k < score.partCount; k++)
              line(g.left(lineIndex, c) + cw * k / score.partCount - .32, y,
                  .64, bh),
            for (int k = 0; k < score.partCount; k++)
              ensembleLabel(c, k)
          ],
          if (g.gaps[c] > 0)
            space(g.left(lineIndex, c) - cw * g.gaps[c], y, cw * g.gaps[c], bh,
                true),
          for (int j = 0; j < s.countAt(offset + c, score.rows); j++)
            rect(
                g.left(lineIndex, c),
                y + j * bh / s.countAt(offset + c, score.rows),
                cw,
                bh / s.countAt(offset + c, score.rows),
                score.ensemble
                    ? Row(textDirection: TextDirection.rtl, children: [
                        for (int k = 0; k < score.partCount; k++)
                          Expanded(
                              child: partCell?.call(j, offset + c, k) ??
                                  _thumb(score.layer(k)[j][offset + c], 0))
                      ])
                    : cell?.call(j, offset + c) ??
                        _thumb(score.cells[j][offset + c], 0)),
          if (mixed)
            ...custom(c)
          else
            ...columnRules(g.left(lineIndex, c), c == 0 || g.gaps[c - 1] > 0)
        ],
        if (!mixed)
          for (final n in boundaries)
            keyLine('daegang-$lineIndex-$n', 0, y + n * ch - .6, g.end, 1.2),
        if (lineIndex < s.lines - 1) ...[
          if (g.space > 0)
            space(0, y + bh, g.marginEnd, g.space, false, 'between-$lineIndex'),
          line(0, y + bh - .5, g.marginEnd, 1),
          if (g.space > 0) line(0, y + bh + g.space - .5, g.marginEnd, 1),
        ],
      ];
    }

    Widget ruleControl(bool badge) {
      final label = s.hasTitle ? '악곡명 구분선 · 좌우로 끌어 너비 조절' : '세로 구분선 · 좌우로 이동';
      return MouseRegion(
          cursor: SystemMouseCursors.resizeLeftRight,
          hitTestBehavior: HitTestBehavior.translucent,
          opaque: badge,
          child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  gestureSettings: const DeviceGestureSettings(touchSlop: 2)),
              child: GestureDetector(
                  key: ValueKey(badge ? 'right-rule-grip' : 'drag-right-rule'),
                  behavior: badge
                      ? HitTestBehavior.opaque
                      : HitTestBehavior.translucent,
                  dragStartBehavior: DragStartBehavior.down,
                  onHorizontalDragStart: (_) => ruleStart?.call(),
                  onHorizontalDragUpdate: (d) => ruleChange!(
                      (s.rulePosition + d.delta.dx / band)
                          .clamp(s.hasTitle ? .09 : .03, s.hasTitle ? .9 : .97)
                          .toDouble()),
                  onHorizontalDragEnd: (_) => ruleEnd?.call(),
                  onHorizontalDragCancel: ruleEnd,
                  child: badge
                      ? Tooltip(
                          message: trMaybe(label),
                          child: Center(
                              child: Container(
                                  height: 23,
                                  width: 35,
                                  decoration: BoxDecoration(
                                      color: sheetAccent,
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                          color: Colors.white, width: 1)),
                                  child: const Icon(Icons.swap_horiz_rounded,
                                      color: Colors.white, size: 20))))
                      : null)));
    }

    Widget box(int i) {
      final b = s.boxes[i];
      final w = pw, h = ph;
      final bw = b.w * w, bh = b.h * h;
      final x = (b.x * w).clamp(0.0, w - bw).toDouble(),
          y = (b.y * h).clamp(0.0, h - bh).toDouble();
      final hitW = moving ? bw.clamp(36.0, w).toDouble() : bw,
          hitH = moving ? bh.clamp(36.0, h).toDouble() : bh;
      final l = (x - (hitW - bw) / 2).clamp(0.0, w - hitW).toDouble(),
          t = (y - (hitH - bh) / 2).clamp(0.0, h - hitH).toDouble();
      return rect(
          l,
          t,
          hitW,
          hitH,
          IgnorePointer(
              ignoring: lockText,
              child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      gestureSettings:
                          const DeviceGestureSettings(touchSlop: 2)),
                  child: GestureDetector(
                      dragStartBehavior: DragStartBehavior.down,
                      key: ValueKey('caption-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: edit == null ? null : () => edit!(i),
                      onPanStart:
                          move == null ? null : (_) => startDrag?.call(i),
                      onPanUpdate: move == null
                          ? null
                          : (d) =>
                              move!(i, Offset(d.delta.dx / w, d.delta.dy / h)),
                      onPanEnd: move == null ? null : (_) => endDrag?.call(),
                      onPanCancel: endDrag,
                      child: MouseRegion(
                          cursor: move == null
                              ? MouseCursor.defer
                              : movePointer(placement != null),
                          child: Stack(fit: StackFit.expand, children: [
                            rect(x - l, y - t, bw, bh, CaptionView(b,
                                hiddenEdges: sharedCaptionEdges(s, b))),
                            if (moving)
                              DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: const Color(0x2192542d),
                                      border: Border.all(
                                          color: sheetAccent, width: 1.4))),
                            if (moving)
                              const Align(
                                  alignment: Alignment.topCenter,
                                  child: Icon(Icons.open_with,
                                      size: 16, color: sheetAccent)),
                          ]))))));
    }

    return SizedBox(
        key: const ValueKey('physical-paper'),
        width: paper.width,
        height: paper.height,
        child: ColoredBox(
            color: transparent
                ? Colors.transparent
                : proof
                    ? Colors.white
                    : context.studio.paper,
            child: Padding(
                padding: EdgeInsets.all(paper.margin),
                child: Column(children: [
                  SizedBox(
                      width: pw,
                      height: ph,
                      child: ClipRect(
                          child: Stack(children: [
                        if (insert != null)
                          Positioned.fill(
                              child: GestureDetector(
                                  key: const ValueKey('blank-page'),
                                  behavior: HitTestBehavior.opaque,
                                  onTapUp: (d) => insert!(
                                      (d.localPosition.dx / pw - .10)
                                          .clamp(0, .8)
                                          .toDouble(),
                                      (d.localPosition.dy / ph - .035)
                                          .clamp(0, .93)
                                          .toDouble(),
                                      .20,
                                      .07,
                                      false))),
                        rect(
                            s.x * pw,
                            s.y * ph,
                            w,
                            h,
                            Stack(children: [
                              if (s.outer > 0)
                                space(
                                    w * (1 - s.outer), 0, w * s.outer, h, true),
                              if (s.inner > 0)
                                space(grid, top, w * s.inner, body, true),
                              if (top > 0)
                                space(0, 0, g.marginEnd, top, false,
                                    'upper-band'),
                              if (s.bottom > 0)
                                space(0, top + body, g.marginEnd, h * s.bottom,
                                    false, 'lower-band'),
                              if (!s.traditional && top > 0)
                                rect(
                                    0,
                                    0,
                                    g.marginEnd,
                                    top,
                                    IgnorePointer(
                                        child: Center(
                                            child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(score.title,
                                                    maxLines: 1,
                                                    style: const TextStyle(
                                                        color: sheetInk,
                                                        fontSize: 22,
                                                        fontWeight: FontWeight
                                                            .bold)))))),
                              for (int k = 0; k < s.lines; k++) ...system(k),
                              if (s.outer > 0)
                                line(w * (1 - s.outer) - .5, 0, 1, h),
                              if (s.inner > 0)
                                line(grid - .5, s.hasTitle ? 0 : top, 1,
                                    s.hasTitle ? h : body),
                              if (top > 0) line(0, top - .5, g.marginEnd, 1),
                              if (s.bottom > 0)
                                line(0, top + body - .5, g.marginEnd, 1),
                              if (s.rightRule && band > 0)
                                keyLine('right-rule', ruleX - .5, ruleTop, 1,
                                    ruleHeight),
                              if (s.hasTitle && band > 0)
                                rect(
                                    ruleX,
                                    0,
                                    grid - ruleX,
                                    h,
                                    MouseRegion(
                                        cursor: editTitle == null
                                            ? MouseCursor.defer
                                            : SystemMouseCursors.verticalText,
                                        child: GestureDetector(
                                            key: const ValueKey('song-title'),
                                            behavior: HitTestBehavior.opaque,
                                            onTap: editTitle,
                                            child: ClipRect(
                                                child: Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            horizontal:
                                                                (grid - ruleX) *
                                                                    .12,
                                                            vertical: s.songBox!.startAtQuarter ? 0 : h * .055),
                                                    child: CaptionView(
                                                        s.songBox!)))))),
                              Positioned.fill(
                                  child: IgnorePointer(
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              border: Border.all(width: 1))))),
                            ])),
                        for (int i = 0; i < s.boxes.length; i++) box(i),
                        if (s.rightRule &&
                            band > 0 &&
                            ruleChange != null &&
                            !moving) ...[
                          rect(s.x * pw + ruleX - hit / 2, s.y * ph + ruleTop,
                              hit, ruleHeight, ruleControl(false)),
                          if (showRuleGrip && !proof)
                            rect(
                                (s.x * pw + ruleX - 18)
                                    .clamp(0, pw - 36)
                                    .toDouble(),
                                s.y * ph + ruleTop + ruleHeight * .73 - 15,
                                36,
                                30,
                                ruleControl(true))
                        ],
                        if (gapTools != null || score.gapMarks.isNotEmpty)
                          rect(
                              s.x * pw,
                              s.y * ph,
                              w,
                              h,
                              GapLayer(
                                  score: score, lanes: lanes, tools: gapTools)),
                        for (final mark in score.gapMarks.where(score.isBreathVisible))
                          rect(
                            s.x * pw + g.left((mark.lane - 1) ~/ g.across,
                                (mark.lane - 1) % g.across) +
                                g.cell((mark.lane - 1) ~/ g.across),
                            s.y * ph + g.lineTop((mark.lane - 1) ~/ g.across) +
                                g.lineHeight * mark.end /
                                    s.countAt(mark.lane - 1, score.rows) -
                                breathMarkSize / 2,
                            breathMarkSize, breathMarkSize,
                            IgnorePointer(
                                key: ValueKey(mark.endOffset == 1
                                    ? 'breath-${mark.lane}-${mark.row}'
                                    : 'breath-${mark.lane}-${mark.row}-${mark.endOffset.toStringAsFixed(9)}'),
                                child: const CustomPaint(painter: _BreathPainter()))),
                        if (placement != null)
                          Positioned.fill(child: GuideOverlay(placement!)),
                      ]))),
                  SizedBox(
                      height: 20,
                      child: !s.showNumber
                          ? null
                          : Center(
                              child: Text('$number',
                                  key: const ValueKey('printed-number'),
                                  style: const TextStyle(
                                      fontSize: 10, color: sheetInk)))),
                ]))));
  }

  Widget _thumb(BeatNode n, int depth) {
    if (!n.isLeaf)
      return Flex(
          direction: depth.isEven ? Axis.vertical : Axis.horizontal,
          children: [
            for (final child in n.children)
              Expanded(child: _thumb(child, depth + 1))
          ]);
    if (!n.hasContent) return const SizedBox.shrink();
    return Center(
        child: FittedBox(
            fit: BoxFit.scaleDown,
            child: GlyphInk(TextSpan(
                style: TextStyle(
                    fontFamilyFallback: notationFallback,
                    fontFamily: 'TteoiJeonggan',
                    fontSize: noteGlyphPointSize(depth),
                    color: sheetInk),
                children: [
                  TextSpan(text: n.text),
                  for (final mark in n.ornaments) TextSpan(text: mark.text),
                ]), [depth == 0 ? .012 : 0, ...n.ornaments.map((_) => .012)])));
  }
}

class _BreathPainter extends CustomPainter {
  const _BreathPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .65, size.height * .1)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width * .65, size.height * .9);
    canvas.drawPath(path, Paint()
      ..color = sheetInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 * .90
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(_BreathPainter oldDelegate) => false;
}

