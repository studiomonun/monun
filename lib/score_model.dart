import 'notation.dart';

/// Pure Dart score representation. Equal subdivisions are recursive, and
/// positions/durations are rational values (never rounded percentages).
class BeatFraction {
  final int numerator, denominator;
  const BeatFraction._(this.numerator, this.denominator);
  factory BeatFraction(int n, int d) {
    if (d <= 0 || n < 0) throw ArgumentError('invalid beat fraction');
    int a = n, b = d;
    while (b != 0) {
      final t = a % b;
      a = b;
      b = t;
    }
    final g = a == 0 ? 1 : a;
    return BeatFraction._(n ~/ g, d ~/ g);
  }
  static const zero = BeatFraction._(0, 1);
  static const one = BeatFraction._(1, 1);
  BeatFraction operator +(BeatFraction other) => BeatFraction(
        numerator * other.denominator + other.numerator * denominator,
        denominator * other.denominator,
      );
  BeatFraction dividedBy(int n) => BeatFraction(numerator, denominator * n);
  @override
  String toString() =>
      denominator == 1 ? '$numerator' : '$numerator/$denominator';
}

/// Baseline glyph point sizes before the renderer fits the available cell.
double noteGlyphPointSize(int depth) =>
    depth == 0 ? 17.0 * .90 : depth == 1 ? 42.5 : 42.5 * 1.30;

enum OrnamentSide { left, right }

class Ornament {
  final String id, name, text;
  final OrnamentSide side;
  final double scale;
  static const minScale = .20;
  static const maxScale = 2.40;
  const Ornament({
    required this.id,
    required this.name,
    required this.text,
    this.side = OrnamentSide.right,
    this.scale = .62,
  });
  Ornament copyWith({OrnamentSide? side, double? scale}) => Ornament(
        id: id,
        name: name,
        text: text,
        side: side ?? this.side,
        scale: scale ?? this.scale,
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'text': text,
        'side': side.name,
        'scale': scale,
      };
  factory Ornament.fromJson(Map json) {
    if (json['side'] != 'left' && json['side'] != 'right') {
      throw const FormatException('invalid ornament side');
    }
    if (json['text'] is! String ||
        json['id'] is! String ||
        json['name'] is! String) {
      throw const FormatException('invalid ornament');
    }
    final scale = json['scale'] ?? .62;
    if (scale is! num || !scale.isFinite || scale < minScale || scale > maxScale) {
      throw const FormatException('invalid ornament scale');
    }
    return Ornament(
      id: json['id'] as String,
      name: json['name'] as String,
      text: json['text'] as String,
      side: json['side'] == 'left' ? OrnamentSide.left : OrnamentSide.right,
      scale: scale.toDouble(),
    );
  }
}

class TimedLeaf {
  final List<int> path;
  final BeatFraction start, duration;
  final BeatNode note;
  const TimedLeaf(this.path, this.start, this.duration, this.note);
}

/// A leaf contains note text and zero or more independent ornaments.
/// A branch contains only equal-duration children. The root is one jeonggan.
class BeatNode {
  static const maxDepth = 4;
  static const maxPrimaryParts = 9;
  static const maxOrnaments = 12;
  String text;
  List<Ornament> ornaments;
  final List<BeatNode> children;

  BeatNode({
    this.text = '',
    List<Ornament>? ornaments,
    List<BeatNode>? children,
  })  : ornaments = ornaments ?? <Ornament>[],
        children = children ?? <BeatNode>[];
  bool get isLeaf => children.isEmpty;
  int get parts => isLeaf ? 1 : children.length;
  bool get hasContent => isLeaf
      ? text.isNotEmpty || ornaments.isNotEmpty
      : children.any((child) => child.hasContent);
  int get filledLeafCount => isLeaf
      ? (hasContent ? 1 : 0)
      : children.fold<int>(0, (sum, child) => sum + child.filledLeafCount);
  int get leafCount =>
      isLeaf ? 1 : children.fold<int>(0, (sum, child) => sum + child.leafCount);

  BeatNode at(List<int> path) {
    var node = this;
    for (final index in path) {
      node = node.children[index];
    }
    return node;
  }

  BeatFraction durationAt(List<int> path) {
    var node = this;
    var duration = BeatFraction.one;
    for (final index in path) {
      duration = duration.dividedBy(node.parts);
      node = node.children[index];
    }
    return duration;
  }

