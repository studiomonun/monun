import 'dart:math' as math;

const names = [
  '황종',
  '대려',
  '태주',
  '협종',
  '고선',
  '중려',
  '유빈',
  '임종',
  '이칙',
  '남려',
  '무역',
  '응종'
];
const pitches = '黃大太夾姑仲蕤林夷南無應';
const registerNames = ['배탁성', '탁성', '중성', '청성', '중청성'];
const prefixes = ['배탁', '탁', '', '청', '중청'];
final registers = [
  '㣴㣕㣖㣣㣨㣡㣸㣩𢓡㣮㣳㣹',
  '僙㐲㑀俠㑬㑖𠐭㑣侇㑲㒇㒣',
  pitches,
  '潢汏汰浹㴌㳞㽔淋洟湳潕㶐',
  '㶂𣴘㳲㴺㵈㴢㶙㵉㴣㵜㶃㶝'
].map((s) => s.runes.map(String.fromCharCode).toList()).toList();
final pitchMap = <String, String>{
  for (var r = 0; r < 5; r++)
    for (var i = 0; i < 12; i++)
      for (final prefix in {
        prefixes[r],
        registerNames[r],
        if (r == 2) '정',
        if (r == 0) ...['중배', '하배', '하배성'],
        if (r == 1) ...['배', '배성'],
        if (r == 2) '정성'
      })
        for (final name in {
          names[i],
          names[i][0],
          if (i == 7) ...['림', '림종']
        })
          prefix + name: registers[r][i],
  for (final row in registers)
    for (final glyph in row) glyph: glyph,
  '△': '△',
  '－': '－',
  '林': '林'
};
// Try longer aliases first, including supplementary-plane characters.
List<String>? parseNotes(String source) {
  final tokens = source
      .trim()
      .split(RegExp(r'[\s,，/·]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.length > 1) {
    final parts = tokens.map(parseNotes).toList();
    if (parts.every((p) => p != null)) return parts.expand((p) => p!).toList();
  }
  final input = tokens.join();
  if (input.isEmpty) return null;
  final result = <String>[];
  for (int pos = 0; pos < input.length;) {
    String? match;
    for (var end = (pos + 5).clamp(0, input.length).toInt(); end > pos; end--) {
      match = pitchMap[input.substring(pos, end)];
      if (match != null) {
        pos = end;
        break;
      }
    }
    if (match == null) return null;
    result.add(match);
  }
  return result;
}

String? shiftPitch(String text, int delta) {
  final glyph = pitchMap[text.trim()];
  for (var r = 0; r < registers.length; r++) {
    final i = registers[r].indexOf(glyph ?? '');
    if (i < 0) continue;
    if (r + delta < 0 || r + delta >= registers.length) return null;
    return registers[r + delta][i];
  }
  return null;
}

class CaptionBox {
  String text;
  String role = '';
  String get label => role.isEmpty ? text : '$role · $text';
  double x, y, w, h, size;
  bool vertical, bold, frame;
  // Optional to preserve the layout of documents saved before Beta 3.1.
  bool startAtQuarter = false;
  int ink = 0xff181818, highlight = 0, align = 1;
  String family = '';
  bool transparentBlackHighlight = false;
  bool get hasHighlight => highlight != 0 || transparentBlackHighlight;
  // Zero means the legacy normal/bold setting; 1..9 are explicit weights.
  int weight = 0;
  int get effectiveWeight => weight == 0 ? (bold ? 8 : 4) : weight;
  bool italic = false, underline = false, strike = false;
  double angle = 0, slant = 0, spacing = 0, lineHeight = 1.22;
  CaptionBox(this.text, this.x, this.y, this.w, this.h,
      {this.size = 16,
      this.vertical = true,
      this.bold = false,
      this.frame = false});
  Map<String, dynamic> toJson() => {
        'text': text,
        if (role.isNotEmpty) 'role': role,
        'x': x,
        'y': y,
        'w': w,
        'h': h,
        'size': size,
        'vertical': vertical,
        'bold': bold,
        'ink': ink,
        'highlight': highlight,
        if (transparentBlackHighlight && highlight == 0)
          'transparentBlackHighlight': true,
        if (weight != 0) 'weight': weight,
        'align': align,
        if (startAtQuarter) 'startAtQuarter': true,
        'family': family,
        'italic': italic,
        'underline': underline,
        'strike': strike,
        'angle': angle,
        'slant': slant,
        'spacing': spacing,
        'lineHeight': lineHeight,
        'frame': frame
      };
  factory CaptionBox.read(Map m) {
    double n(String k, double min, double max) {
      final v = (m[k] as num).toDouble();
      if (!v.isFinite || v < min || v > max)
        throw const FormatException('invalid caption');
      return v;
    }

    return CaptionBox(m['text'] as String, n('x', 0, 1), n('y', 0, 1),
        n('w', .01, 1), n('h', .01, 1),
        size: n('size', 5, 120),
        vertical: m['vertical'] as bool,
        bold: m['bold'] as bool,
        frame: m['frame'] as bool)
      ..role = m['role'] as String? ?? ''
      ..ink = m['ink'] as int? ?? 0xff181818
      ..highlight = m['highlight'] as int? ?? 0
      ..transparentBlackHighlight = m['transparentBlackHighlight'] == true &&
          (m['highlight'] as int? ?? 0) == 0
      ..weight = (m['weight'] as int? ?? 0).clamp(0, 9).toInt()
      ..align = (m['align'] as int? ?? 1).clamp(0, 2).toInt()
      ..startAtQuarter = m['startAtQuarter'] == true
      ..family = m['family'] as String? ?? ''
      ..italic = m['italic'] as bool? ?? false
      ..underline = m['underline'] as bool? ?? false
      ..strike = m['strike'] as bool? ?? false
      ..angle = m['angle'] == null ? 0 : n('angle', -180, 180)
      ..slant = m['slant'] == null ? 0 : n('slant', -45, 45)
      ..spacing = m['spacing'] == null ? 0 : n('spacing', -2, 15)
      ..lineHeight = m['lineHeight'] == null ? 1.22 : n('lineHeight', 1, 2.5);
  }
}

/// One line contains a right-to-left sequence of vertical jangdan.
int suggestedLines(int beats) => beats <= 4
    ? 4
    : beats <= 6
        ? 3
        : beats <= 10
            ? 2
            : 1;

enum TitleColumn { outer, inner }
enum TitleBoundary { joint, score }

class PageStyle {
  // Only used while the designer route is open. Stored dimensions belong to the score.
  int? designRows, designAcross;
  bool manualLines = false;
  final meters = <int, List<int>>{};
  int countAt(int c, int rows) =>
      meters[c]?.fold<int>(0, (a, b) => a + b) ?? rows;
  int lines = 1;
  bool automaticLines = false;
  double lineGap = .06;
  double get lineFraction => (1 - (lines - 1) * lineGap) / lines;
  CaptionBox? songBox;
  double? plainLeading;
  double? originalOuter, originalInner;
  static const _edgeTolerance = .00001;
  double get rightEdge => x + width;
  double get titleJoint => rightEdge - width * outer;
  double get titleScoreEdge => rightEdge - width * (outer + inner);

  // Existing files need no new attachment flag. Only the standard title
  // columns whose geometry still matches the reserved margin are linked.
  // Freely placed or duplicated title boxes remain independent.
  TitleColumn? titleColumnOf(CaptionBox b) {
    bool near(double a, double v) => (a - v).abs() < _edgeTolerance;
    if (b.role == '대곡명란' && outer > 0 &&
        near(b.x, titleJoint) && near(b.w, width * outer)) {
      return TitleColumn.outer;
    }
    if (b.role == '악곡명란' && inner > 0 &&
        near(b.x, titleScoreEdge) && near(b.w, width * inner)) {
      return TitleColumn.inner;
    }
    return null;
  }

  double _minimumTitleWidth(TitleColumn column) =>
      boxes.any((b) => titleColumnOf(b) == column) ? (.01 + 1e-9) / width : 0;

  void _setTitleWidths(double outerValue, double innerValue) {
    final attached = {for (final b in boxes) b: titleColumnOf(b)};
    final minimumOuter = attached.containsValue(TitleColumn.outer) ? (.01 + 1e-9) / width : 0.0;
    outer = outerValue.clamp(minimumOuter, .30).toDouble();
    // Use the old attachment snapshot: changing outer moves the inner column.
    final minimumInner = attached.containsValue(TitleColumn.inner) ? (.01 + 1e-9) / width : 0.0;
    inner = innerValue.clamp(minimumInner, .30).toDouble();
    for (final entry in attached.entries) {
      final b = entry.key;
      switch (entry.value) {
        case TitleColumn.outer:
          b.x = titleJoint;
          b.w = width * outer;
          break;
        case TitleColumn.inner:
          b.x = titleScoreEdge;
          b.w = width * inner;
          break;
        case null:
          break;
      }
    }
  }

  void setOuterWidth(double value) => _setTitleWidths(value, inner);
  void setInnerWidth(double value) => _setTitleWidths(outer, value);

  /// Drag a single shared rule. When the two title columns touch, their
  /// outer edges stay fixed and the joint redistributes their available width.
  /// [position] is an absolute normalized coordinate in the printable page.
  void moveTitleBoundary(TitleBoundary boundary, double position) {
    if (!position.isFinite || width <= 0) return;
    final offset = (rightEdge - position) / width;
    if (boundary == TitleBoundary.score) {
      setInnerWidth(offset - outer);
    } else if (inner > 0) {
      final total = outer + inner;
      final lo = math.max(_minimumTitleWidth(TitleColumn.outer), total - .30);
      final hi = math.min(.30, total - _minimumTitleWidth(TitleColumn.inner));
      if (hi < lo) return;
      final next = offset.clamp(lo, hi).toDouble();
      _setTitleWidths(next, total - next);
    } else {
      setOuterWidth(offset);
    }
  }

  // List order is also paint order. Never release title margins on reorder.
  int editBox(int index, CaptionBox draft, String action) {
    if (action == 'duplicate') {
      final copy = CaptionBox.read(draft.toJson())..role = '';
      double shift(double p, double size) =>
          (p + .025 + size <= 1 ? p + .025 : p - .025)
              .clamp(0.0, 1.0 - size)
              .toDouble();
      copy.x = shift(copy.x, copy.w);
      copy.y = shift(copy.y, copy.h);
      boxes.add(copy);
      return boxes.length - 1;
    }
    if (action == 'front' || action == 'back') {
      boxes.removeAt(index);
      index = action == 'front' ? boxes.length : 0;
      boxes.insert(index, draft);
    } else {
      boxes[index] = draft;
    }
    return index;
  }

  void removeCaption(int i) {
    final role = boxes.removeAt(i).role;
    if (boxes.any((b) => b.role == role)) return;
    if (role == '대곡명란' && originalOuter != null) {
      if (outer == .115) setOuterWidth(originalOuter!);
      originalOuter = null;
    }
    if (role == '악곡명란' && originalInner != null) {
      if (inner == .09) inner = originalInner!;
      originalInner = null;
    }
  }

  bool get hasTitle => rightRule && songBox != null;
  void toggleTitle(bool value, String title) {
    if (value && !hasTitle) plainLeading = leading;
    if (!value && hasTitle && plainLeading != null) {
      leading = plainLeading!;
      plainLeading = null;
    }
    rightRule = value;
    if (value) {
      songBox ??= CaptionBox(title.isEmpty ? '악곡명' : title, 0, 0, .1, .8,
          vertical: true, bold: true, size: 23)
        ..spacing = 6
        ..startAtQuarter = true;
      if (leading < 1.35) leading = 1.6;
      rulePosition = rulePosition.clamp(.12, .72).toDouble();
    }
  }

  // Keyed by beat in the first vertical column only. Empty slots take no space in the document.
  final List<Map<int, String>> rhythms = [];
  int lostRhythms(int beats) => rhythms.fold(
      0, (n, track) => n + track.keys.where((i) => i >= beats).length);
  void trimRhythms(int beats) {
    for (final t in rhythms) {
      t.removeWhere((i, _) => i >= beats);
    }
  }

  void followMeter(int beats) {
    if (automaticLines) lines = suggestedLines(beats);
  }

  double x = 0, y = 0, width = 1, height = 1;
  double outer, inner, top, bottom, leading, gap;
  bool showNumber, rightRule;
  double rulePosition;
  double get body => 1 - top - bottom;
  CaptionBox newCaption(String text) {
    final index = boxes.length % 8;
    return CaptionBox(
        text,
        (x + width - .085 - index * .09).clamp(0, .92).toDouble(),
        (y + height * .18).clamp(0, .62).toDouble(),
        .08,
        .38,
        vertical: true,
        bold: true,
        size: 20);
  }

  final Map<int, double> widths = {};
  List<int> groups;
  List<CaptionBox> boxes;
  bool traditional;
  PageStyle(
      {this.outer = 0,
      this.inner = 0,
      this.top = .10,
      this.bottom = .10,
      this.leading = .6,
      this.rightRule = true,
      this.rulePosition = .5,
      this.showNumber = true,
      this.gap = .38,
      this.traditional = false,
      List<int>? groups,
      List<CaptionBox>? boxes})
      : groups = groups ?? [],
        boxes = boxes ?? [];
  factory PageStyle.blank() => PageStyle(traditional: true)
    ..x = .05
    ..y = .08
    ..width = .90
    ..height = .90;
  Map<String, dynamic> toJson() => {
        if (meters.isNotEmpty)
          'meters': {for (final e in meters.entries) e.key.toString(): e.value},
        'lines': lines,
        'autoLines': automaticLines,
        'manualLines': manualLines,
        'lineGap': lineGap,
        if (plainLeading != null) 'plainLeading': plainLeading,
        if (songBox != null) 'songBox': songBox!.toJson(),
        if (rhythms.isNotEmpty)
          'rhythms': [
            for (final t in rhythms)
              {for (final e in t.entries) '${e.key}': e.value}
          ],
        'area': [x, y, width, height],
        if (originalOuter != null) 'originalOuter': originalOuter,
        if (originalInner != null) 'originalInner': originalInner,
        'outer': outer,
        'inner': inner,
        'top': top,
        'bottom': bottom,
        'leading': leading,
        'rightRule': rightRule,
        'rulePosition': rulePosition,
        'showNumber': showNumber,
        'gap': gap,
        'widths': {for (final e in widths.entries) e.key.toString(): e.value},
        'groups': groups,
        'traditional': traditional,
        'boxes': boxes.map((e) => e.toJson()).toList()
      };
  factory PageStyle.read(Map m) {
    double read(String k, double max) {
      final v = (m[k] as num).toDouble();
      if (!v.isFinite || v < 0 || v > max)
        throw const FormatException('invalid layout');
      return v;
    }

    final g = List<int>.from(m['groups']);
    if (g.any((v) => v < 1 || v > 32))
      throw const FormatException('invalid group');
    final result = PageStyle(
        outer: read('outer', .3),
        inner: read('inner', .3),
        top: read('top', .3),
        bottom: m['bottom'] == null ? 0 : read('bottom', .3),
        leading: m['leading'] == null ? 0 : read('leading', 3),
        rightRule: m['rightRule'] as bool? ?? false,
        rulePosition: m['rulePosition'] == null ? .5 : read('rulePosition', 1),
        showNumber: m['showNumber'] as bool? ?? true,
        gap: read('gap', 1.5),
        groups: g,
        traditional: m['traditional'] as bool,
        boxes: (m['boxes'] as List).map((b) => CaptionBox.read(b)).toList());
    if (m['originalOuter'] != null)
      result.originalOuter = read('originalOuter', .3);
    if (m['originalInner'] != null)
      result.originalInner = read('originalInner', .3);
    for (final e in (m['meters'] as Map? ?? {}).entries) {
      final a = List<int>.from(e.value);
      if (a.isEmpty || a.any((n) => n < 1) || a.reduce((x, y) => x + y) > 32)
        throw const FormatException('meter');
      result.meters[int.parse(e.key)] = a;
    }
    result.lines = m['lines'] as int? ?? 1;
    if (result.lines < 1 || result.lines > 4)
      throw const FormatException('invalid line count');
    result.manualLines = m['manualLines'] == true;
    result.automaticLines = m['autoLines'] as bool? ?? false;
    if (m['lineGap'] != null) result.lineGap = read('lineGap', .15);
    if (m['plainLeading'] != null)
      result.plainLeading = read('plainLeading', 3);
    if (m['songBox'] != null)
      result.songBox = CaptionBox.read(m['songBox'] as Map);
    final tracks = m['rhythms'] as List? ?? [];
    if (tracks.length > 1) throw const FormatException('invalid rhythm count');
    for (final t in tracks) {
      final track = <int, String>{};
      for (final e in (t as Map).entries) {
        final index = int.parse(e.key as String);
        if (index < 0 || index >= 32 || e.value is! String)
          throw const FormatException('invalid rhythm');
        track[index] = e.value as String;
      }
      result.rhythms.add(track);
    }
    if (m['area'] != null) {
      final a = (m['area'] as List).map((v) => (v as num).toDouble()).toList();
      if (a.length != 4 ||
          a.any((v) => !v.isFinite || v < 0) ||
          a[2] < .2 ||
          a[3] < .2 ||
          a[0] + a[2] > 1.000001 ||
          a[1] + a[3] > 1.000001) throw const FormatException('invalid area');
      result
        ..x = a[0]
        ..y = a[1]
        ..width = a[2]
        ..height = a[3];
    }
    for (final entry in ((m['widths'] as Map?) ?? {}).entries) {
      final value = (entry.value as num).toDouble();
      if (value < 0 || value > 3 || !value.isFinite)
        throw const FormatException('invalid gap');
      result.widths[int.parse(entry.key as String)] = value;
    }
    return result;
  }
  PageStyle clone() => PageStyle.read(toJson())
    ..designRows = designRows
    ..designAcross = designAcross;
}

