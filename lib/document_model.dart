import 'dart:math' as math;

import 'score_model.dart';

/// Physical sizes in millimetres; JIS B and ISO B are intentionally distinct.
enum PaperKind {
  a3('A3', 297, 420),
  a4('A4', 210, 297),
  a5('A5', 148, 210),
  b3('B3 (JIS)', 364, 515),
  b4('B4 (JIS)', 257, 364),
  b5('B5 (JIS)', 182, 257),
  isoB3('B3 (ISO)', 353, 500),
  isoB4('B4 (ISO)', 250, 353),
  isoB5('B5 (ISO)', 176, 250),
  letter('Letter', 215.9, 279.4);

  const PaperKind(this.label, this.widthMm, this.heightMm);
  final String label;
  final double widthMm, heightMm;
}

class PaperSpec {
  static const pointsPerMm = 72 / 25.4;
  final PaperKind kind;
  final bool landscape;
  final double marginMm;
  const PaperSpec({
    this.kind = PaperKind.a4,
    this.landscape = false,
    this.marginMm = 15,
  });
  double get widthMm => landscape ? kind.heightMm : kind.widthMm;
  double get heightMm => landscape ? kind.widthMm : kind.heightMm;
  double get width => widthMm * pointsPerMm;
  double get height => heightMm * pointsPerMm;
  double get margin => marginMm * pointsPerMm;
  double get contentWidth => width - margin * 2;
  double get contentHeight => height - margin * 2;
  String get label => '${kind.label} · ${landscape ? '가로' : '세로'}';
  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'landscape': landscape,
        'marginMm': marginMm,
      };
  factory PaperSpec.fromJson(Map json) {
    final kind = PaperKind.values.byName(json['kind'] as String);
    final margin = (json['marginMm'] as num).toDouble();
    if (!margin.isFinite || margin < 5 || margin > 30) {
      throw const FormatException('invalid paper margin');
    }
    return PaperSpec(
      kind: kind,
      landscape: json['landscape'] as bool,
      marginMm: margin,
    );
  }
}

/// Computes one uniform scale for the entire score grid, independent of view zoom.
/// Header and footer reserve physical space. Grid never enlarges the sheet.
class PageLayout {
  static const header = 48.0;
  static const footer = 20.0;
  final double cellWidth, cellHeight, scale;
  const PageLayout(this.cellWidth, this.cellHeight, this.scale);
  factory PageLayout.fit(PaperSpec paper, JeongganScore score) {
    int maxW = 1, maxH = 1;
    for (final row in score.cells) {
      for (final node in row) {
        final units = node.layoutUnits();
        maxW = math.max(maxW, units.width);
        maxH = math.max(maxH, units.height);
      }
    }
    final nominalW = math.max(86.0, maxW * 52.0);
    final nominalH = math.max(84.0, maxH * 39.0);
    final scale = math.min(
      paper.contentWidth / (score.columns * nominalW),
      (paper.contentHeight - header - footer) / (score.rows * nominalH),
    );
    return PageLayout(nominalW * scale, nominalH * scale, scale);
  }
}

class ScoreFolder {
  final String id;
  String name;
  String? parentId;
  ScoreFolder({required this.id, required this.name, this.parentId});
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'parentId': parentId,
      };
  factory ScoreFolder.fromJson(Map json) => ScoreFolder(
        id: json['id'] as String,
        name: json['name'] as String,
        parentId: json['parentId'] as String?,
      );
}

class ScoreDocument {
  static const defaultNotationFont = 'TteoiJeonggan';
  // Keep the bundled notation face available on every platform. Other
  // choices use local fonts with the bundled font as the glyph fallback.
  static const notationFonts = <String, String>{
    'TteoiJeonggan': '떠이정간체 (기본)',
    'MONUN Sans': 'MONUN Sans',
    'AppleMyungjo': '애플 명조',
    'Apple SD Gothic Neo': '애플 SD 산돌고딕 Neo',
    'Malgun Gothic': '맑은 고딕',
    'Noto Serif CJK KR': '본명조',
    'Noto Sans CJK KR': '본고딕',
  };
  static String readNotationFont(Object? value) =>
      value is String && notationFonts.containsKey(value)
          ? value : defaultNotationFont;
  String notationFont;
  Map<String, dynamic> sound = {};
  final String id;
  String? folderId;
  String title;
  PaperSpec paper;
  DateTime modified;
  final List<JeongganScore> pages;
  final int defaultParts;
  ScoreDocument({
    required this.id,
    this.folderId,
    required this.title,
    required this.paper,
    required this.pages,
    this.defaultParts = 1,
    String notationFont = defaultNotationFont,
    DateTime? modified,
  }) : notationFont = readNotationFont(notationFont),
       modified = modified ?? DateTime.now() {
    if (defaultParts < 1 || defaultParts > 9)
      throw ArgumentError('invalid default parts');
    if (pages.isEmpty || pages.length > 100)
      throw ArgumentError('invalid page count');
  }
  Map<String, dynamic> toJson() => {
        'id': id,
        'folderId': folderId,
        'title': title,
        'paper': paper.toJson(),
        'defaultParts': defaultParts,
        if (notationFont != defaultNotationFont) 'notationFont': notationFont,
        'sound': sound,
        'modified': modified.toIso8601String(),
        'pages': pages.map((p) => p.toJson()).toList(),
      };
  factory ScoreDocument.fromJson(Map json) => ScoreDocument(
        id: json['id'] as String,
        folderId: json['folderId'] as String?,
        title: json['title'] as String,
        paper: PaperSpec.fromJson(json['paper'] as Map),
        defaultParts: json['defaultParts'] as int? ?? 1,
        notationFont: readNotationFont(json['notationFont']),
        modified: DateTime.parse(json['modified'] as String),
        pages: (json['pages'] as List).map(JeongganScore.fromJson).toList(),
      )..sound = Map<String, dynamic>.from(json['sound'] ?? {});
}

class ScoreCollection {
  final List<ScoreFolder> folders;
  final List<ScoreDocument> documents;
  ScoreCollection({List<ScoreFolder>? folders, List<ScoreDocument>? documents})
      : folders = folders ?? [],
        documents = documents ?? [];
  static int _serial = 0;
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_serial++}';
  Map<String, dynamic> toJson() => {
        'version': 1,
        'folders': folders.map((f) => f.toJson()).toList(),
        'documents': documents.map((d) => d.toJson()).toList(),
      };
  factory ScoreCollection.fromJson(Object? json) {
    if (json is! Map || json['version'] != 1) {
      throw const FormatException('invalid collection');
    }
    final folders = (json['folders'] as List)
        .map((x) => ScoreFolder.fromJson(x as Map))
        .toList();
    final documents = (json['documents'] as List)
        .map((x) => ScoreDocument.fromJson(x as Map))
        .toList();
    final ids = folders.map((f) => f.id).toSet();
    if (ids.length != folders.length ||
        documents.map((d) => d.id).toSet().length != documents.length ||
        folders.any((f) => f.parentId != null && !ids.contains(f.parentId)) ||
        documents.any((d) => d.folderId != null && !ids.contains(d.folderId))) {
      throw const FormatException('invalid folder references');
    }
    final parents = {for (final f in folders) f.id: f.parentId};
    for (final f in folders) {
      final seen = {f.id};
      String? parent = f.parentId;
      while (parent != null) {
        if (!seen.add(parent)) throw const FormatException('folder cycle');
        parent = parents[parent];
      }
    }
    return ScoreCollection(folders: folders, documents: documents);
  }
}