  List<int> firstLeafPath([List<int> prefix = const []]) {
    final node = at(prefix);
    return node.isLeaf ? [...prefix] : firstLeafPath([...prefix, 0]);
  }

  Iterable<TimedLeaf> timeline({
    List<int> path = const [],
    BeatFraction start = BeatFraction.zero,
    BeatFraction duration = BeatFraction.one,
  }) sync* {
    if (isLeaf) {
      yield TimedLeaf(List.unmodifiable(path), start, duration, this);
      return;
    }
    var offset = start;
    final span = duration.dividedBy(children.length);
    for (var i = 0; i < children.length; i++) {
      yield* children[i].timeline(
        path: [...path, i],
        start: offset,
        duration: span,
      );
      offset = offset + span;
    }
  }

  /// How many filled leaves would be discarded by the requested division.
  int discardedFilledLeaves(int count) {
    if (count < 1 || count > maxPrimaryParts)
      throw RangeError.range(count, 1, maxPrimaryParts);
    if (isLeaf || count == parts) return 0;
    if (count == 1) {
      return filledLeafCount > 0 ? filledLeafCount - 1 : 0;
    }
    if (count >= children.length) return 0;
    return children
        .skip(count)
        .fold<int>(0, (sum, child) => sum + child.filledLeafCount);
  }

  /// Split: move existing note into the first child; new children start blank.
  /// Resize: keep common children (including nested content), append empty ones.
  /// Merge: keep the first populated leaf. Caller must confirm any loss.
  void setParts(int count, {required int depth, bool allowDiscard = false}) {
    final maxParts = maxPrimaryParts;
    if (depth < 0 ||
        depth > maxDepth ||
        count < 1 ||
        count > maxParts ||
        (count > 1 && depth >= maxDepth)) {
      throw ArgumentError('unsupported subdivision');
    }
    if (count == parts) return;
    if (!allowDiscard && discardedFilledLeaves(count) > 0) {
      throw StateError('subdivision would discard populated notes');
    }
    if (count == 1) {
      if (isLeaf) return;
      final leaves = timeline().toList();
      final kept = leaves
          .firstWhere(
            (leaf) => leaf.note.hasContent,
            orElse: () => leaves.first,
          )
          .note;
      text = kept.text;
      ornaments = List.of(kept.ornaments);
      children.clear();
      return;
    }
    if (isLeaf) {
      children.add(BeatNode(text: text, ornaments: List.of(ornaments)));
      text = '';
      ornaments = [];
    }
    if (children.length > count) {
      children.removeRange(count, children.length);
    }
    while (children.length < count) {
      children.add(BeatNode());
    }
  }

  // Layout uses the subdivision tree too. First layer: vertical; second:
  // horizontal; further layers alternate, without changing duration.
  ({int width, int height}) layoutUnits([int depth = 0]) {
    if (isLeaf) return (width: 1, height: 1);
    final sizes =
        children.map((child) => child.layoutUnits(depth + 1)).toList();
    int maxW = 1, maxH = 1;
    for (final size in sizes) {
      if (size.width > maxW) maxW = size.width;
      if (size.height > maxH) maxH = size.height;
    }
    // Children are laid out in equal spans, so size by the densest child.
    return depth.isEven
        ? (width: maxW, height: maxH * children.length)
        : (width: maxW * children.length, height: maxH);
  }

  Map<String, dynamic> toJson() => isLeaf
      ? {'text': text, 'ornaments': ornaments.map((m) => m.toJson()).toList()}
      : {'children': children.map((child) => child.toJson()).toList()};

  factory BeatNode.fromJson(Object? json, {int depth = 0}) {
    if (json is String) return BeatNode(text: json); // v1
    if (json is! Map || depth > maxDepth)
      throw const FormatException('invalid beat');
    if (json.containsKey('children')) {
      final raw = json['children'];
      if (raw is! List ||
          raw.length < 2 ||
          raw.length > maxPrimaryParts ||
          depth >= maxDepth ||
          (json['text'] != null && json['text'] != '') ||
          (json['ornaments'] != null &&
              (json['ornaments'] is! List ||
                  (json['ornaments'] as List).isNotEmpty))) {
        throw const FormatException('invalid beat division');
      }
      return BeatNode(
        children: raw
            .map((child) => BeatNode.fromJson(child, depth: depth + 1))
            .toList(),
      );
    }
    final rawText = json['text'] ?? '';
    final rawOrnaments = json['ornaments'] ?? <dynamic>[];
    if (rawText is! String ||
        rawOrnaments is! List ||
        rawOrnaments.length > maxOrnaments) {
      throw const FormatException('invalid leaf');
    }
    return BeatNode(
      text: rawText,
      ornaments: rawOrnaments.map((m) {
        if (m is! Map) throw const FormatException('invalid ornament');
        return Ornament.fromJson(m);
      }).toList(),
    );
  }
}

