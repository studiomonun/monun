import 'dart:math' as math;
import 'language.dart';
import 'design_handles.dart';
import 'score_geometry.dart';
import 'rhythm_input.dart';
import 'appearance.dart';
import 'package:flutter/gestures.dart';
import 'commands.dart';
import 'guides.dart';
import 'package:flutter/services.dart';
import 'help.dart';
import 'text_tools.dart';
import 'package:material_ui/material_ui.dart';
import 'notation.dart';
import 'document_model.dart';
import 'score_model.dart';
import 'sheet.dart';

class SheetDesigner extends StatefulWidget {
  final PaperSpec paper;
  final JeongganScore score;
  final String? initialSection;
  const SheetDesigner(
      {super.key,
      this.initialSection,
      required this.score,
      required this.paper});
  @override
  State<SheetDesigner> createState() => _Designer();
}

class _Designer extends State<SheetDesigner> with Commands<SheetDesigner> {
  @override
  bool get pageHelp => true;
  final scroll = ScrollController();
  final anchors = {for (final id in sections) id: GlobalKey()};
  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_nudge);
    if (widget.initialSection != null) {
      closed
        ..addAll(sections)
        ..remove(widget.initialSection);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) jump(widget.initialSection!);
      });
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_nudge);
    scroll.dispose();
    canvasRevision.dispose();
    previewPan.dispose();
    super.dispose();
  }

  void jump(String id) {
    setState(() => closed.remove(id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = anchors[id]?.currentContext;
      if (mounted && ctx != null)
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 180));
    });
  }

  void dimensions(int beats, int across, {bool auto = true}) => change(() {
        if (beats != rows) s.groups = [];
        s
          ..designRows = beats
          ..designAcross = across;
        if (auto) {
          s
            ..manualLines = false
            ..automaticLines = true
            ..followMeter(beats);
        }
        selected = -1;
        clearDrawing();
      });
  void pickLines(int i) => change(() {
        s
          ..manualLines = i > 0
          ..automaticLines = i == 0
          ..lines = i == 0 ? suggestedLines(rows) : i;
      });

  final future = <PageStyle>[];
  void travel(bool redo) {
    final from = redo ? future : history;
    if (from.isEmpty) return;
    setState(() {
      (redo ? history : future).add(s.clone());
      preview.style = from.removeLast();
      reflow();
      selected = -1;
      vx = hy = null;
      clearDrawing();
    });
  }

  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (k == LogicalKeyboardKey.keyZ) {
      travel(shift);
      return true;
    }
    if (!shift && k == LogicalKeyboardKey.keyD && selected >= 0) {
      change(() {
        final copy = CaptionBox.read(box.toJson());
        copy.x = clamp(copy.x - .03, 0, 1 - copy.w);
        copy.y = clamp(copy.y + .03, 0, 1 - copy.h);
        s.boxes.add(copy);
        selected = s.boxes.length - 1;
      });
      return true;
    }
    return false;
  }

  late JeongganScore preview = JeongganScore.fromJson(widget.score.toJson());
  PageStyle get s => preview.style;
  int selected = -1;
  bool picking = false, relocating = false;
  KeyEventResult _nudge(KeyEvent e) {
    if (!mounted) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.space && e is KeyUpEvent && spacePan) {
      setState(() => spacePan = false);
      return KeyEventResult.handled;
    }
    if (ModalRoute.of(context)?.isCurrent != true || e is KeyUpEvent)
      return KeyEventResult.ignored;
    final activeFocus = FocusManager.instance.primaryFocus?.context;
    final editingText = activeFocus?.widget is EditableText ||
        activeFocus?.findAncestorWidgetOfExactType<EditableText>() != null;
    if (e.logicalKey == LogicalKeyboardKey.space && previewZoom > 1 &&
        !dragging && !picking && !editingText &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isAltPressed) {
      if (!spacePan) setState(() => spacePan = true);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape && picking) {
      setState(clearDrawing);
      return KeyEventResult.handled;
    }
    final keys = HardwareKeyboard.instance;
    if (selected < 0 ||
        dragging ||
        picking ||
        keys.isAltPressed ||
        keys.isMetaPressed ||
        keys.isControlPressed) return KeyEventResult.ignored;
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus?.widget is EditableText ||
        focus?.findAncestorWidgetOfExactType<EditableText>() != null)
      return KeyEventResult.ignored;
    final v = {
      LogicalKeyboardKey.arrowLeft: Offset(-1, 0),
      LogicalKeyboardKey.arrowRight: Offset(1, 0),
      LogicalKeyboardKey.arrowUp: Offset(0, -1),
      LogicalKeyboardKey.arrowDown: Offset(0, 1)
    }[e.logicalKey];
    if (v == null) return KeyEventResult.ignored;
    final d = (keys.isShiftPressed ? 2 : .25) * PaperSpec.pointsPerMm;
    if (e is KeyDownEvent) record();
    setState(() {
      place(area.shift(Offset(v.dx * d / w, v.dy * d / h)));
    });
    return KeyEventResult.handled;
  }

  void relocate(Offset point) {
    if (selected < 0) {
      setState(clearDrawing);
      return;
    }
    change(() {
      final next = Rect.fromCenter(
          center: Offset(point.dx / w, point.dy / h),
          width: box.w,
          height: box.h);
      place(next);
      clearDrawing();
    });
  }

  void freeTitle() {
    final g = ScoreGeometry(preview, s.width * w, s.height * h);
    final b = CaptionBox.read(s.songBox!.toJson())
      ..role = '악곡명란'
      ..x = s.x + g.rule / w
      ..y = s.y
      ..w = clamp((g.width - g.rule) / w, .01, 1)
      ..h = s.height;
    change(() {
      s.toggleTitle(false, preview.title);
      s.songBox = null;
      s.boxes.add(b);
      selected = s.boxes.length - 1;
      place(textBounds(b, Size(w, h)));
    });
  }

  Future<void> precision() async {
    final factors = [w, h, w, h].map((n) => n / PaperSpec.pointsPerMm).toList();
    final original = [box.x, box.y, box.w, box.h];
    final initial =
        List.generate(4, (i) => (original[i] * factors[i]).toStringAsFixed(2));
    final fields = [...initial];
    const labels = ['왼쪽', '위쪽', '너비', '높이'];
    String? error;
    final result = await showDialog<Rect>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: Text(tr('위치와 크기')),
                    scrollable: true,
                    content: SizedBox(
                        width: 308,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(tr('인쇄 영역 왼쪽 위가 기준입니다.')),
                              const SizedBox(height: 18),
                              Wrap(spacing: 12, runSpacing: 14, children: [
                                for (int i = 0; i < 4; i++)
                                  SizedBox(
                                      width: 144,
                                      child: TextFormField(
                                          key: ValueKey('distance-$i'),
                                          initialValue: initial[i],
                                          onChanged: (t) => fields[i] = t,
                                          decoration: InputDecoration(
                                              labelText: trMaybe(labels[i]),
                                              suffixText: 'mm',
                                              border:
                                                  const OutlineInputBorder()),
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true)))
                              ]),
                              if (error != null)
                                Text(tr(error!),
                                    style: TextStyle(
                                        color: Theme.of(ctx).colorScheme.error))
                            ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const UiLabel('취소')),
                      FilledButton(
                          key: const ValueKey('distance-apply'),
                          onPressed: () {
                            final v = List.generate(
                                4,
                                (i) => fields[i] == initial[i]
                                    ? original[i]
                                    : (double.tryParse(fields[i].trim()) ??
                                            double.nan) /
                                        factors[i]);
                            if (v.any((x) => !x.isFinite || x < 0) ||
                                v[2] < .01 ||
                                v[3] < .01 ||
                                v[2] > 1 ||
                                v[3] > 1) {
                              update(() => error = '위치와 크기를 확인해 주세요.');
                              return;
                            }
                            Navigator.pop(
                                ctx, Rect.fromLTWH(v[0], v[1], v[2], v[3]));
                          },
                          child: const UiLabel('적용'))
                    ])));
    if (mounted && result != null) change(() => place(result));
  }

  Widget positionTools() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, runSpacing: 4, children: [
          OutlinedButton.icon(
              key: const ValueKey('move-window'),
              onPressed: () => setState(() {
                    if (relocating) {
                      clearDrawing();
                    } else {
                      clearDrawing();
                      picking = relocating = true;
                    }
                  }),
              icon: Icon(relocating ? Icons.close : Icons.open_with, size: 16),
              label: Text(tr(relocating ? '이동 취소' : '위치 찍기'))),
          OutlinedButton(
              key: const ValueKey('exact-window'),
              onPressed: precision,
              child: Text(tr('위치와 크기'))),
          TextButton(
              key: const ValueKey('fit-window'),
              onPressed: () => change(() => place(textBounds(box, Size(w, h)))),
              child: Text(tr('글자에 맞추기'))),
          if (s.boxes.length > 1)
            IconButton(
                tooltip: trMaybe('맨 앞으로'),
                icon: const Icon(Icons.flip_to_front, size: 19),
                onPressed: selected == s.boxes.length - 1
                    ? null
                    : () => change(() {
                          final b = s.boxes.removeAt(selected);
                          s.boxes.add(b);
                          selected = s.boxes.length - 1;
                        })),
          if (s.boxes.length > 1)
            IconButton(
                tooltip: trMaybe('맨 뒤로'),
                icon: const Icon(Icons.flip_to_back, size: 19),
                onPressed: selected == 0
                    ? null
                    : () => change(() {
                          final b = s.boxes.removeAt(selected);
                          s.boxes.insert(0, b);
                          selected = 0;
                        }))
        ]),
        Text(
            tr(relocating
                ? '지면에서 옮길 위치를 누르세요.'
                : '방향키 0.25 mm  ·  Shift 함께 2 mm'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
      ]);

  Offset? origin, cursor;
  void clearDrawing() {
    origin = cursor = null;
    picking = relocating = false;
  }

  void finishDrawing() {
    final rect =
        Rect.fromPoints(origin!, cursor!).intersect(Rect.fromLTWH(0, 0, w, h));
    final point = origin!;
    setState(clearDrawing);
    if (rect.width < w * .01 || rect.height < h * .01) {
      caption(add: true, point: point);
      return;
    }
    caption(
        add: true,
        blank: CaptionBox(
            '', rect.left / w, rect.top / h, rect.width / w, rect.height / h,
            vertical: rect.height >= rect.width));
  }

  bool guides = true, snap = true, dragging = false;
  double get w => widget.paper.contentWidth;
  double get h => widget.paper.contentHeight - 20;
  int get rows => preview.rows;
  CaptionBox get box => s.boxes[selected];
  Rect frame(int i) {
    if (i < 0) return Rect.fromLTWH(s.x, s.y, s.width, s.height);
    final b = s.boxes[i];
    return Rect.fromLTWH(b.x, b.y, b.w, b.h);
  }

  Rect get area => frame(selected);
  final history = <PageStyle>[];
  void record() {
    future.clear();
    if (history.length >= 40) history.removeAt(0);
    history.add(s.clone());
  }

  void reflow() {
    final across = s.designAcross ?? widget.score.perLine,
        beats = s.designRows ?? widget.score.rows;
    if (preview.columns != across * s.lines || preview.rows != beats) {
      final layout = s;
      preview = widget.score.designed(layout);
      preview.style
        ..designRows = beats
        ..designAcross = across;
    }
  }

  void change(VoidCallback f) {
    setState(() {
      record();
      f();
      reflow();
    });
  }

  double clamp(double n, double a, double b) => n.clamp(a, b).toDouble();
  void place(Rect r, {Rect? startFrame, Map<CaptionBox, Rect>? startTitles,
      int? target}) {
    final index = target ?? selected;
    final min = index < 0 ? .20 : .01;
    final width = clamp(r.width, min, 1), height = clamp(r.height, min, 1);
    final x = clamp(r.left, 0, 1 - width), y = clamp(r.top, 0, 1 - height);
    if (index < 0) {
      final old = startFrame ?? frame(-1);
      if (old.width > 0 && old.height > 0) {
        for (final b in s.boxes) {
          if (b.role != '대곡명란' && b.role != '악곡명란') continue;
          final from = startTitles?[b] ?? Rect.fromLTWH(b.x, b.y, b.w, b.h);
          final bw = clamp(from.width * width / old.width, .01, 1);
          final bh = clamp(from.height * height / old.height, .01, 1);
          b.x = clamp(x + (from.left - old.left) * width / old.width, 0, 1 - bw);
          b.y = clamp(y + (from.top - old.top) * height / old.height, 0, 1 - bh);
          b.w = bw;
          b.h = bh;
        }
      }
      s
        ..x = x
        ..y = y
        ..width = width
        ..height = height;
    } else {
      s.boxes[index]
        ..x = x
        ..y = y
        ..w = width
        ..h = height;
    }
  }

  double initialGap = 0, initialTop = 0, initialBottom = 0;
  Rect base = Rect.zero;
  Offset delta = Offset.zero;
  final canvasCoordinates = GlobalKey();
  final canvasRevision = ValueNotifier<int>(0);
  Offset? pointerStart;
  Map<CaptionBox, Rect>? initialTitles;
  TitleColumn? initialTitleColumn;
  Rect initialScoreFrame = Rect.zero;
  double sharedStart = 0;
  // Convert through the fixed page render box, including FittedBox and zoom.
  // Unlike a moving handle's own local delta, these coordinates do not drift.
  Offset pagePoint(Offset global) {
    final render = canvasCoordinates.currentContext?.findRenderObject();
    return render is RenderBox ? render.globalToLocal(global) : global;
  }
  void redrawCanvas() => canvasRevision.value++;

  double? vx, hy;
  void start(int i, DragStartDetails details) {
    record();
    setState(() {
      selected = i;
      dragging = true;
      base = area;
      initialScoreFrame = frame(-1);
      initialTitleColumn = i < 0 ? null : s.titleColumnOf(box);
      initialTitles = i < 0 || initialTitleColumn != null ? {
        for (final b in s.boxes)
          if (b.role == '대곡명란' || b.role == '악곡명란')
            b: Rect.fromLTWH(b.x, b.y, b.w, b.h),
      } : null;
      pointerStart = pagePoint(details.globalPosition);
      delta = Offset.zero;
    });
  }

  bool maintaining = false;
  void drag(DragUpdateDetails d, [Grip? grip]) {
    final origin = pointerStart;
    if (origin == null) return;
    final movement = pagePoint(d.globalPosition) - origin;
    delta = Offset(movement.dx / w, movement.dy / h);
    final keys = HardwareKeyboard.instance;
    final useSnap = snap && keys.isControlPressed && !keys.isAltPressed;
    maintaining = keys.isShiftPressed && (grip?.corner ?? false);
    // An attached title's side handle is the same physical rule as the
    // adjoining column. Moving the title body or a corner is still freeform.
    final linked = initialTitleColumn == TitleColumn.outer && grip == Grip.left ||
        initialTitleColumn == TitleColumn.inner && grip == Grip.right
        ? TitleBoundary.joint
        : initialTitleColumn == TitleColumn.inner && grip == Grip.left
            ? TitleBoundary.score : null;
    if (linked != null) {
      final edge = grip == Grip.left ? base.left : base.right;
      s.moveTitleBoundary(linked, edge + delta.dx);
      vx = hy = null;
      redrawCanvas();
      return;
    }
    if (initialTitleColumn == TitleColumn.outer && grip == Grip.right) {
      final result = resizeFrame(preview, -1, initialScoreFrame, delta,
          Size(w, h), Grip.right, proportional: false, snap: useSnap);
      vx = result.x;
      hy = result.y;
      place(result.rect, target: -1, startFrame: initialScoreFrame,
          startTitles: initialTitles);
      redrawCanvas();
      return;
    }
    final result = grip == null
        ? alignFrame(preview, selected, base.shift(delta), Size(w, h),
            snap: useSnap, collectGuides: useSnap)
        : resizeFrame(preview, selected, base, delta, Size(w, h), grip,
            proportional: maintaining, snap: useSnap);
    vx = result.x;
    hy = result.y;
    place(result.rect, startFrame: base, startTitles: initialTitles);
    redrawCanvas();
  }

  void end() => setState(() {
        maintaining = false;
        dragging = false;
        pointerStart = null;
        initialTitles = null;
        initialTitleColumn = null;
        vx = hy = null;
      });
  Future<void> newWindow() async {
    final role = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(title: Text(tr('창 추가')), children: [
              for (final item in const [
                ('대곡명란', '모음곡이나 전체 작품의 이름'),
                ('악곡명란', '개별 악곡의 이름'),
                ('장 표시란', '장의 시작이나 순서'),
                ('악기명란', '악기 또는 성부'),
                ('작곡자란', '작곡·편곡 또는 채보자'),
                ('자유 창', '가사, 설명, 주석')
              ])
                ListTile(
                    key: ValueKey('window-${item.$1}'),
                    leading: Icon(item.$1 == '대곡명란' || item.$1 == '악곡명란'
                        ? Icons.view_column_outlined
                        : Icons.title_rounded),
                    title: Text(tr(item.$1)),
                    subtitle: Text(tr(item.$2)),
                    onTap: () => Navigator.pop(ctx, item.$1))
            ]));
    if (!mounted || role == null) return;
    final first = !s.boxes.any((b) => b.role == role);
    final outer = role == '대곡명란' && first,
        inner = role == '악곡명란' && first && !s.hasTitle;
    final margin = clamp(s.outer, .115, .3), inside = clamp(s.inner, .09, .3);
    final width = s.width;
    final top = s.y;
    final start = s.x;
    final slot = s.boxes.where((b) => b.role == role).length;
    final b = s.newCaption('')
      ..role = role
      ..startAtQuarter = role == '대곡명란' || role == '악곡명란'
      ..bold = outer || inner || role == '장 표시란'
      ..spacing = 2;
    if (outer || inner) {
      b
        ..x = start + width * (1 - (outer ? margin : s.outer + inside))
        ..y = top + (inner ? s.top : 0) * s.height
        ..w = width * (outer ? margin : inside)
        ..h = s.height * (inner ? s.body : 1)
        ..size = outer ? 24 : 20;
    } else if (role == '장 표시란' || role == '악기명란' || role == '작곡자란') {
      final isBottom = role == '작곡자란';
      final chapter = role == '장 표시란';
      final len = width * (1 - s.inner - s.outer);
      final ht = s.height * (isBottom ? s.bottom : s.top);
      final bw =
          clamp(chapter ? len / preview.perLine * .65 : len * .32, .035, .36);
      b
        ..x = clamp(
            start +
                len -
                (chapter
                    ? ((slot % preview.perLine) + .5) * len / preview.perLine +
                        bw / 2
                    : len - bw * .1),
            0,
            1 - bw)
        ..y = clamp(
            top + (isBottom ? s.height - ht : 0), 0, 1 - clamp(ht, .035, .3))
        ..w = bw
        ..h = clamp(ht, .035, .3)
        ..vertical = chapter
        ..size = 14
        ..spacing = 1;
    } else {
      b
        ..frame = false
        ..size = 16;
    }
    final ok = await editCaption(context, b, creating: true, design: true);
    if (!mounted || ok != 'apply') return;
    change(() {
      if (outer) {
        s.originalOuter = s.outer;
        s.setOuterWidth(margin);
      }
      if (inner) {
        s.originalInner = s.inner;
        s.inner = inside;
      }
      s.boxes.add(b);
      selected = s.boxes.length - 1;
      closed.remove('창');
      clearDrawing();
    });
  }

  Future<void> setPattern() async {
    String text = s.groups.isEmpty ? '$rows' : s.groups.join('+');
    String? err;
    final value = await showDialog<List<int>>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) => AlertDialog(
                    title: Text(tr('대강 나누기 · $rows정간')),
                    scrollable: true,
                    content: TextFormField(
                        initialValue: text,
                        autofocus: true,
                        onChanged: (v) => text = v,
                        decoration: InputDecoration(
                            labelText: trMaybe('대강별 정간 수'),
                            hintText: '6+4+4+6',
                            errorText: trMaybe(err))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const UiLabel('취소')),
                      FilledButton(
                          onPressed: () {
                            final gs = text
                                .trim()
                                .split(RegExp(r'[+·,\s]+'))
                                .map((v) => int.tryParse(v) ?? 0)
                                .toList();
                            if (gs.any((v) => v < 1 || v > 32) ||
                                gs.reduce((a, b) => a + b) != rows) {
                              update(() => err = '합계를 $rows정간으로 맞춰 주세요.');
                              return;
                            }
                            Navigator.pop(ctx, gs.length == 1 ? <int>[] : gs);
                          },
                          child: const UiLabel('확인'))
                    ])));
    if (mounted && value != null) change(() => s.groups = value);
  }

  Future<void> caption(
      {bool add = false, Offset? point, CaptionBox? blank}) async {
    final draft = add
        ? blank ?? s.newCaption(s.boxes.isEmpty ? preview.title : '')
        : CaptionBox.read(box.toJson());
    if (point != null) {
      draft.x = clamp(point.dx / w - draft.w / 2, 0, 1 - draft.w);
      draft.y = clamp(point.dy / h - draft.h / 2, 0, 1 - draft.h);
    }
    final action =
        await editCaption(context, draft, creating: add, design: true);
    if (!mounted || action == null) return;
    change(() {
      if (add) {
        s.boxes.add(draft);
        selected = s.boxes.length - 1;
      } else {
        selected = s.editBox(selected, draft, action);
      }
    });
  }

  void groups(int count) => change(() {
        s.groups = count == 1
            ? []
            : List.generate(
                count, (i) => rows ~/ count + (i < rows % count ? 1 : 0));
      });
  double get startY => s.y + s.top * s.height;
  double get span => s.height * s.body;
  double previewZoom = 1;
  final previewPan = ValueNotifier<Offset>(Offset.zero);
  Size viewport = Size.zero;
  bool handTool = false, spacePan = false;
  double pinchZoom = 1;
  Offset pinchPan = Offset.zero, pinchAnchor = Offset.zero;

  double get fittedScale => viewport.isEmpty ? 1 :
      math.min(viewport.width / widget.paper.width,
          viewport.height / widget.paper.height);

  Offset boundedPan(Offset value, double zoom) {
    final scale = fittedScale * zoom;
    final x = math.max(0.0, (widget.paper.width * scale - viewport.width) / 2);
    final y = math.max(0.0, (widget.paper.height * scale - viewport.height) / 2);
    return Offset(value.dx.clamp(-x, x).toDouble(),
        value.dy.clamp(-y, y).toDouble());
  }

  void panBy(Offset delta) {
    previewPan.value = boundedPan(
        boundedPan(previewPan.value, previewZoom) + delta, previewZoom);
  }

  void zoomTo(double value, {Offset? anchor, bool reset = false}) {
    final next = value.clamp(.25, 3.0).toDouble();
    if (reset) {
      previewPan.value = Offset.zero;
    } else {
      final ratio = next / previewZoom;
      final pivot = (anchor ?? viewport.center(Offset.zero)) -
          viewport.center(Offset.zero);
      previewPan.value = boundedPan(
          boundedPan(previewPan.value, previewZoom) * ratio + pivot * (1 - ratio),
          next);
    }
    setState(() {
      previewZoom = next;
      if (next <= 1) {
        handTool = false;
        spacePan = false;
      }
    });
  }

  Widget zoomCanvas() => LayoutBuilder(builder: (context, constraints) {
    viewport = Size(constraints.maxWidth, constraints.maxHeight);
    final pageScale = fittedScale * previewZoom;
    return ClipRect(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerSignal: (event) {
          if (event is! PointerScrollEvent || dragging || picking) return;
          final keys = HardwareKeyboard.instance;
          if (keys.isControlPressed || keys.isMetaPressed) {
            zoomTo(previewZoom * math.exp(-event.scrollDelta.dy / 400),
                anchor: event.localPosition);
          } else if (previewZoom > 1) {
            panBy(-event.scrollDelta);
          }
        },
        onPointerPanZoomStart: (event) {
          pinchZoom = previewZoom;
          pinchPan = boundedPan(previewPan.value, previewZoom);
          pinchAnchor = event.localPosition - viewport.center(Offset.zero);
        },
        onPointerPanZoomUpdate: (event) {
          if (dragging || picking) return;
          final next = (pinchZoom * event.scale).clamp(.25, 3.0).toDouble();
          final ratio = next / pinchZoom;
          previewPan.value = boundedPan(
              pinchPan * ratio + pinchAnchor * (1 - ratio) + event.pan, next);
          if (next != previewZoom) {
            setState(() {
              previewZoom = next;
              if (next <= 1) {
                handTool = false;
                spacePan = false;
              }
            });
          }
        },
        child: Stack(fit: StackFit.expand, children: [
          ValueListenableBuilder<Offset>(
            valueListenable: previewPan,
            child: Transform.scale(
                scale: previewZoom,
                alignment: Alignment.center,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: ValueListenableBuilder<int>(
                    valueListenable: canvasRevision,
                    builder: (_, __, ___) => RepaintBoundary(child: canvas(pageScale)),
                  ),
                )),
            builder: (_, offset, child) => Transform.translate(
                offset: boundedPan(offset, previewZoom), child: child),
          ),
          if ((handTool || spacePan) && previewZoom > 1 && !picking)
            Positioned.fill(child: MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: GestureDetector(
                    key: const ValueKey('design-pan-surface'),
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (d) => panBy(d.delta)))),
        ]),
      ),
    );
  });

  Widget zoomBar() => Row(children: [
    IconButton(key: const ValueKey('design-hand-tool'), tooltip: trMaybe('손 도구 · Space를 누르고 이동'),
        isSelected: handTool, selectedIcon: const Icon(Icons.pan_tool),
        onPressed: previewZoom <= 1 ? null : () => setState(() => handTool = !handTool),
        icon: const Icon(Icons.pan_tool_outlined)),
    IconButton(tooltip: '−', onPressed: () => zoomTo(previewZoom - .05), icon: const Icon(Icons.remove)),
    Expanded(child: Slider(key: const ValueKey('design-zoom'), min: .25, max: 3,
        value: previewZoom, onChanged: (v) => zoomTo(v))),
    IconButton(tooltip: '+', onPressed: () => zoomTo(previewZoom + .05), icon: const Icon(Icons.add)),
    TextButton(key: const ValueKey('design-zoom-reset'), onPressed: () => zoomTo(1, reset: true),
        child: Text('${(previewZoom * 100).round()}%')),
  ]);

  Widget canvas(double pageScale) {
    final p = widget.paper;
    final a = area;
    const color = sheetAccent;
    Widget marker(double x, double y, double width, double height, Color c) =>
        Positioned(
            left: x,
            top: y,
            width: width,
            height: height,
            child: IgnorePointer(child: ColoredBox(color: c)));
    Widget target(int i) {
      final b = frame(i);
      return Positioned(
          key: ValueKey('design-target-$i'),
          left: w * b.left,
          top: h * b.top,
          width: w * b.width,
          height: h * b.height,
          child: MouseRegion(
              cursor: movePointer(dragging && selected == i),
              key: ValueKey('move-text-$i'),
              child: GestureDetector(
                  key: ValueKey('area-$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => selected = i),
                  onDoubleTap: i < 0
                      ? null
                      : () {
                          setState(() => selected = i);
                          caption();
                        },
                  dragStartBehavior: DragStartBehavior.down,
                  onPanStart: (d) => start(i, d),
                  onPanUpdate: (d) => drag(d),
                  onPanEnd: (_) => end(),
                  onPanCancel: end,
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          border: Border.all(
                              color: i == selected
                                  ? color
                                  : Colors.transparent,
                              width: 1.6))))));
    }

    final geo = ScoreGeometry(preview, s.width * w, s.height * h);
    final dividers = <double>[];
    Widget divider(int i, int lineIndex) {
      final row = s.groups.take(i + 1).reduce((a, b) => a + b);
      final center = geo.lineTop(lineIndex) + geo.beatHeight * row;
      dividers.add(center);
      return Positioned(
          left: clamp(s.x * w - 23, 0, w - 32),
          top: s.y * h + center - 13,
          width: 32,
          height: 26,
          child: MouseRegion(
              cursor: SystemMouseCursors.resizeUpDown,
              child: Tooltip(
                  message: trMaybe('대강 경계 · 위아래로 이동'),
                  child: GestureDetector(
                      key: ValueKey(lineIndex == 0
                          ? 'boundary-$i'
                          : 'boundary-$lineIndex-$i'),
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (d) {
                        record();
                        pointerStart = pagePoint(d.globalPosition);
                        base = Rect.fromLTWH(0, row.toDouble(), 0, 0);
                      },
                      onVerticalDragUpdate: (d) {
                        if (pointerStart == null) return;
                        delta = pagePoint(d.globalPosition) - pointerStart!;
                        final prev =
                            s.groups.take(i).fold<int>(0, (a, b) => a + b);
                        final sum = s.groups[i] + s.groups[i + 1];
                        final n =
                            (base.top + delta.dy / geo.beatHeight).round() -
                                prev;
                        s.groups[i] = n.clamp(1, sum - 1).toInt();
                        s.groups[i + 1] = sum - s.groups[i];
                        redrawCanvas();
                      },
                      onVerticalDragEnd: (_) => end(),
                      onVerticalDragCancel: end,
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                              width: 32,
                              height: 22,
                              decoration: BoxDecoration(
                                  color: const Color(0xff52565c),
                                  borderRadius: BorderRadius.circular(5)),
                              child: const Icon(Icons.drag_handle,
                                  color: Colors.white, size: 18)))))));
    }

    final grid = geo.grid, units = geo.units, gap = geo.band;
    Widget handle(String id, String label, double x, double y,
        {bool sideways = false}) {
      final upper = id == 'top';
      return Positioned(
          left: clamp(x - 18, 0, w - 36),
          top: clamp(y - 18, 0, h - 36),
          width: 36,
          height: 36,
          child: MouseRegion(
              cursor: sideways
                  ? SystemMouseCursors.resizeLeftRight
                  : SystemMouseCursors.resizeUpDown,
              child: Tooltip(
                  message: trMaybe(label),
                  child: GestureDetector(
                      key: ValueKey('margin-$id'),
                      behavior: HitTestBehavior.opaque,
                      dragStartBehavior: DragStartBehavior.down,
                      onPanStart: (d) {
                        record();
                        pointerStart = pagePoint(d.globalPosition);
                        initialGap = gap;
                        initialTop = s.top;
                        initialBottom = s.bottom;
                      },
                      onPanUpdate: (d) {
                        if (pointerStart == null) return;
                        delta = pagePoint(d.globalPosition) - pointerStart!;
                          if (sideways) {
                            final width = clamp(initialGap - delta.dx, 0,
                                grid * 3 / (units + 3));
                            s.leading = clamp(width * units / (grid - width),
                                s.hasTitle ? .5 : 0, 3);
                          } else {
                            final dist = delta.dy / (h * s.height);
                            var value = clamp(
                                upper
                                    ? initialTop + dist
                                    : initialBottom - dist,
                                0,
                                .30);
                            final other = upper ? s.bottom : s.top;
                            if (snap &&
                                HardwareKeyboard.instance.isControlPressed &&
                                !HardwareKeyboard.instance.isAltPressed &&
                                (value - other).abs() * h * s.height < 5)
                              value = other;
                            if (upper) {
                              s.top = value;
                            } else {
                              s.bottom = value;
                            }
                          }
                        redrawCanvas();
                      },
                      onPanEnd: (_) => end(),
                      onPanCancel: end,
                      child: Center(
                          child: Container(
                              width: sideways ? 23 : 36,
                              height: sideways ? 36 : 23,
                              decoration: BoxDecoration(
                                  color: const Color(0xff52565c),
                                  borderRadius: BorderRadius.circular(6)),
                              child: Icon(
                                  sideways ? Icons.swap_horiz : Icons.swap_vert,
                                  size: 20,
                                  color: Colors.white)))))));
    }

    Widget titleRule(TitleBoundary boundary) {
      final joint = boundary == TitleBoundary.joint;
      final edge = joint ? s.titleJoint : s.titleScoreEdge;
      final from = joint || s.hasTitle ? s.y : startY;
      final height = joint || s.hasTitle ? s.height : span;
      final scale = pageScale.clamp(.15, 8.0).toDouble();
      final hit = (12 / scale).clamp(5.0, 36.0).toDouble();
      return Positioned(
          key: ValueKey('title-boundary-${boundary.name}'),
          left: clamp(edge * w - hit / 2, 0, w - hit),
          top: from * h,
          width: hit,
          height: height * h,
          child: MouseRegion(
              cursor: SystemMouseCursors.resizeLeftRight,
              child: Tooltip(
                  message: trMaybe(joint
                      ? '대곡명란과 악곡명란의 공용 경계 · 좌우 조절'
                      : '악곡명란과 정간 영역의 공용 경계 · 좌우 조절'),
                  child: GestureDetector(
                      key: ValueKey('drag-title-${boundary.name}'),
                      behavior: HitTestBehavior.opaque,
                      dragStartBehavior: DragStartBehavior.down,
                      onHorizontalDragStart: (d) {
                        record();
                        pointerStart = pagePoint(d.globalPosition);
                        sharedStart = joint ? s.titleJoint : s.titleScoreEdge;
                        dragging = true;
                        redrawCanvas();
                      },
                      onHorizontalDragUpdate: (d) {
                        if (pointerStart == null) return;
                        final dx = (pagePoint(d.globalPosition).dx -
                            pointerStart!.dx) / w;
                        s.moveTitleBoundary(boundary, sharedStart + dx);
                        redrawCanvas();
                      },
                      onHorizontalDragEnd: (_) => end(),
                      onHorizontalDragCancel: end,
                      child: Align(
                          alignment: const Alignment(0, -.65),
                          child: Container(
                              width: 6 / scale,
                              height: 24 / scale,
                              decoration: BoxDecoration(
                                  color: const Color(0xff52565c),
                                  borderRadius: BorderRadius.circular(3 / scale),
                                  border: Border.all(color: Colors.white,
                                      width: 1 / scale))))))));
    }

    return MediaQuery(
        data: MediaQuery.of(context).copyWith(
            gestureSettings: const DeviceGestureSettings(touchSlop: 2)),
        child: SizedBox.expand(
            child: FittedBox(
                child: SizedBox(
                    width: p.width,
                    height: p.height,
                    child: Stack(children: [
                      MouseRegion(
                          key: const ValueKey('move-score'),
                          cursor: movePointer(dragging && selected < 0),
                          child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => selected = -1),
                              dragStartBehavior: DragStartBehavior.down,
                              onPanStart: (d) => start(-1, d),
                              onPanUpdate: (d) => drag(d),
                              onPanEnd: (_) => end(),
                              onPanCancel: end,
                              child: ScoreSheet(
                                paper: p,
                                score: preview,
                                ruleStart: record,
                                showRuleGrip: true,
                                editTitle: editSong,
                                editRhythm: editDrum,
                                ruleChange: (v) {
                                  s.rulePosition = v;
                                  redrawCanvas();
                                },
                                ruleEnd: end,
                                lockText: true,
                                insert: (x, y, bw, bh, vertical) => caption(
                                    add: true,
                                    blank: CaptionBox(
                                        '',
                                        clamp(x, 0, 1 - bw),
                                        clamp(y, 0, 1 - bh),
                                        clamp(bw, .01, 1),
                                        clamp(bh, .01, 1),
                                        vertical: vertical)),
                              ))),
                      Positioned(
                          left: p.margin,
                          top: p.margin,
                          width: w,
                          height: h,
                          child: Stack(key: canvasCoordinates, clipBehavior: Clip.none, children: [
                            if (guides && (dragging || picking)) ...[
                              for (final x in [.25, .5, .75])
                                marker(w * x, 0, 1, h, guideInk),
                              for (final y in [.25, .5, .75])
                                marker(0, h * y, w, 1, guideInk),
                              if (vx != null)
                                marker(vx! * w, 0, 1.5, h, snapInk),
                              if (hy != null)
                                marker(0, hy! * h, w, 1.5, snapInk),
                            ],
                            if (selected == -1)
                              Positioned(
                                  left: w * s.x,
                                  top: h * s.y,
                                  width: w * s.width,
                                  height: h * s.height,
                                  child: IgnorePointer(
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: color, width: 1.6))))),
                            if (selected < 0) ...[
                              handle(
                                  'top',
                                  '위쪽 여백 높이',
                                  s.x * w + geo.marginEnd * .38,
                                  startY * h - clamp(geo.top * .5, 0, 16)),
                              handle(
                                  'bottom',
                                  '아래쪽 여백 높이',
                                  s.x * w + geo.marginEnd * .38,
                                  (startY + span) * h +
                                      clamp(s.bottom * geo.height * .5, 0, 16)),
                              handle(
                                  'leading',
                                  '첫 행 앞 여백',
                                  s.x * w +
                                      grid -
                                      gap +
                                      clamp((geo.marginEnd - geo.end) * .42, 0,
                                          15),
                                  startY * h + geo.lineHeight * .22,
                                  sideways: true),
                            ],
                            for (int i = 0; i < s.boxes.length; i++)
                              if (i != selected) target(i),
                            if (selected >= 0) target(selected),
                            if (selected == -1)
                              for (int k = 0; k < s.lines; k++)
                                for (int i = 0; i < s.groups.length - 1; i++)
                                  divider(i, k),
                            if (!picking && s.outer > 0)
                              titleRule(TitleBoundary.joint),
                            if (!picking && s.inner > 0)
                              titleRule(TitleBoundary.score),
                            if (!picking)
                              Positioned.fill(
                                  child: DesignHandles(
                                      area: a,
                                      page: Size(w, h),
                                      screenScale: pageScale,
                                      grid: selected < 0,
                                      dividers: dividers,
                                      shift: maintaining,
                                      start: (d) => start(selected, d),
                                      end: end,
                                      update: drag)),
                            if (picking)
                              Positioned.fill(
                                  child: MouseRegion(
                                      cursor: SystemMouseCursors.precise,
                                      child: GestureDetector(
                                          key: const ValueKey('pick-caption'),
                                          behavior: HitTestBehavior.opaque,
                                          dragStartBehavior:
                                              DragStartBehavior.down,
                                          onPanStart: (d) => setState(() {
                                                origin =
                                                    cursor = d.localPosition;
                                              }),
                                          onPanUpdate: (d) => setState(() =>
                                              cursor = Offset(
                                                  clamp(
                                                      d.localPosition.dx, 0, w),
                                                  clamp(d.localPosition.dy, 0,
                                                      h))),
                                          onPanCancel: () {
                                            if (origin != null)
                                              setState(clearDrawing);
                                          },
                                          onPanEnd: (_) {
                                            if (relocating && cursor != null) {
                                              relocate(cursor!);
                                              return;
                                            }
                                            if (origin != null) finishDrawing();
                                          },
                                          onTapUp: (d) {
                                            if (relocating) {
                                              relocate(d.localPosition);
                                              return;
                                            }
                                            setState(clearDrawing);
                                            caption(
                                                add: true,
                                                point: d.localPosition);
                                          },
                                          child: const ColoredBox(
                                              color: Color(0x0e92542d))))),
                            if (picking && origin != null)
                              Positioned.fromRect(
                                  rect: Rect.fromPoints(origin!, cursor!),
                                  child: IgnorePointer(
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: color, width: 2),
                                              color:
                                                  const Color(0x2292542d))))),
                          ]))
                    ])))));
  }

  Widget band(
          String label, double value, double max, ValueChanged<double> apply) =>
      Row(children: [
        Text(tr(label)),
        Expanded(
            child: Slider(
                value: value,
                max: max,
                onChangeStart: (_) => record(),
                onChanged: (v) => setState(() => apply(v)))),
        Text('${(value * 100).round()}%')
      ]);
  Future<void> editSong() async {
    if (!s.hasTitle) return;
    final draft = CaptionBox.read(s.songBox!.toJson());
    final action = await editCaption(context, draft,
        creating: false, design: true, song: true);
    if (action == 'apply' && mounted) change(() => s.songBox = draft);
  }

  Future<void> editDrum(int track, int beat) async {
    final data = await editRhythm(context, s.rhythms[track], rows, beat);
    if (data != null && mounted) change(() => s.rhythms[track] = data);
  }

  Future<bool> confirm(String title, String text, String action) async =>
      await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: Text(tr(title)),
                  content: Text(tr(text)),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const UiLabel('취소')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr(action))),
                  ])) ??
      false;
  Future<void> removeDrum() async {
    if (s.rhythms.first.isNotEmpty &&
        !await confirm('장단 행 삭제', '첫 각에 입력한 장단 기호도 삭제됩니다.', '삭제')) return;
    if (mounted) change(() => s.rhythms.clear());
  }

  Future<void> applyPage() async {
    if (!preview.fitsGaps(s)) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('기호가 있는 행간은 너비를 0으로 줄일 수 없습니다.'))));
      return;
    }
    final lost = widget.score.lostContent(rows, preview.perLine, s) +
        widget.score.style.lostRhythms(rows) +
        widget.score.style.meters.entries
            .where((e) =>
                e.key >= preview.columns ||
                e.value.reduce((a, b) => a + b) > rows)
            .length;
    if (lost > 0 &&
        !await confirm(
            rows == widget.score.rows ? '줄 수 줄이기' : '정간 수 줄이기',
            '새 배치의 범위 밖에 있는 음·기호·각별 장단 설정 $lost개가 삭제됩니다. 계속하시겠습니까?',
            '줄이기')) return;
    if (mounted)
      Navigator.pop(
          context,
          s.clone()
            ..designRows = rows
            ..designAcross = preview.perLine);
  }

  final closed = <String>{'행간과 여백', '크기와 표시', '정렬과 보조선'};
  static const sections = [
    '줄 배치',
    '대강',
    '창',
    '장단',
    '텍스트',
    '행간과 여백',
    '크기와 표시',
    '정렬과 보조선'
  ];
  Widget panel(String title, IconData icon, List<Widget> children,
      {String? info}) {
    final folded = closed.contains(title);
    final p = context.studio;
    return Container(
        key: anchors[title],
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: p.panel,
            border: Border.all(color: p.divider)),
        child: Material(
            color: p.panel,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                      button: true,
                      expanded: !folded,
                      child: InkWell(
                          key: ValueKey('section-$title'),
                          onTap: () => setState(() {
                                if (folded) {
                                  closed.remove(title);
                                } else {
                                  closed.add(title);
                                }
                              }),
                          child: Container(
                              color: folded ? p.panel : p.keyCap,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(children: [
                                Icon(icon, size: 18, color: p.accent),
                                const SizedBox(width: 9),
                                Expanded(
                                    child: Text(tr(title),
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: p.ink))),
                                if (info != null)
                                  Text(tr(info),
                                      style: TextStyle(
                                          fontSize: 12, color: p.muted)),
                                const SizedBox(width: 6),
                                Icon(
                                    folded
                                        ? Icons.chevron_right
                                        : Icons.expand_more,
                                    size: 18,
                                    color: p.muted)
                              ])))),
                  if (!folded)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(10, 7, 10, 6),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children))
                ])));
  }

  Widget controls() {
    final p = context.studio;
    final n = s.groups.isEmpty ? 1 : s.groups.length;
    final count = preview.perLine;
    final small = TextStyle(color: p.muted, fontSize: 12, height: 1.45);
    Widget option(String label, bool enabled, ValueChanged<bool> onChange,
            {String? id}) =>
        Row(children: [
          Expanded(
              child: Text(tr(label), style: const TextStyle(fontSize: 14))),
          Switch(
              key: id == null ? null : ValueKey(id),
              value: enabled,
              onChanged: onChange)
        ]);
    return Column(children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 7, 8, 7),
          child: Row(children: [
            Expanded(
                child: Text(tr('구성 도구'),
                    style: Theme.of(context).textTheme.titleMedium)),
            IconButton(
                tooltip: trMaybe('모두 접기'),
                onPressed: () => setState(() => closed.addAll(sections)),
                icon: const Icon(Icons.unfold_less_rounded, size: 18)),
            IconButton(
                tooltip: trMaybe('모두 펼치기'),
                onPressed: () => setState(() => closed.clear()),
                icon: const Icon(Icons.unfold_more_rounded, size: 18)),
          ])),
      Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(children: [
            for (final e in {
              '배치': '줄 배치',
              '창': '창',
              '장단': '장단',
              '행간': '행간과 여백',
              '정렬': '정렬과 보조선'
            }.entries)
              Expanded(
                  child: TextButton(
                      key: ValueKey('jump-${e.key}'),
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      onPressed: () => jump(e.value),
                      child: Text(tr(e.key))))
          ])),
      Expanded(
          child: SingleChildScrollView(
              controller: scroll,
              primary: false,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    panel(
                        '줄 배치',
                        Icons.view_agenda_outlined,
                        [
                          Row(children: [
                            for (final b in [20, 12, 10, 6, 4])
                              Expanded(
                                  child: TextButton(
                                      key: ValueKey('meter-$b'),
                                      onPressed: () => dimensions(b, count),
                                      style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 34),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          backgroundColor:
                                              rows == b ? p.keyCap : null),
                                      child: Text(tr('${b}박'),
                                          style:
                                              const TextStyle(fontSize: 13))))
                          ]),
                          Row(children: [
                            for (final isBeat in [true, false])
                              Expanded(
                                  child: Row(children: [
                                Text(tr(isBeat ? '정간' : '각/줄'), style: small),
                                for (int d in [-1, 0, 1])
                                  Expanded(
                                      child: d == 0
                                          ? Text('${isBeat ? rows : count}',
                                              textAlign: TextAlign.center)
                                          : IconButton(
                                              key: ValueKey(
                                                  '${isBeat ? "beats" : "across"}-$d'),
                                              padding: EdgeInsets.zero,
                                              iconSize: 16,
                                              visualDensity:
                                                  VisualDensity.compact,
                                              tooltip:
                                                  '${tr(isBeat ? "한 각의 정간 수" : "한 줄의 각 수")} ${tr(d < 0 ? "줄이기" : "늘리기")}',
                                              onPressed: (isBeat ? rows : count) + d < 1 ||
                                                      (isBeat ? rows : count) + d >
                                                          32
                                                  ? null
                                                  : () => dimensions(isBeat ? rows + d : rows,
                                                      isBeat ? count : count + d,
                                                      auto: isBeat),
                                              icon: Icon(d < 0
                                                  ? Icons.remove_circle_outline
                                                  : Icons.add_circle_outline)))
                              ]))
                          ]),
                          Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                  color: p.keyCap,
                                  borderRadius: BorderRadius.circular(10)),
                              child: Row(children: [
                                for (int i = 0; i <= 4; i++)
                                  Expanded(child: Builder(builder: (ctx) {
                                    final on = i == 0
                                        ? s.automaticLines
                                        : !s.automaticLines && s.lines == i;
                                    return TextButton(
                                        key: ValueKey('lines-$i'),
                                        onPressed: () => pickLines(i),
                                        style: TextButton.styleFrom(
                                            backgroundColor:
                                                on ? p.accent : null,
                                            foregroundColor:
                                                on ? p.contrast : p.ink,
                                            minimumSize: const Size(0, 33),
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            padding: EdgeInsets.zero),
                                        child: Text(tr(i == 0 ? '자동' : '$i줄'),
                                            style:
                                                const TextStyle(fontSize: 13)));
                                  }))
                              ])),
                          const SizedBox(height: 8),
                          Text(
                              tr('$count각 × ${s.lines}줄   ·   한 쪽 ${s.lines * count}장단'),
                              key: const ValueKey('page-capacity'),
                              style: small),
                          if (s.lines != suggestedLines(rows))
                            TextButton(
                                key: const ValueKey('suggest-lines'),
                                onPressed: () => pickLines(0),
                                child: Text(tr(
                                    '$rows박 자동 배치 · ${suggestedLines(rows)}줄로 변경'))),
                          if (s.lines > 1)
                            band('줄 사이 여백', s.lineGap, .15,
                                (v) => s.lineGap = v),
                        ],
                        info: '$rows박 · ${s.lines}줄'),
                    panel(
                        '대강',
                        Icons.table_rows_outlined,
                        [
                          Row(children: [
                            IconButton(
                                tooltip: trMaybe('대강 줄이기'),
                                onPressed: n > 1 ? () => groups(n - 1) : null,
                                icon: const Icon(Icons.remove_circle_outline,
                                    size: 19)),
                            Expanded(
                                child: TextButton(
                                    key: const ValueKey('edit-daegang'),
                                    onPressed: setPattern,
                                    child: Text(
                                        tr(n == 1
                                            ? '나누지 않음'
                                            : s.groups.join(' + ')),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: p.ink, fontSize: 14)))),
                            IconButton(
                                key: const ValueKey('more-groups'),
                                tooltip: trMaybe('대강 늘리기'),
                                onPressed:
                                    n < rows ? () => groups(n + 1) : null,
                                icon: const Icon(Icons.add_circle_outline,
                                    size: 19))
                          ]),
                          if (n > 1)
                            Text(tr('숫자를 눌러 입력하거나 갈색 손잡이를 끌어 조절하세요.'),
                                style: small)
                        ],
                        info: '$n대강'),
                    panel(
                        '창',
                        Icons.view_sidebar_outlined,
                        [
                          FilledButton.tonalIcon(
                              key: const ValueKey('add-window'),
                              onPressed: newWindow,
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(tr('창 추가'))),
                          if (selected >= 0 && box.role.isNotEmpty)
                            positionTools(),
                          for (int i = 0; i < s.boxes.length; i++)
                            if (s.boxes[i].role.isNotEmpty)
                              Row(children: [
                                Expanded(
                                    child: TextButton(
                                        onPressed: () =>
                                            setState(() => selected = i),
                                        child: Text(
                                            '${tr(s.boxes[i].role)} · ${s.boxes[i].text}',
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1))),
                                IconButton(
                                    tooltip: trMaybe('창 편집'),
                                    onPressed: () {
                                      setState(() => selected = i);
                                      caption();
                                    },
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 17)),
                                IconButton(
                                    tooltip: trMaybe('창 삭제'),
                                    onPressed: () => change(() {
                                          s.removeCaption(i);
                                          selected = -1;
                                        }),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 17))
                              ]),
                          option(
                              '악곡명란 · 구분선 고정',
                              s.hasTitle,
                              (v) =>
                                  change(() => s.toggleTitle(v, preview.title)),
                              id: 'add-song'),
                          if (s.hasTitle) ...[
                            TextButton.icon(
                                key: const ValueKey('free-title'),
                                onPressed: freeTitle,
                                icon: const Icon(Icons.open_with, size: 16),
                                label: Text(tr('고정 해제 후 자유 배치'))),
                            Row(children: [
                              Icon(Icons.swap_horiz_rounded,
                                  size: 18, color: p.accent),
                              const SizedBox(width: 6),
                              Expanded(
                                  child: Text(tr('세로선을 좌우로 끌어 너비를 조절하세요.'),
                                      style: small))
                            ]),
                            const SizedBox(height: 7),
                            OutlinedButton.icon(
                                key: const ValueKey('edit-song'),
                                onPressed: editSong,
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: Text(s.songBox!.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis)),
                            const SizedBox(height: 6),
                          ],
                        ],
                        info:
                            '${s.boxes.where((b) => b.role.isNotEmpty).length + (s.hasTitle ? 1 : 0)}개'),
                    panel('장단', Icons.library_music_outlined, [
                      if (s.rhythms.isEmpty)
                        OutlinedButton.icon(
                            key: const ValueKey('add-rhythm'),
                            onPressed: () => change(() => s.rhythms.add({})),
                            icon: const Icon(Icons.add, size: 17),
                            label: Text(tr('장단 추가')))
                      else
                        Row(children: [
                          Expanded(
                              child: OutlinedButton.icon(
                                  key: const ValueKey('edit-rhythm'),
                                  onPressed: () => editDrum(0, 0),
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 16),
                                  label: Text(tr('장단 기호 입력')))),
                          IconButton(
                              tooltip: trMaybe('장단 행 삭제'),
                              onPressed: removeDrum,
                              icon: const Icon(Icons.delete_outline, size: 19))
                        ]),
                      const SizedBox(height: 4),
                      Text(tr('장단 기호는 이 페이지의 첫 각에만 표시됩니다.'), style: small)
                    ]),
                    panel(
                        '텍스트',
                        Icons.title_rounded,
                        [
                          FilledButton.tonalIcon(
                              key: const ValueKey('new-box'),
                              onPressed: () {
                                setState(clearDrawing);
                                caption(add: true);
                              },
                              icon: const Icon(Icons.add),
                              label: const UiLabel('텍스트 입력')),
                          TextButton.icon(
                              icon: Icon(
                                  picking ? Icons.close : Icons.my_location),
                              label: Text(tr(picking
                                  ? '누르거나 드래그하세요 · 취소'
                                  : '위치와 크기를 지정해 텍스트 입력')),
                              onPressed: () => setState(() {
                                    if (picking) {
                                      clearDrawing();
                                    } else {
                                      picking = true;
                                    }
                                  })),
                          Wrap(spacing: 4, children: [
                            for (int i = -1; i < s.boxes.length; i++)
                              ChoiceChip(
                                  label: Text(
                                      i < 0
                                          ? tr('정간 영역')
                                          : s.boxes[i].role.isEmpty
                                              ? s.boxes[i].text
                                              : '${tr(s.boxes[i].role)} · ${s.boxes[i].text}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  selected: i == selected,
                                  onSelected: (_) =>
                                      setState(() => selected = i))
                          ]),
                          if (selected >= 0) ...[
                            if (box.role.isEmpty) positionTools(),
                            Wrap(spacing: 6, children: [
                              FilterChip(
                                  label: const UiLabel('세로쓰기'),
                                  selected: box.vertical,
                                  onSelected: (v) =>
                                      change(() => box.vertical = v)),
                              FilterChip(
                                  label: const UiLabel('굵게'),
                                  selected: box.bold,
                                  onSelected: (v) =>
                                      change(() => box.bold = v)),
                              FilterChip(
                                  label: const UiLabel('테두리'),
                                  selected: box.frame,
                                  onSelected: (v) =>
                                      change(() => box.frame = v))
                            ]),
                            Row(children: [
                              Text(tr('글자 ${box.size.round()}')),
                              Expanded(
                                  child: Slider(
                                      min: 5,
                                      max: 120,
                                      value: box.size,
                                      onChangeStart: (_) => record(),
                                      onChanged: (v) =>
                                          setState(() => box.size = v)))
                            ]),
                            Wrap(children: [
                              TextButton(
                                  onPressed: () => caption(),
                                  child: Text(tr('내용과 서식 편집'))),
                              TextButton(
                                  onPressed: () => change(() {
                                        final copy =
                                            CaptionBox.read(box.toJson());
                                        copy.x = clamp(
                                            1 - copy.x - copy.w, 0, 1 - copy.w);
                                        s.boxes.add(copy);
                                        selected = s.boxes.length - 1;
                                      }),
                                  child: Text(tr('좌우 대칭 복제'))),
                              TextButton(
                                  onPressed: () => change(() {
                                        s.removeCaption(selected);
                                        selected = -1;
                                      }),
                                  child: const UiLabel('삭제'))
                            ])
                          ],
                        ],
                        info: '${s.boxes.length}개'),
                    panel('행간과 여백', Icons.space_bar_rounded, [
                      band(
                          '첫 행 앞 여백',
                          s.leading,
                          3,
                          (v) => s.leading =
                              s.hasTitle ? v.clamp(.5, 3).toDouble() : v),
                      if (s.rightRule && s.leading > 0)
                        band(
                            '구분선 위치',
                            s.rulePosition,
                            1,
                            (v) => s.rulePosition = s.hasTitle
                                ? v.clamp(.09, .9).toDouble()
                                : v.clamp(.03, .97).toDouble()),
                      if (s.rightRule && !s.hasTitle)
                        TextButton(
                            onPressed: () => change(() => s.rightRule = false),
                            child: Text(tr('기존 구분선 숨기기'))),
                      band('위쪽 여백', s.top, .30, (v) => s.top = v),
                      band('아래쪽 여백', s.bottom, .30, (v) => s.bottom = v),
                      band('행간 너비', s.gap, 1.5, (v) => s.gap = v),
                      ExpansionTile(title: Text(tr('각별 행간 너비')), children: [
                        for (int c = 0; c < count; c++)
                          band('${c + 1}각 왼쪽', s.widths[c] ?? s.gap, 3,
                              (v) => s.widths[c] = v),
                        TextButton(
                            onPressed: () => change(() => s.widths.clear()),
                            child: Text(tr('전체 동일하게')))
                      ]),
                      band('대곡명란 너비', s.outer, .30, (v) => s.setOuterWidth(v)),
                      band('악곡명란 너비', s.inner, .30, (v) => s.setInnerWidth(v)),
                    ]),
                    panel('크기와 표시', Icons.crop_free_rounded, [
                      option('상단에 문서명 표시', !s.traditional,
                          (v) => change(() => s.traditional = !v)),
                      option('페이지 번호 표시', s.showNumber,
                          (v) => change(() => s.showNumber = v)),
                      if (selected < 0) ...[
                        Text(tr('정간 영역 너비 ${(100 * s.width).round()}%')),
                        Slider(
                            min: .2,
                            max: 1,
                            value: s.width,
                            onChangeStart: (_) => record(),
                            onChanged: (v) => setState(() => place(
                                Rect.fromCenter(
                                    center: area.center,
                                    width: v,
                                    height: s.height)))),
                        Text(tr('정간 영역 높이 ${(100 * s.height).round()}%')),
                        Slider(
                            min: .2,
                            max: 1,
                            value: s.height,
                            onChangeStart: (_) => record(),
                            onChanged: (v) => setState(() => place(
                                Rect.fromCenter(
                                    center: area.center,
                                    width: s.width,
                                    height: v)))),
                      ]
                    ]),
                    panel('정렬과 보조선', Icons.grid_4x4, [
                      option('보조선', guides, (v) => setState(() => guides = v)),
                      option('자동 맞춤', snap, (v) => setState(() => snap = v)),
                      Text(
                          tr('안쪽을 끌어 이동하고, 가장자리로 가로나 세로만 조절하세요. Shift를 누른 채 모서리를 끌면 비율을 유지합니다. Ctrl을 누를 때만 자동 맞춤이 작동합니다.'),
                          style: Theme.of(context).textTheme.bodySmall),
                      Wrap(children: [
                        TextButton(
                            onPressed: () => change(() => place(
                                area.shift(Offset(.5 - area.center.dx, 0)))),
                            child: Text(tr('가로 중앙'))),
                        TextButton(
                            onPressed: () => change(() => place(
                                area.shift(Offset(0, .5 - area.center.dy)))),
                            child: Text(tr('세로 중앙'))),
                        TextButton(
                            onPressed: () => change(() => place(
                                area.shift(Offset(1 - 2 * area.center.dx, 0)))),
                            child: Text(tr('좌우 대칭'))),
                        TextButton(
                            onPressed: () => change(() => place(
                                area.shift(Offset(0, 1 - 2 * area.center.dy)))),
                            child: Text(tr('상하 대칭'))),
                      ]),
                    ]),
                  ])))
    ]);
  }

  Widget _legend(double width) {
    final p = context.studio;
    Widget hint(IconData icon, String text) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: p.accent),
          const SizedBox(width: 5),
          Text(tr(text),
              style: TextStyle(
                  fontSize: 12, color: p.ink, fontWeight: FontWeight.w500))
        ]);
    return Material(
        color: p.panel,
        child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
            decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.divider))),
            child: Wrap(
                alignment: WrapAlignment.center,
                spacing: width < 520 ? 12 : 23,
                runSpacing: 5,
                children: [
                  hint(Icons.open_with_rounded, '이동'),
                  hint(Icons.swap_horiz_rounded, '너비'),
                  hint(Icons.swap_vert_rounded, '높이'),
                  hint(Icons.open_in_full_rounded,
                      maintaining ? '비율 유지 중' : 'Shift + 모서리 · 비율 유지'),
                ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Row(children: [
            Flexible(child: Text(tr('악보 구성'), overflow: TextOverflow.ellipsis)),
            if (MediaQuery.sizeOf(context).width >= 655) ...[
              const SizedBox(width: 12),
              Text(tr('0.11   ·   $rows박    ${preview.perLine}각 × ${s.lines}줄'),
                  key: const ValueKey('design-status'),
                  style: TextStyle(color: context.studio.muted, fontSize: 13))
            ]
          ]),
          actions: [
            IconButton(
                tooltip: trMaybe('설계 실행 취소'),
                onPressed: history.isEmpty ? null : () => travel(false),
                icon: const Icon(Icons.undo)),
            IconButton(
                tooltip: trMaybe('설계 다시 실행'),
                onPressed: future.isEmpty ? null : () => travel(true),
                icon: const Icon(Icons.redo)),
            FilledButton(
                key: const ValueKey('design-apply'),
                onPressed: applyPage,
                child: const UiLabel('적용')),
            const HelpButton(),
            const AppearanceButton(),
            const SizedBox(width: 14)
          ]),
      body: LayoutBuilder(builder: (_, c) {
        final page = Column(children: [
          Expanded(
              child:
                  Padding(padding: const EdgeInsets.all(12), child: zoomCanvas())),
          zoomBar(),
          if (c.maxHeight > 420 && c.maxWidth >= 740) _legend(c.maxWidth - 320)
        ]);
        return c.maxWidth >= 740
            ? Row(children: [
                Expanded(child: page),
                Container(
                    width: 340,
                    decoration: BoxDecoration(
                        color: context.studio.panel,
                        border: Border(
                            left: BorderSide(color: context.studio.divider))),
                    child: Material(
                        type: MaterialType.transparency, child: controls()))
              ])
            : Column(children: [
                Expanded(child: page),
                Expanded(
                    child: Material(
                        color: context.studio.panel, child: controls()))
              ]);
      }));
}

