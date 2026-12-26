import 'language.dart';
import 'appearance.dart';
import 'package:flutter/services.dart';
import 'commands.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'notation.dart';

const fonts = {
  '': '기기 기본',
  'TteoiJeonggan': '떠이정간체',
  'Apple SD Gothic Neo': '애플 SD 산돌고딕 Neo',
  'AppleMyungjo': '애플 명조',
  'NanumGothic': '나눔고딕',
  'NanumMyeongjo': '나눔명조',
  'Malgun Gothic': '맑은 고딕',
  'Noto Sans CJK KR': '본고딕',
  'Noto Serif CJK KR': '본명조',
  'Georgia': 'Georgia',
  'Helvetica Neue': 'Helvetica Neue'
};

enum CaptionEdge { left, top, right, bottom }

/// The score's own rules already paint these edges of attached title boxes.
/// Suppress the duplicate caption stroke, not the shared rule itself.
Set<CaptionEdge> sharedCaptionEdges(PageStyle s, CaptionBox b) {
  final column = s.titleColumnOf(b);
  if (column == null) return const {};
  const eps = .00001;
  bool near(double a, double v) => (a - v).abs() < eps;
  final end = s.y + s.height;
  final top = s.y + s.height * s.top;
  final bottom = end - s.height * s.bottom;
  final insidePage = b.y >= s.y - eps && b.y + b.h <= end + eps;
  if (!insidePage) return const {};
  return {
    if (column == TitleColumn.outer || s.hasTitle ||
        (b.y >= top - eps && b.y + b.h <= bottom + eps)) CaptionEdge.left,
    CaptionEdge.right,
    if (near(b.y, s.y) ||
        (column == TitleColumn.inner && !s.hasTitle && s.top > 0 &&
         near(b.y, top))) CaptionEdge.top,
    if (near(b.y + b.h, end) ||
        (column == TitleColumn.inner && !s.hasTitle && s.bottom > 0 &&
         near(b.y + b.h, bottom))) CaptionEdge.bottom,
  };
}

class CaptionView extends StatelessWidget {
  final CaptionBox b;
  final Set<CaptionEdge> hiddenEdges;
  const CaptionView(this.b, {super.key, this.hiddenEdges = const {}});
  @override
  Widget build(BuildContext context) => ClipRect(
      child: CustomPaint(painter: _Lettering(b, hiddenEdges),
          child: const SizedBox.expand()));
}