/// A symbol belongs to the blank strip beside a column, independently of
/// the beat tree. Lanes 1..N are the left gaps of columns 1..N. Lane 0
/// is the leading strip, -1 is its outer half beyond the movable rule.
class GapMark {
  final int lane, row, span;
  final Ornament symbol;
  // Fractions of the first and last 정간. Missing values in old projects
  // mean that the mark occupies the complete original row(s).
  final double startOffset, endOffset;
  static const waveId = 'studio-yoseong-wave';
  static const _epsilon = 1e-9;
  const GapMark(this.lane, this.row, this.symbol,
      {this.span = 1, this.startOffset = 0, this.endOffset = 1});

  double get start => row + startOffset;
  double get end => row + span - 1 + endOffset;
  double get duration => end - start;
  bool get isWave => symbol.id == waveId;
  bool get isBreath => symbol.id == 'studio-breath';

  factory GapMark.interval(int lane, double start, double end, Ornament symbol) {
    // Snap numerical noise at whole-row boundaries (e.g. three thirds).
    double clean(double n) =>
        (n - n.round()).abs() < _epsilon ? n.roundToDouble() : n;
    final a = clean(start), b = clean(end);
    final row = a.floor(), last = b.ceil() - 1;
    return GapMark(lane, row, symbol, span: last - row + 1,
        startOffset: a - row, endOffset: b - last);
  }

  GapMark copyWith({int? lane, int? row, Ornament? symbol, int? span,
      double? startOffset, double? endOffset}) =>
      GapMark(lane ?? this.lane, row ?? this.row, symbol ?? this.symbol,
          span: span ?? this.span, startOffset: startOffset ?? this.startOffset,
          endOffset: endOffset ?? this.endOffset);

  // Positive lanes follow musical order. Each line also has two leading lanes.
  bool fits(int rows, int columns, {int lines = 1}) =>
      lane >= 1 - 2 * lines &&
      lane <= columns &&
      row >= 0 &&
      span >= 1 &&
      row + span <= rows &&
      startOffset.isFinite && endOffset.isFinite &&
      startOffset >= 0 && startOffset < 1 &&
      endOffset > 0 && endOffset <= 1 &&
      duration > _epsilon &&
      (span == 1 || isWave) &&
      (!isBreath || (lane > 0 && end < rows - _epsilon));

  // Breath signs occupy boundaries, not the entire preceding interval.
  bool intersects(GapMark other) {
    if (isBreath != other.isBreath || lane != other.lane) return false;
    if (isBreath) return (end - other.end).abs() < _epsilon;
    return start < other.end - _epsilon &&
        other.start < end - _epsilon;
  }

  Map<String, dynamic> toJson() => {
    'lane': lane, 'row': row, 'span': span, 'symbol': symbol.toJson(),
    if (startOffset != 0) 'startOffset': startOffset,
    if (endOffset != 1) 'endOffset': endOffset,
  };

  static List<GapMark> readList(Object? raw, int rows, int columns,
      {int lines = 1}) {
    if (raw == null) return [];
    // Multiple independent marks can now share a row. Retain a bounded
    // input size and check overlap in sorted order, not per occupied row.
    if (raw is! List || raw.length > 262144)
      throw const FormatException('invalid gap marks');
    final result = <GapMark>[];
    for (final item in raw) {
      if (item is! Map ||
          item['lane'] is! int ||
          item['row'] is! int ||
          item['span'] is! int ||
          item['symbol'] is! Map ||
          (item.containsKey('startOffset') && item['startOffset'] is! num) ||
          (item.containsKey('endOffset') && item['endOffset'] is! num))
        throw const FormatException('invalid gap mark');
      final mark = GapMark(
          item['lane'], item['row'], Ornament.fromJson(item['symbol']),
          span: item['span'],
          startOffset: (item['startOffset'] as num?)?.toDouble() ?? 0,
          endOffset: (item['endOffset'] as num?)?.toDouble() ?? 1);
      if (!mark.fits(rows, columns, lines: lines) || mark.symbol.text.isEmpty)
        throw const FormatException('invalid gap mark location');
      result.add(mark);
    }
    final groups = <(int, bool), List<GapMark>>{};
    for (final mark in result) {
      (groups[(mark.lane, mark.isBreath)] ??= []).add(mark);
    }
    for (final marks in groups.values) {
      marks.sort((a, b) => a.isBreath
          ? a.end.compareTo(b.end) : a.start.compareTo(b.start));
      for (var i = 1; i < marks.length; i++) {
        if (marks[i - 1].intersects(marks[i]))
          throw const FormatException('overlapping gap marks');
      }
    }
    return result;
  }
}

