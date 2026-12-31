import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'language.dart';

int opaqueRgb(int color) => 0xff000000 | (color & 0xffffff);
String hexRgb(int color) =>
    '#${(color & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}';

Future<int?> pickCustomColor(BuildContext context, int initial) =>
    showDialog<int>(context: context, builder: (_) => _ColorDialog(initial));

class _ColorDialog extends StatefulWidget {
  final int initial;
  const _ColorDialog(this.initial);
  @override
  State<_ColorDialog> createState() => _ColorDialogState();
}

class _ColorDialogState extends State<_ColorDialog> {
  late HSVColor hsv = HSVColor.fromColor(Color(opaqueRgb(widget.initial)));
  late final hex = TextEditingController(text: hexRgb(widget.initial));
  bool get valid => RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(hex.text.trim());

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  void update(HSVColor color) {
    setState(() {
      hsv = color;
      final value = hexRgb(color.toColor().toARGB32());
      hex.value = TextEditingValue(text: value,
          selection: TextSelection.collapsed(offset: value.length));
    });
  }

  void point(Offset p, double size) {
    final delta = p - Offset(size / 2, size / 2);
    final angle = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
    update(hsv.withHue(delta.distance < .001 ? hsv.hue : angle)
        .withSaturation((delta.distance / (size / 2)).clamp(0.0, 1.0).toDouble()));
  }

  @override
  Widget build(BuildContext context) {
    // material_ui AlertDialog wraps its scrollable content with IntrinsicWidth.
    // Its Slider (and other controls) may contain LayoutBuilder internally.
    // Explicitly bound BOTH axes in a plain Dialog so no descendant is asked
    // to calculate intrinsic dimensions, including third-party controls.
    final viewport = MediaQuery.sizeOf(context);
    final insets = MediaQuery.viewInsetsOf(context);
    final width = math.min(358.0,
        math.max(1.0, viewport.width - insets.horizontal - 48));
    final height = math.min(458.0,
        math.max(1.0, viewport.height - insets.vertical - 48));
    final size = math.min(210.0, math.max(1.0, width - 48));
    return Dialog(
      key: const ValueKey('custom-color-dialog'),
      insetPadding: const EdgeInsets.all(24),
      child: SizedBox(
        width: width,
        height: height,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('색상 직접 입력'),
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              Center(child: SizedBox.square(dimension: size,
                child: GestureDetector(
                  key: const ValueKey('color-disk'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => point(d.localPosition, size),
                  onPanStart: (d) => point(d.localPosition, size),
                  onPanUpdate: (d) => point(d.localPosition, size),
                  child: CustomPaint(painter: _DiskPainter(hsv)),
                ))),
              Row(children: [
                Text(tr('밝기')),
                Expanded(child: Slider(
                  key: const ValueKey('color-brightness'),
                  value: hsv.value,
                  onChanged: (v) => update(hsv.withValue(v)),
                )),
                Text('${(100 * hsv.value).round()}%'),
              ]),
              Row(children: [
                Container(width: 32, height: 32,
                  decoration: BoxDecoration(color: hsv.toColor(),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black26))),
                const SizedBox(width: 12),
                Expanded(child: TextField(
                  key: const ValueKey('custom-color-hex'),
                  controller: hex,
                  decoration: InputDecoration(
                    labelText: tr('색상 코드 입력'),
                    hintText: '#315F91',
                    errorText: hex.text.isEmpty || valid
                        ? null : tr('색상 코드를 확인하세요.'),
                  ),
                  onChanged: (_) => setState(() {
                    if (valid) hsv = HSVColor.fromColor(Color(
                        0xff000000 | int.parse(hex.text.trim().replaceAll('#', ''), radix: 16)));
                  }),
                )),
              ]),
              const SizedBox(height: 16),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context),
                      child: Text(tr('취소'))),
                  FilledButton(key: const ValueKey('custom-color-apply'),
                      onPressed: valid ? () => Navigator.pop(context,
                          0xff000000 | int.parse(hex.text.trim().replaceAll('#', ''), radix: 16)) : null,
                      child: Text(tr('선택'))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiskPainter extends CustomPainter {
  final HSVColor hsv;
  const _DiskPainter(this.hsv);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius, Paint()..shader = const SweepGradient(
      colors: [Color(0xffff0000), Color(0xffffff00), Color(0xff00ff00),
        Color(0xff00ffff), Color(0xff0000ff), Color(0xffff00ff), Color(0xffff0000)],
    ).createShader(bounds));
    canvas.drawCircle(center, radius, Paint()..shader = const RadialGradient(
      colors: [Colors.white, Color(0x00ffffff)],
    ).createShader(bounds));
    canvas.drawCircle(center, radius,
        Paint()..color = Color.fromARGB(((1 - hsv.value) * 255).round(), 0, 0, 0));
    final a = hsv.hue * math.pi / 180;
    final p = center + Offset(math.cos(a), math.sin(a)) * radius * hsv.saturation;
    canvas.drawCircle(p, 6, Paint()..color = Colors.white
        ..strokeWidth = 3..style = PaintingStyle.stroke);
    canvas.drawCircle(p, 6, Paint()..color = Colors.black
        ..strokeWidth = 1..style = PaintingStyle.stroke);
  }
  @override
  bool shouldRepaint(_DiskPainter oldDelegate) => oldDelegate.hsv != hsv;
}