class _Lettering extends CustomPainter {
  final CaptionBox b;
  final Set<CaptionEdge> hiddenEdges;
  _Lettering(this.b, this.hiddenEdges);
  @override
  bool shouldRepaint(_Lettering old) => true;
  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    if (b.frame) {
      final r = (Offset.zero & size).deflate(.4);
      final paint = Paint()
        ..color = Color(b.ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8;
      if (hiddenEdges.isEmpty) {
        c.drawRect(r, paint);
      } else {
        if (!hiddenEdges.contains(CaptionEdge.left))
          c.drawLine(r.topLeft, r.bottomLeft, paint);
        if (!hiddenEdges.contains(CaptionEdge.top))
          c.drawLine(r.topLeft, r.topRight, paint);
        if (!hiddenEdges.contains(CaptionEdge.right))
          c.drawLine(r.topRight, r.bottomRight, paint);
        if (!hiddenEdges.contains(CaptionEdge.bottom))
          c.drawLine(r.bottomLeft, r.bottomRight, paint);
      }
    }
    if (b.text.isEmpty) return;
    final font = TextStyle(
        fontFamily: b.family.isEmpty ? null : b.family,
        fontFamilyFallback: const [...notationFallback, 'TteoiJeonggan'],
        fontSize: b.size,
        color: Color(b.ink),
        height: b.vertical ? 1.22 : b.lineHeight,
        letterSpacing: b.vertical ? 0 : b.spacing,
        fontWeight: b.bold ? FontWeight.w800 : FontWeight.normal,
        fontStyle: b.italic ? FontStyle.italic : FontStyle.normal,
        backgroundColor: b.highlight == 0 ? null : Color(b.highlight),
        decoration: TextDecoration.combine([
          if (b.underline && !b.vertical) TextDecoration.underline,
          if (b.strike) TextDecoration.lineThrough
        ]),
        decorationColor: Color(b.ink));
    final lines = b.text.split('\n');
    final rows = <List<TextPainter>>[];
    final widths = <double>[], heights = <double>[];
    for (final line in lines) {
      final parts = b.vertical ? line.characters.toList() : [line];
      if (parts.isEmpty) parts.add(' ');
      final row = [
        for (final part in parts)
          TextPainter(
              text: TextSpan(text: part.isEmpty ? ' ' : part, style: font),
              textDirection: TextDirection.ltr)
            ..layout()
      ];
      rows.add(row);
      widths.add(row.map((p) => p.width).reduce(math.max));
      heights.add(row.fold<double>(0, (v, p) => v + p.height) +
          (row.length - 1) * b.spacing);
    }
    final gap = b.size * (b.lineHeight - 1) * .7;
    final width = b.vertical
        ? widths.reduce((a, b) => a + b) + gap * (rows.length - 1)
        : widths.reduce(math.max);
    final height =
        b.vertical ? heights.reduce(math.max) : heights.reduce((a, b) => a + b);
    final a = b.angle * math.pi / 180, k = math.tan(b.slant * math.pi / 180);
    final co = math.cos(a), si = math.sin(a);
    final rw = co.abs() * width + (co * k - si).abs() * height;
    final rh = si.abs() * width + (si * k + co).abs() * height;
    final scale =
        math.min(1.0, math.min(size.width / (rw + 2), size.height / (rh + 2)));
    c.save();
    final ratio = b.align / 2;
    c.translate(
        b.vertical
            ? size.width / 2
            : rw * scale / 2 + (size.width - rw * scale) * ratio,
        b.vertical
            ? rh * scale / 2 + (size.height - rh * scale) * ratio
            : size.height / 2);
    c.scale(scale);
    c.rotate(a);
    c.skew(k, 0);
    c.translate(-width / 2, -height / 2);
    double x = width, y = 0;
    for (int i = 0; i < rows.length; i++) {
      if (b.vertical) {
        x -= widths[i];
        y = (height - heights[i]) * ratio;
      } else {
        x = (width - widths[i]) * ratio;
      }
      for (final p in rows[i]) {
        p.paint(c, Offset(x + (widths[i] - p.width) / 2, y));
        if (b.vertical && b.underline)
          c.drawLine(
              Offset(x, y),
              Offset(x, y + p.height),
              Paint()
                ..color = Color(b.ink)
                ..strokeWidth = b.size * .05);
        y += p.height + (b.vertical ? b.spacing : 0);
        p.dispose();
      }
      if (b.vertical) x -= gap;
    }
    c.restore();
  }
}

Future<String?> editCaption(BuildContext context, CaptionBox b,
        {required bool creating, bool design = false, bool song = false}) =>
    showDialog<String>(
        context: context,
        builder: (_) => _FormatDialog(b, creating, design, song));

class _FormatDialog extends StatefulWidget {
  final CaptionBox box;
  final bool creating, design, song;
  const _FormatDialog(this.box, this.creating, this.design, this.song);
  @override
  State<_FormatDialog> createState() => _FormatState();
}

class _FormatState extends State<_FormatDialog> with Commands<_FormatDialog> {
  final history = Changes();
  late final input = TextEditingController(text: b.text);
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  VoidCallback snapshot() {
    final prev = CaptionBox.read(b.toJson());
    final selection = input.selection;
    return () {
      b
        ..text = prev.text
        ..x = prev.x
        ..y = prev.y
        ..w = prev.w
        ..h = prev.h
        ..size = prev.size
        ..vertical = prev.vertical
        ..bold = prev.bold
        ..frame = prev.frame
        ..ink = prev.ink
        ..highlight = prev.highlight
        ..align = prev.align
        ..family = prev.family
        ..italic = prev.italic
        ..underline = prev.underline
        ..strike = prev.strike
        ..angle = prev.angle
        ..slant = prev.slant
        ..spacing = prev.spacing
        ..lineHeight = prev.lineHeight;
      if (input.text != b.text)
        input.value = TextEditingValue(
            text: b.text,
            selection: selection.isValid && selection.end <= b.text.length
                ? selection
                : TextSelection.collapsed(offset: b.text.length));
      error = false;
    };
  }