typedef PartGrid = List<List<BeatNode>>;
const voiceOffsets = <String, int>{
  '대금': 0,
  '가야금': 128,
  '해금': 384,
  '향피리': 512,
  '정악아쟁': 640,
  '정악거문고': 768,
  '단소': 896,
  '소금': 1024,
  '산조대금': 1152,
  '산조가야금': 1280,
  '태평소': 1408,
  '양금': 1536
};
const voiceLabels = {
  '대금': '정악대금',
  '가야금': '정악가야금',
  '해금': '해금',
  '향피리': '향피리',
  '정악아쟁': '정악아쟁',
  '정악거문고': '정악거문고',
  '단소': '단소',
  '소금': '소금',
  '산조대금': '산조대금',
  '산조가야금': '산조가야금',
  '태평소': '태평소',
  '양금': '양금',
  '순음': '순음'
};

class JeongganScore {
  // Parts share page geometry and time, but never share note objects.
  List<String> voices = [];
  // Display text is separate from playback IDs. Null uses the original name.
  List<String?> voiceNames = [];
  String voiceName(int part) => voiceNames.length > part
      ? voiceNames[part] ?? voices[part] : voices[part];
  List<PartGrid> extra = [];
  int get partCount => 1 + extra.length;
  bool get ensemble => extra.isNotEmpty;
  PartGrid layer(int part) => part == 0 ? cells : extra[part - 1];
  Iterable<PartGrid> get layers => [cells, ...extra];
  void arrangeVoices(List<String> names, {int parts = 1, List<String?>? displayNames}) {
    if (displayNames != null && displayNames.length != names.length)
      throw const FormatException('invalid display names');
    if (names.length == 1 ||
        names.length > 6 ||
        names.any((e) => !voiceLabels.containsKey(e)))
      throw const FormatException('invalid ensemble');
    final n = names.isEmpty ? 0 : names.length - 1;
    while (extra.length < n) {
      extra.add(List.generate(
          rows,
          (_) => List.generate(columns, (_) {
                final v = BeatNode();
                if (parts > 1) v.setParts(parts, depth: 0);
                return v;
              })));
    }
    if (n < extra.length) extra.removeRange(n, extra.length);
    voiceNames = List<String?>.generate(names.length, (i) =>
        displayNames != null ? displayNames[i] :
          (i < voices.length && voices[i] == names[i] && i < voiceNames.length
              ? voiceNames[i] : null));
    voices = List.of(names);
  }

  JeongganScore singlePart(int part) => JeongganScore(
      title: title, cells: layer(part), style: style, gapMarks: gapMarks);

  String title;
  final List<List<BeatNode>> cells;
  PageStyle style;
  final List<GapMark> gapMarks;
  JeongganScore(
      {required this.title,
      required this.cells,
      PageStyle? style,
      List<GapMark>? gapMarks})
      : style = style ?? PageStyle(),
        gapMarks = gapMarks ?? [];

  // A leading margin belongs to the first column in its system.
  int gapColumn(int lane) => lane > 0
      ? lane - 1 : ((-lane) ~/ 2) * perLine;
  int gapRowCount(int lane) => style.countAt(gapColumn(lane), rows);

  bool isBreathVisible(GapMark mark) =>
      mark.isBreath && mark.fits(rows, columns, lines: style.lines) &&
      mark.end < gapRowCount(mark.lane) - GapMark._epsilon;

