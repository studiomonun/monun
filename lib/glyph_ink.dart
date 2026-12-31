import 'package:material_ui/material_ui.dart';

/// Preserve the font and advances while slightly eroding the outline of
/// selected glyph runs. In particular, static notation fonts may not have
/// a lighter weight. The erase pass affects only this isolated glyph layer.
class GlyphInk extends StatelessWidget {
  final TextSpan text;
  final List<double> thinning;
  final TextScaler? textScaler;
  const GlyphInk(this.text, this.thinning, {super.key, this.textScaler});

  @override
  Widget build(BuildContext context) {
    final scale = textScaler ?? MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // Match Text.rich's default style and keep its layout and semantics.
    final root = TextSpan(style: DefaultTextStyle.of(context).style.merge(text.style),
        children: text.children);
    if (thinning.every((amount) => amount <= 0)) {
      return Text.rich(root, textAlign: TextAlign.center,
          maxLines: 1, softWrap: false, textScaler: scale);
    }
    return Stack(children: [
      Opacity(opacity: 0, alwaysIncludeSemantics: true,
          child: Text.rich(root, textAlign: TextAlign.center,
            maxLines: 1, softWrap: false, textScaler: scale)),
      Positioned.fill(child: IgnorePointer(child: CustomPaint(
        painter: _InkPainter(root, thinning, scale, direction),
      ))),
    ]);
  }
}

class _InkPainter extends CustomPainter {
  final TextSpan text;
  final List<double> thinning;
  final TextScaler scale;
  final TextDirection direction;
  const _InkPainter(this.text, this.thinning, this.scale, this.direction);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    TextPainter layout(TextSpan span) => TextPainter(text: span,
        textAlign: TextAlign.center, textDirection: direction,
        textScaler: scale, maxLines: 1)..layout(maxWidth: size.width);
    final fill = layout(text);
    final children = text.children ?? const <InlineSpan>[];
    final outline = layout(TextSpan(style: text.style, children: [
      for (var i = 0; i < children.length; i++)
        if (children[i] is TextSpan)
          _outline(children[i] as TextSpan, i < thinning.length ? thinning[i] : 0)
        else children[i],
    ]));
    canvas.saveLayer(Offset.zero & size, Paint());
    fill.paint(canvas, Offset.zero);
    outline.paint(canvas, Offset.zero);
    canvas.restore();
    fill.dispose();
    outline.dispose();
  }

  TextSpan _outline(TextSpan span, double amount) {
    final style = text.style!.merge(span.style);
    final paint = Paint()
      ..color = amount > 0 ? Colors.black : Colors.transparent
      ..blendMode = BlendMode.dstOut
      ..style = amount > 0 ? PaintingStyle.stroke : PaintingStyle.fill
      ..strokeWidth = (style.fontSize ?? 14) * amount
      ..strokeJoin = StrokeJoin.round;
    return TextSpan(text: span.text, style: style.copyWith(foreground: paint));
  }

  @override
  bool shouldRepaint(_InkPainter oldDelegate) => true;
}