  void change(VoidCallback action) {
    setState(() {
      history.remember(snapshot());
      action();
    });
  }

  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (input.value.composing.isValid) return false;
    if (k == LogicalKeyboardKey.keyZ) {
      setState(() => history.move(shift, snapshot));
      return true;
    }
    if (shift) return false;
    if (k == LogicalKeyboardKey.keyB) {
      change(() => b.bold = !b.bold);
      return true;
    }
    if (k == LogicalKeyboardKey.keyI) {
      change(() => b.italic = !b.italic);
      return true;
    }
    if (k == LogicalKeyboardKey.keyU) {
      change(() => b.underline = !b.underline);
      return true;
    }
    return false;
  }

  CaptionBox get b => widget.box;
  bool error = false;
  final colors = const [
    0xff181818,
    0xff526174,
    0xffa42636,
    0xffe85c29,
    0xffb88813,
    0xff16745c,
    0xff175395,
    0xff6b40ad,
    0xffffbec8,
    0xffffea89,
    0xffbcead0,
    0xffb7dfff,
    0xffe3ccff,
    0xffffffff
  ];
  Future<void> custom(bool mark) async {
    String value = '';
    final result = await showDialog<int>(
        context: context,
        builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
              final valid = RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(value);
              return AlertDialog(
                  title: Text(tr('색상 직접 입력')),
                  content: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                          hintText: '#315F91',
                          helperText: trMaybe('16진수 색상 코드 6자리를 입력하세요.'),
                          errorText: trMaybe(
                              value.isEmpty || valid ? null : '색상 코드를 확인하세요.')),
                      onChanged: (v) => update(() => value = v.trim())),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const UiLabel('취소')),
                    FilledButton(
                        onPressed: valid
                            ? () => Navigator.pop(
                                ctx,
                                0xff000000 |
                                    int.parse(value.replaceAll('#', ''),
                                        radix: 16))
                            : null,
                        child: Text(tr('선택')))
                  ]);
            }));
    if (result != null && mounted)
      change(() {
        if (mark) {
          b.highlight = result;
        } else {
          b.ink = result;
        }
      });
  }

  Widget palette(bool mark) {
    final current = mark ? b.highlight : b.ink;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr(mark ? '하이라이트' : '글자 색상'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final v in [
          if (mark) 0,
          ...colors,
          if (current != 0 && !colors.contains(current)) current
        ])
          Tooltip(
              message: trMaybe(v == 0
                  ? '하이라이트 지우기'
                  : '#${v.toRadixString(16).substring(2).toUpperCase()}'),
              child: InkWell(
                  key: ValueKey('color-$mark-$v'),
                  onTap: () => change(() {
                        if (mark) {
                          b.highlight = v;
                        } else {
                          b.ink = v;
                        }
                      }),
                  child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(v),
                          border: Border.all(color: Colors.black26)),
                      child: v == 0
                          ? const Icon(Icons.block, size: 17)
                          : current == v
                              ? Icon(Icons.check,
                                  size: 18,
                                  color: Color(v).computeLuminance() > .42
                                      ? Colors.black
                                      : Colors.white)
                              : null))),
        InkWell(
            onTap: () => custom(mark),
            child: Tooltip(
                message: trMaybe('색상 코드 입력'),
                child: SizedBox(
                    width: 28,
                    height: 28,
                    child: Icon(Icons.colorize_outlined, size: 19))))
      ]),
      const SizedBox(height: 12)
    ]);
  }

  Widget range(String label, double value, double min, double max,
          ValueChanged<double> update,
          {String unit = '', int decimals = 0}) =>
      Row(children: [
        SizedBox(width: 74, child: Text(tr(label))),
        Expanded(
            child: Slider(
                key: ValueKey(label),
                min: min,
                max: max,
                value: value.clamp(min, max).toDouble(),
                onChangeStart: (_) => history.remember(snapshot()),
                onChanged: (v) => setState(() => update(v)))),
        SizedBox(
            width: 63,
            child: Text('${value.toStringAsFixed(decimals)}$unit',
                textAlign: TextAlign.end))
      ]);
  Widget toggle(String label, bool value, ValueChanged<bool> update) =>
      FilterChip(
          label: Text(tr(label)),
          selected: value,
          showCheckmark: false,
          onSelected: (v) => change(() => update(v)));
  @override
  Widget build(BuildContext context) {
    void commit(String action) {
      if (b.text.trim().isEmpty) {
        change(() => error = true);
        return;
      }
      b.x = b.x.clamp(0, 1 - b.w).toDouble();
      b.y = b.y.clamp(0, 1 - b.h).toDouble();
      Navigator.pop(context, action);
    }

    final controls =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextFormField(
          key: ValueKey(widget.design ? 'design-text' : 'caption-input'),
          controller: input,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          onChanged: (v) => change(() {
                b.text = v;
                error = false;
              }),
          decoration: InputDecoration(
              labelText: tr('내용'),
              hintText: trMaybe('곡명, 가사, 장 표시 등을 입력하세요'),
              errorText: trMaybe(error ? '내용을 입력해 주세요.' : null))),
      if (!widget.song)
        Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!widget.creating)
                PopupMenuButton<String>(
                    tooltip: trMaybe('복제 및 순서'),
                    onSelected: commit,
                    itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'duplicate', child: UiLabel('독립 텍스트로 복제')),
                          PopupMenuItem(
                              value: 'front', child: UiLabel('적용 후 맨 앞으로')),
                          PopupMenuItem(
                              value: 'back', child: UiLabel('적용 후 맨 뒤로')),
                        ],
                    child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: UiLabel('복제 및 순서 ▾'))),
              if (b.role.isEmpty)
                TextButton(
                    onPressed: () => change(() {
                          b.x = (1 - b.w) / 2;
                          b.y = (1 - b.h) / 2;
                        }),
                    child: const UiLabel('지면 중앙으로')),
            ]),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
          key: ValueKey(b.family),
          initialValue: b.family,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('글꼴')),
          items: [
            for (final e in fonts.entries)
              DropdownMenuItem(
                  value: e.key,
                  child: Text(tr(e.value),
                      style:
                          TextStyle(fontFamily: e.key.isEmpty ? null : e.key)))
          ],
          onChanged: (v) => change(() => b.family = v ?? '')),
      Text(tr('기기에 없는 글꼴은 대체 글꼴로 표시됩니다.'), style: TextStyle(fontSize: 12)),
      range('글자 크기', b.size, 5, 120, (v) => b.size = v.roundToDouble(),
          unit: ' pt'),
      Wrap(spacing: 6, children: [
        toggle('굵게', b.bold, (v) => b.bold = v),
        toggle('기울임', b.italic, (v) => b.italic = v),
        toggle('밑줄', b.underline, (v) => b.underline = v),
        toggle('취소선', b.strike, (v) => b.strike = v),
        if (!widget.song) toggle('세로쓰기', b.vertical, (v) => b.vertical = v),
        toggle('테두리', b.frame, (v) => b.frame = v)
      ]),
      const SizedBox(height: 8),
      SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            for (int i = 0; i < 3; i++)
              ButtonSegment(
                  value: i,
                  label: Text(tr((b.vertical
                      ? ['위', '가운데', '아래']
                      : ['왼쪽', '가운데', '오른쪽'])[i])))
          ],
          selected: {b.align},
          onSelectionChanged: (v) => change(() => b.align = v.first)),
      const SizedBox(height: 16),
      palette(false),
      palette(true),
      range('회전', b.angle, -180, 180, (v) => b.angle = v.roundToDouble(),
          unit: '°'),
      range('비틀기', b.slant, -45, 45, (v) => b.slant = v.roundToDouble(),
          unit: '°'),
      range('자간', b.spacing, -2, 15, (v) => b.spacing = v, decimals: 1),
      range('줄 간격', b.lineHeight, 1, 2.5, (v) => b.lineHeight = v, decimals: 2),
      TextButton(
          onPressed: () => change(() {
                b
                  ..angle = 0
                  ..slant = 0
                  ..spacing = 0
                  ..lineHeight = 1.22;
              }),
          child: Text(tr('각도와 간격 초기화'))),
      if (!widget.song)
        ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const UiLabel('위치와 영역 크기'),
            children: [
              range('너비', b.w * 100, 1, 100, (v) => b.w = v / 100, unit: '%'),
              range('높이', b.h * 100, 1, 100, (v) => b.h = v / 100, unit: '%'),
              range('가로 위치', b.x * 100, 0, 100, (v) => b.x = v / 100,
                  unit: '%'),
              range('세로 위치', b.y * 100, 0, 100, (v) => b.y = v / 100, unit: '%')
            ]),
    ]);
    return AlertDialog(
        title: Text(b.role.isNotEmpty
            ? '${tr(b.role)} · ${tr(widget.creating ? "추가" : "수정")}'
            : widget.song
                ? tr('악곡명 편집')
                : widget.creating
                    ? tr('텍스트 입력')
                    : tr('텍스트 편집')),
        insetPadding: const EdgeInsets.all(14),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        content: SizedBox(
            width: 560,
            height: 620,
            child: LayoutBuilder(
                builder: (_, constraints) => Column(children: [
                      if (constraints.maxHeight > 210)
                        Container(
                            key: const ValueKey('text-preview'),
                            height: 100,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                                color: context.studio.paper,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: context.studio.divider)),
                            child: CaptionView(b)),
                      const SizedBox(height: 8),
                      Expanded(child: SingleChildScrollView(child: controls))
                    ]))),
        actions: [
          if (!widget.creating && !widget.design)
            TextButton(
                onPressed: () => Navigator.pop(context, 'delete'),
                child: const UiLabel('삭제')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const UiLabel('취소')),
          FilledButton(
              onPressed: () => commit('apply'),
              child: Text(tr(widget.design ? '확인' : '적용')))
        ]);
  }
}