  /// The next boundary of the selected leaf (including nested subdivisions).
  GapMark? breathAfter(int row, int column, List<int> path, {int part = 0}) {
    if (column < 0 || column >= columns || row < 0 ||
        row >= style.countAt(column, rows) || part < 0 || part > extra.length) {
      return null;
    }
    final root = layer(part)[row][column];
    for (final leaf in root.timeline()) {
      if (leaf.path.length != path.length ||
          !List.generate(path.length, (i) => path[i] == leaf.path[i])
              .every((same) => same)) continue;
      final a = leaf.start;
      final b = a + leaf.duration;
      final mark = GapMark.interval(column + 1,
          row + a.numerator / a.denominator,
          row + b.numerator / b.denominator,
          const Ornament(id: 'studio-breath', name: '숨표', text: '<',
              side: OrnamentSide.right, scale: .85));
      return isBreathVisible(mark) ? mark : null;
    }
    return null;
  }

  /// Resolve a point in row units to a leaf's musical time interval.
  /// Nested horizontal leaves share the same physical band in the score,
  /// but the margin orders them vertically by musical reading order.
  GapMark gapSlotAt(int lane, double position, Ornament symbol, {int part = 0}) {
    final count = gapRowCount(lane);
    final row = position.floor().clamp(0, count - 1).toInt();
    final offset = (position - row).clamp(0.0, 1.0).toDouble();
    final leaves = layer(part)[row][gapColumn(lane)].timeline().toList();
    for (var i = 0; i < leaves.length; i++) {
      final leaf = leaves[i];
      final start = leaf.start.numerator / leaf.start.denominator;
      final finish = leaf.start + leaf.duration;
      final end = finish.numerator / finish.denominator;
      if (offset < end - GapMark._epsilon || i == leaves.length - 1) {
        return GapMark.interval(lane, row + start, row + end, symbol);
      }
    }
    throw StateError('empty subdivision');
  }

  bool fitsGaps(PageStyle next) => gapMarks.every((m) => m.isBreath || (m.lane <= 0
      ? next.leading > 0
      : (next.widths[(m.lane - 1) % perLine] ?? next.gap) > 0));
  int discardedMarks(int rows, int columns, {int? lines}) => gapMarks
      .where((m) => !m.fits(rows, columns * (lines ?? style.lines),
          lines: lines ?? style.lines))
      .length;

  factory JeongganScore.empty({
    String title = '새 정간보',
    int rows = 4,
    int columns = 8,
    PageStyle? layout,
  }) {
    if (rows < 1 || rows > 32 || columns < 1 || columns > 32) {
      throw ArgumentError('invalid grid size');
    }
    return JeongganScore(
      title: title,
      style: layout,
      cells: List.generate(
        rows,
        (_) => List.generate(columns * (layout?.lines ?? 1), (_) => BeatNode()),
      ),
    );
  }
  int get rows => cells.length;
  int get columns => cells.first.length;
  int get perLine => columns ~/ style.lines;

  /// Resizing preserves overlapping cells; caller confirms destructive shrink.
  int discardedCells(int newRows, int newColumns, {int? lines}) {
    final total = newColumns * (lines ?? style.lines);
    int count = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        if (r >= newRows || c >= total) {
          for (final layer in layers) {
            if (layer[r][c].hasContent) count++;
          }
        }
      }
    }
    return count;
  }

  int lostContent(int beats, int across, PageStyle next) =>
      discardedCells(beats, across, lines: next.lines) +
      discardedMarks(beats, across, lines: next.lines) +
      next.lostRhythms(beats);

  JeongganScore designed(PageStyle settings, {int parts = 1}) {
    final beats = settings.designRows ?? rows,
        across = settings.designAcross ?? perLine;
    final dest = resized(beats, across,
        layout: settings, allowDiscard: true, parts: parts);
    dest.style
      ..designRows = null
      ..designAcross = null
      ..groups = List.of(settings.groups);
    return dest;
  }

  /// Only the line breaks change. Music remains in playing order.
  JeongganScore resized(int newRows, int newColumns,
      {bool allowDiscard = false, PageStyle? layout, int parts = 1}) {
    if (newRows < 1 || newRows > 32 || newColumns < 1 || newColumns > 32) {
      throw ArgumentError('invalid grid size');
    }
    final next = (layout ?? style).clone();
    if (newRows != rows) {
      next.groups = [];
      next.followMeter(newRows);
    }
    if (!allowDiscard && lostContent(newRows, newColumns, next) > 0) {
      throw StateError('resize would discard populated cells');
    }
    next.trimRhythms(newRows);
    final total = newColumns * next.lines;
    next.meters.removeWhere(
        (c, g) => c >= total || g.reduce((a, b) => a + b) > newRows);
    BeatNode blank() {
      final node = BeatNode();
      if (parts > 1) node.setParts(parts, depth: 0);
      return node;
    }

    final result = JeongganScore(
      title: title,
      style: next,
      gapMarks: gapMarks
          .where((m) => m.fits(newRows, total, lines: next.lines))
          .toList(),
      cells: List.generate(
          newRows,
          (r) => List.generate(
              total, (c) => r < rows && c < columns ? cells[r][c] : blank())),
    );
    result.voices = List.of(voices);
    result.voiceNames = List.of(voiceNames);
    result.extra = [
      for (final grid in extra)
        List.generate(
            newRows,
            (r) => List.generate(
                total, (c) => r < rows && c < columns ? grid[r][c] : blank()))
    ];
    return result;
  }

  Map<String, dynamic> toJson() => {
        if (ensemble) 'voices': List.of(voices),
        if (ensemble && voiceNames.any((name) => name != null))
          'voiceNames': List.of(voiceNames),
        if (ensemble)
          'parts': [
            for (final grid in extra)
              [
                for (final row in grid) [for (final node in row) node.toJson()]
              ]
          ],
        'format': 'jeongganbo-studio',
        'version': 3,
        'layout': style.toJson(),
        if (gapMarks.isNotEmpty)
          'gapMarks': gapMarks.map((e) => e.toJson()).toList(),
        'title': title,
        'rows': rows,
        'columns': columns,
        'cells': cells
            .map((row) => row.map((cell) => cell.toJson()).toList())
            .toList(),
      };

  factory JeongganScore.fromJson(Object? json) {
    if (json is! Map ||
        json['format'] != 'jeongganbo-studio' ||
        (json['version'] != 1 &&
            json['version'] != 2 &&
            json['version'] != 3)) {
      throw const FormatException('invalid score');
    }
    final r = json['rows'], c = json['columns'], raw = json['cells'];
    final layout = json['version'] == 3
        ? PageStyle.read(json['layout'] as Map)
        : PageStyle(gap: 0, leading: 0, bottom: 0, top: .08);
    if (r is! int ||
        c is! int ||
        r < 1 ||
        r > 32 ||
        c < 1 ||
        c > 32 * layout.lines ||
        c % layout.lines != 0 ||
        layout.meters.keys
            .any((k) => k < 0 || k >= c || layout.countAt(k, r) > r) ||
        layout.lostRhythms(r) > 0 ||
        raw is! List ||
        raw.length != r) {
      throw const FormatException('invalid grid');
    }
    final score = JeongganScore(
      gapMarks: GapMark.readList(json['gapMarks'], r, c, lines: layout.lines),
      style: layout,
      title: json['title'] is String ? json['title'] as String : '불러온 악보',
      cells: raw.map((row) {
        if (row is! List || row.length != c)
          throw const FormatException('invalid row');
        return row.map((cell) {
          if (json['version'] == 1 && cell is! String)
            throw const FormatException('invalid v1 cell');
          return BeatNode.fromJson(cell);
        }).toList();
      }).toList(),
    );

    if (json.containsKey('voices') || json.containsKey('parts')) {
      final voices = List<String>.from(json['voices'] as List);
      final extra = json['parts'] as List;
      if (voices.length < 2 ||
          voices.length > 6 ||
          voices.length != extra.length + 1 ||
          voices.any((v) => !voiceLabels.containsKey(v)))
        throw const FormatException('invalid parts');
      score.voices = voices;
      final labels = json['voiceNames'];
      if (labels != null && (labels is! List || labels.length != voices.length ||
          labels.any((name) => name != null && name is! String)))
        throw const FormatException('invalid display names');
      score.voiceNames = labels == null ? List<String?>.filled(voices.length, null)
          : List<String?>.from(labels as List);
      for (final grid in extra) {
        if (grid is! List || grid.length != r)
          throw const FormatException('invalid rows');
        score.extra.add(grid.map<List<BeatNode>>((row) {
          if (row is! List || row.length != c)
            throw const FormatException('invalid part');
          return row.map<BeatNode>((v) => BeatNode.fromJson(v)).toList();
        }).toList());
      }
    }
    return score;
  }
}

