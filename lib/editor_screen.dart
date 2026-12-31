import 'language.dart';
import 'glyph_ink.dart';
import 'package:flutter/gestures.dart';
import 'desktop_keys.dart';
import 'music.dart';
import 'ensemble.dart';
import 'dart:ui' show AppExitResponse;
import 'player.dart';
import 'rhythm_input.dart';
import 'gap_marks.dart';
import 'gap_dialog.dart';
import 'appearance.dart';
import 'preview.dart';
import 'export.dart';
import 'commands.dart';
import 'guides.dart';
import 'help.dart';
import 'text_tools.dart';
import 'designer.dart';
import 'sheet.dart';
import 'notation.dart';
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'score_model.dart';
import 'document_model.dart';

class LibrarySymbol {
  final String id, name, text, category, code, labelStatus;
  const LibrarySymbol(
    this.id,
    this.name,
    this.text,
    this.category,
    this.code,
    this.labelStatus,
  );
  factory LibrarySymbol.fromJson(Map<String, dynamic> j) => LibrarySymbol(
        j['id'] as String,
        j['name'] as String,
        j['text'] as String,
        j['category'] as String,
        j['codepoint'] as String,
        j['label_status'] as String,
      );
}

class EditorScreen extends StatefulWidget {
  final ScoreDocument document;
  final Future<void> Function() onSave;
  const EditorScreen({super.key, required this.document, required this.onSave});
  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen>
    with Commands<EditorScreen> {
  @override
  bool get pageHelp => true;
  bool hideTools = false;
  final _sigimHeader = GlobalKey();
  void _revealSigim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final header = _sigimHeader.currentContext;
      if (mounted && header != null)
        Scrollable.ensureVisible(header,
            duration: const Duration(milliseconds: 170), curve: Curves.easeOut);
    });
  }

  final folded = <String>{...panels}..remove('음정');
  bool get compactTools => MediaQuery.sizeOf(context).height < 710;
  static const panels = ['정간 설정', '음정', '장단', '시김새', '악상기호', '정간 배열'];
  void toggleTools() => setState(() => hideTools = !hideTools);
  void _export() {
    exportDialog(
        context,
        document,
        [...document.pages]..[pageIndex] = score,
        pageIndex,
        (n) => _noteGlyph(n),
        isLeaf && customController.text != selectedNode.text,
        depthGlyph: (n, depth) => _noteGlyph(n, null, depth));
  }

  void previewPages() {
    final pages = [...document.pages]..[pageIndex] = score;
    final pending = isLeaf && customController.text != selectedNode.text;
    Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PrintPreview(
            document: document,
            pages: pages,
            paper: paper,
            initial: pageIndex,
            pending: pending,
            glyph: (n) => _noteGlyph(n),
            depthGlyph: (n, depth) => _noteGlyph(n, null, depth))));
  }

  TextEditingValue? draftRedo;
  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (!shift && k == LogicalKeyboardKey.keyE) {
      _export();
      return true;
    }
    if (!shift && k == LogicalKeyboardKey.keyP) {
      previewPages();
      return true;
    }
    if (!shift && k == LogicalKeyboardKey.backslash) {
      toggleTools();
      return true;
    }
    if (k == LogicalKeyboardKey.keyZ) {
      if (pitchFocus.hasFocus && isLeaf) {
        if (customController.value.composing.isValid) return false;
        if (shift && draftRedo != null) {
          customController.value = draftRedo!;
          draftRedo = null;
          return true;
        }
        if (customController.text != selectedNode.text) {
          if (!shift) {
            final draft = customController.value;
            _syncInput();
            draftRedo = draft;
            _typeHere();
          }
          return true;
        }
      } else if (typing && !titleFocus.hasFocus) {
        return false;
      }
      if (titleFocus.hasFocus && titleController.value.composing.isValid)
        return false;
      shift ? _redo() : _undo();
      return true;
    }
    if (k == LogicalKeyboardKey.keyS && !shift) {
      _saveNow();
      return true;
    }
    if (k == LogicalKeyboardKey.equal ||
        k == LogicalKeyboardKey.add ||
        k == LogicalKeyboardKey.numpadAdd ||
        k == LogicalKeyboardKey.minus ||
        k == LogicalKeyboardKey.numpadSubtract ||
        k == LogicalKeyboardKey.digit0 ||
        k == LogicalKeyboardKey.numpad0) {
      final down = k == LogicalKeyboardKey.minus ||
          k == LogicalKeyboardKey.numpadSubtract;
      setState(() => zoom =
          k == LogicalKeyboardKey.digit0 || k == LogicalKeyboardKey.numpad0
              ? 1.0
              : (zoom + (down ? -.1 : .1)).clamp(.5, 1.5).toDouble());
      return true;
    }
    if (typing &&
        (!pitchFocus.hasFocus || customController.text != selectedNode.text))
      return false;
    final subdivision = _rhythmDigit(k);
    if (!shift && (subdivision == 2 || subdivision == 3)) {
      if (pitchFocus.hasFocus && customController.value.composing.isValid) return false;
      if (selectedPath.length < BeatNode.maxDepth) {
        _changeParts(List.of(selectedPath), subdivision!);
      }
      return true;
    }
    if (!shift && k == LogicalKeyboardKey.keyD && document.pages.length < 100) {
      _remember(full: true);
      document.pages
          .insert(pageIndex + 1, JeongganScore.fromJson(score.toJson()));
      _switchPage(pageIndex + 1);
      return true;
    }
    return false;
  }

  final titleFocus = FocusNode();

  static const fontName = 'TteoiJeonggan';
  int register = 2;
  bool _octaveKey(KeyEvent e) {
    final keys = HardwareKeyboard.instance;
    final k = e.logicalKey;
    if (!keys.isAltPressed ||
        keys.isControlPressed ||
        keys.isMetaPressed ||
        (k != LogicalKeyboardKey.arrowUp && k != LogicalKeyboardKey.arrowDown))
      return false;
    if (e is KeyDownEvent) _octave(k == LogicalKeyboardKey.arrowUp ? 1 : -1);
    return true;
  }

  void _octave(int delta) {
    final pending = isLeaf && customController.text != selectedNode.text;
    final changes = <BeatNode, String>{};
    for (final entry in selectedNode.timeline()) {
      final note = entry.note;
      final value = pending ? customController.text : note.text;
      final glyph = pitchMap[value.trim()];
      if (glyph == null || glyph == '△' || glyph == '－') continue;
      final next = shiftPitch(value, delta);
      if (next == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('음역을 벗어나는 음이 있어 선택 범위를 그대로 두었습니다.'))));
        return;
      }
      changes[note] = next;
    }
    if (changes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('율명이 있는 음을 선택하거나 여러 음 입력을 먼저 확정해 주세요.'))));
      return;
    }
    setState(() {
      _remember();
      changes.forEach((node, text) => node.text = text);
      _syncInput();
      if (isLeaf) {
        final next =
            registers.indexWhere((row) => row.contains(selectedNode.text));
        if (next >= 0) register = next;
      }
      status = '${changes.length}음 · 한 옥타브 ${delta > 0 ? "올림" : "내림"}';
    });
    if (pitchFocus.hasFocus) _typeHere();
  }

  static const basicSymbols = ['△', '－', '○', '●', '〃', '〻', '∨', '·', '<'];
  late JeongganScore score;
  int pageIndex = 0;
  int part = 0;
  PartGrid get notesGrid => score.layer(part);
  late String checkpoint;
  late final AppLifecycleListener lifecycle;
  bool asking = false;
  bool leaving = false;
  bool acceptInput() {
    if (!isLeaf || customController.text == selectedNode.text) return true;
    final pending = customController.text;
    if (pending.trim().isEmpty) {
      _syncInput();
      return true;
    }
    final many = parseNotes(pending);
    if (many?.length == 4) {
      _setNote(pending);
      return false;
    }
    final before = selectedNode;
    _setNote(pending);
    return many == null || many.length == 1 || !before.isLeaf;
  }

  void restoreDocument(String json) {
    final d = ScoreDocument.fromJson(jsonDecode(json));
    document
      ..paper = d.paper
      ..title = d.title
      ..sound = d.sound
      ..notationFont = d.notationFont
      ..modified = d.modified;
    document.pages
      ..clear()
      ..addAll(d.pages);
  }

  Future<bool> confirmExit() async {
    if (asking ||
        leaving ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) return false;
    asking = true;
    try {
      final decision = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
                  title: const UiLabel('저장하고 나갈까요?'),
                  scrollable: true,
                  content: Text(tr('저장하지 않으면 마지막 직접 저장 이후의 변경을 취소합니다.')),
                  actions: [
                    TextButton(
                        key: const ValueKey('stay'),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(tr('계속 편집'))),
                    TextButton(
                        key: const ValueKey('discard'),
                        onPressed: () => Navigator.pop(ctx, 'discard'),
                        child: const UiLabel('저장 안 함')),
                    FilledButton(
                        key: const ValueKey('save-exit'),
                        onPressed: () => Navigator.pop(ctx, 'save'),
                        child: const UiLabel('저장 후 나가기'))
                  ]));
      if (decision == null || !mounted) return false;
      if (decision == 'save' && !acceptInput()) return false;
      if (!mounted) return false;
      setState(() => leaving = true);
      final current = jsonEncode(document.toJson());
      try {
        if (decision == 'discard') {
          ++saveGeneration;
          restoreDocument(checkpoint);
          await widget.onSave();
        } else if (!await _saveNow()) {
          throw StateError('save');
        }
        return true;
      } catch (_) {
        if (decision == 'discard') {
          restoreDocument(current);
          document.pages[pageIndex] = score;
        }
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(tr('저장하지 못했습니다. 편집을 계속할 수 있습니다.'))));
        return false;
      } finally {
        if (mounted) setState(() => leaving = false);
      }
    } finally {
      asking = false;
    }
  }

  Future<void> leave() async {
    if (await confirmExit() && mounted) Navigator.pop(context);
  }

  Future<void> configureParts() async {
    if (!acceptInput()) return;
    final next = await chooseEnsemble(context, score.voices, oldNames: score.voiceNames);
    if (next == null || !mounted) return;
    final keep = next.voices.isEmpty ? 1 : next.voices.length;
    if (document.pages.any((p) => p.layers
            .skip(keep)
            .any((grid) => grid.any((row) => row.any((n) => n.hasContent)))) &&
        !await _confirm('파트 삭제', '모든 쪽에서 $keep파트 뒤의 음과 시김새가 삭제됩니다. 계속할까요?'))
      return;
    if (!mounted) return;
    setState(() {
      _remember(full: true);
      for (final s in document.pages) {
        s.arrangeVoices(next.voices, parts: document.defaultParts, displayNames: next.names);
      }
      _restoreScore(score);
    });
  }

  void pickPart(int k, [int? row, int? column]) {
    if (!acceptInput()) return;
    part = k;
    final r = row ?? selectedRow, c = column ?? selectedColumn;
    _select(r, c, notesGrid[r][c].firstLeafPath());
  }

  Widget partBar() => Material(
      color: context.studio.panel,
      child: SizedBox(
          height: 44,
          child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                TextButton.icon(
                    onPressed: configureParts,
                    icon: const Icon(Icons.tune, size: 17),
                    label: Text(tr('총보'))),
                for (int i = 0; i < score.partCount; i++)
                  Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: ChoiceChip(
                          key: ValueKey('part-$i'),
                          label: Text('${i + 1} · ${score.voiceName(i)}'),
                          showCheckmark: false,
                          selected: i == part,
                          onSelected: (_) => pickPart(i)))
              ])));
  int saveGeneration = 0;
  bool savePending = false;
  String saveStatus = '기기에 저장됨';
  ScoreDocument get document => widget.document;
  PaperSpec get paper => document.paper;
  int selectedRow = 0, selectedColumn = 0;
  List<int> selectedPath = [];
  bool showSubdivisionLines = false;
  bool batch = false;
  double zoom = 1.0;
  String status = '정간을 선택한 후 소박이나 율명을 입력하세요.';
  final customController = TextEditingController();
  final titleController = TextEditingController(text: '새 정간보');
  final rowController = TextEditingController(text: '4');
  final colController = TextEditingController(text: '8');
  final searchController = TextEditingController();
  List<LibrarySymbol> librarySymbols = [];
  String? libraryError;
  final filters = ['전체', '전체', '장구 고법'];
  final placements = ['자동', '자동', '자동'];
  final expressionSearch = TextEditingController(),
      rhythmSearch = TextEditingController();
  final List<Map<String, dynamic>> undoStack = [], redoStack = [];

  String get placeLabel => score.style.lines == 1
      ? '${selectedColumn + 1}열 ${selectedRow + 1}행'
      : '${selectedColumn ~/ score.perLine + 1}줄 ${selectedColumn + 1}장단 ${selectedRow + 1}박';
  BeatNode get selectedRoot => notesGrid[selectedRow][selectedColumn];
  BeatNode get selectedNode => selectedRoot.at(selectedPath);
  BeatFraction get selectedDuration => selectedRoot.durationAt(selectedPath);
  bool get isLeaf => selectedNode.isLeaf;

  void refreshLanguage() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    language.addListener(refreshLanguage);
    checkpoint = jsonEncode(document.toJson());
    lifecycle = AppLifecycleListener(
        onExitRequested: () async => await confirmExit()
            ? AppExitResponse.exit
            : AppExitResponse.cancel);
    pitchFocus.onKeyEvent = _pitchKey;
    _restoreScore(document.pages.first);
    _loadSymbols();
  }

  @override
  void dispose() {
    language.removeListener(refreshLanguage);
    lifecycle.dispose();
    titleFocus.dispose();
    pitchFocus.dispose();
    scoreFocus.dispose();
    for (final c in [
      customController,
      titleController,
      rowController,
      colController,
      searchController,
      expressionSearch,
      rhythmSearch,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSymbols() async {
    try {
      final rows = jsonDecode(
        await rootBundle.loadString('assets/gugak_symbols.json', cache: false),
      ) as List;
      final loaded = rows
          .map(
            (r) => LibrarySymbol.fromJson(Map<String, dynamic>.from(r as Map)),
          )
          .toList();
      if (!mounted) return;
      setState(() => librarySymbols = loaded);
    } catch (_) {
      if (mounted) setState(() => libraryError = '기호 라이브러리를 불러오지 못했습니다.');
    }
  }

  Map<String, dynamic> _snapshot(bool full, [int? at]) {
    document.pages[pageIndex] = score;
    final index = at ?? pageIndex;
    return {
      'index': index,
      'part': part,
      'sound': document.sound,
      'notationFont': document.notationFont,
      'paper': document.paper,
      'title': score.title,
      if (full)
        'pages': document.pages.map((p) => p.toJson()).toList()
      else
        'page': document.pages[index].toJson()
    };
  }

  void _remember({bool full = false}) {
    undoStack.add(_snapshot(full));
    if (undoStack.length > 60) undoStack.removeAt(0);
    redoStack.clear();
    _queueSave();
  }

  /// Snapshot the current page into the document after the synchronous edit.
  void _queueSave() {
    if (savePending || leaving) return;
    savePending = true;
    scheduleMicrotask(() {
      savePending = false;
      if (mounted && !leaving) _saveNow(automatic: true);
    });
  }

  Future<bool> _saveNow({bool automatic = false}) async {
    if (!automatic && !leaving && !acceptInput()) return false;
    document.title = score.title;
    document.pages[pageIndex] = score;
    for (final page in document.pages) {
      page.title = document.title;
    }
    final generation = ++saveGeneration;
    final explicit = automatic ? null : jsonEncode(document.toJson());
    if (mounted) setState(() => saveStatus = '저장 중…');
    try {
      await widget.onSave();
      if (explicit != null) checkpoint = explicit;
      if (mounted && generation == saveGeneration) {
        setState(() => saveStatus = automatic ? '자동 저장됨' : '기기에 저장됨');
      }
      return true;
    } catch (_) {
      if (mounted && generation == saveGeneration) {
        setState(() => saveStatus = '저장 실패 · 저장 버튼으로 재시도');
      }
      return false;
    }
  }

  void _switchPage(int index) {
    if (index < 0 || index >= document.pages.length || index == pageIndex)
      return;
    document.pages[pageIndex] = score;
    document.title = score.title;
    setState(() {
      pageIndex = index;
      selectedRow = 0;
      selectedColumn = 0;

      _restoreScore(document.pages[index]..title = document.title);
      status = '${index + 1}페이지 편집 중';
    });
  }

  void _addPage() {
    if (document.pages.length >= 100) return;
    document.pages[pageIndex] = score;
    document.title = score.title;
    _remember(full: true);
    final newPage = JeongganScore.empty(
      title: score.title,
      rows: score.rows,
      columns: score.perLine,
      layout: score.style.clone()..boxes.clear(),
    );
    newPage.arrangeVoices(score.voices, parts: document.defaultParts, displayNames: List.generate(score.voices.length, (i) => i < score.voiceNames.length ? score.voiceNames[i] : null));
    if (document.defaultParts > 1) {
      for (final row in newPage.cells) {
        for (final node in row) {
          node.setParts(document.defaultParts, depth: 0);
        }
      }
    }
    for (final t in newPage.style.rhythms) {
      t.clear();
    }
    document.pages.insert(pageIndex + 1, newPage);
    _switchPage(pageIndex + 1);
    _queueSave();
  }

  Future<void> _deletePage() async {
    if (document.pages.length <= 1) return;
    if (!await _confirm(
          '페이지 삭제',
          '${pageIndex + 1}페이지 전체를 삭제하시겠습니까? 실행 취소로 복원할 수 있습니다.',
        ) ||
        !mounted) return;
    setState(() {
      _remember(full: true);
      document.pages.removeAt(pageIndex);
      pageIndex = pageIndex.clamp(0, document.pages.length - 1).toInt();
      selectedRow = selectedColumn = 0;

      _restoreScore(document.pages[pageIndex]..title = document.title);
    });
    _queueSave();
  }

  Future<void> _paperSettings() async {
    var kind = paper.kind;
    var landscape = paper.landscape;
    var margin = paper.marginMm;
    final result = await showDialog<PaperSpec>(
      context: context,
      builder: (ctx) => DraftBuilder(
        snapshot: () {
          final old0 = kind;
          final old1 = landscape;
          final old2 = margin;
          return () {
            kind = old0;
            landscape = old1;
            margin = old2;
          };
        },
        builder: (ctx, update) => AlertDialog(
          title: Text(tr('전체 문서 용지 설정')),
          content: SizedBox(
            width: 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<PaperKind>(
                  key: ValueKey(kind),
                  initialValue: kind,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: trMaybe('용지 크기')),
                  items: PaperKind.values
                      .map(
                        (k) => DropdownMenuItem(
                            value: k, child: Text(tr(k.label))),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) update(() => kind = v);
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(tr('세로'))),
                    ButtonSegment(value: true, label: Text(tr('가로'))),
                  ],
                  selected: {landscape},
                  onSelectionChanged: (v) => update(() => landscape = v.first),
                ),
                const SizedBox(height: 10),
                Text(tr('여백 ${margin.round()} mm')),
                Slider(
                  min: 5,
                  max: 30,
                  divisions: 25,
                  value: margin,
                  onChanged: (v) => update(() => margin = v),
                ),
                Text(tr('모든 페이지에 적용됩니다. 악보 내용은 유지됩니다.')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const UiLabel('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                PaperSpec(kind: kind, landscape: landscape, marginMm: margin),
              ),
              child: const UiLabel('적용'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _remember();
      document.paper = result;
    });
    _queueSave();
  }

  void _syncInput() {
    draftRedo = null;
    customController.text = selectedNode.isLeaf ? selectedNode.text : '';
  }

  void _select(int row, int col, List<int> path) {
    scoreFocus.requestFocus();
    setState(() {
      selectedRow = row;
      selectedColumn = col;
      selectedPath = List.of(path);
      _syncInput();
    });
  }

  void _restoreScore(JeongganScore s) {
    pendingGap = null;
    score = s;
    part = part.clamp(0, s.partCount - 1);
    selectedRow = selectedRow.clamp(0, score.rows - 1).toInt();
    selectedColumn = selectedColumn.clamp(0, score.columns - 1).toInt();
    selectedRow = selectedRow.clamp(
        0, score.style.countAt(selectedColumn, score.rows) - 1);
    selectedPath = selectedRoot.firstLeafPath();
    titleController.text = score.title;
    rowController.text = '${score.rows}';
    colController.text = '${score.perLine}';
    _syncInput();
  }

  void _undo() => _travel(false);
  void _redo() => _travel(true);
  void _travel(bool redo) {
    final from = redo ? redoStack : undoStack;
    if (from.isEmpty) return;
    setState(() {
      final state = from.removeLast();
      final full = state.containsKey('pages');
      final index = state['index'] as int;
      (redo ? undoStack : redoStack).add(_snapshot(full, full ? null : index));
      if (full) {
        document.pages
          ..clear()
          ..addAll((state['pages'] as List).map(JeongganScore.fromJson));
      } else {
        document.pages[index] = JeongganScore.fromJson(state['page']);
      }
      part = state['part'] as int;
      document.sound = state['sound'];
      document.notationFont = ScoreDocument.readNotationFont(state['notationFont']);
      document.paper = state['paper'];
      document.title = state['title'];
      pageIndex = index;
      _restoreScore(document.pages[index]..title = document.title);
      status = redo ? '다시 실행했습니다.' : '실행을 취소했습니다.';
      _queueSave();
    });
  }

  Future<void> _music() async {
    final pages = [...document.pages]..[pageIndex] = score;
    final t = await showDialog<Tuning>(
        context: context,
        builder: (_) => Player(
            pages,
            pageIndex,
            selectedColumn,
            selectedRow,
            Tuning.read(document.sound),
            isLeaf && customController.text != selectedNode.text));
    if (t != null && mounted)
      setState(() {
        _remember();
        document.sound = t.json();
      });
  }

  Future<void> _pattern() async {
    final root = selectedRoot;
    final notes = root
        .timeline()
        .map((e) => e.note)
        .where((n) => n.hasContent && !(n.text == '－' && n.ornaments.isEmpty))
        .toList();
    final plan = await choosePattern(context, notes.length);
    if (plan == null || !mounted) return;
    final next = arrange(plan, notes);
    setState(() {
      _remember();
      notesGrid[selectedRow][selectedColumn] = next;
      selectedPath = next.firstLeafPath();
      _syncInput();
    });
  }

  Future<void> _meter() async {
    final c = selectedColumn;
    final config = await chooseMeter(context, score, c);
    if (config == null || !mounted) return;
    final (groups, parts) = config;
    final n = groups.isEmpty ? score.rows : groups.reduce((a, b) => a + b);
    if (score.layers.any((grid) => grid.skip(n).any((r) => r[c].hasContent)) ||
        score.gapMarks.any((g) => score.gapColumn(g.lane) == c &&
            (g.isBreath ? g.end >= n - 1e-9 : g.end > n))) {
      await _confirm('각을 줄일 수 없습니다', '뒤쪽 정간의 음이나 행간 기호를 먼저 옮기세요.');
      return;
    }
    setState(() {
      _remember();
      final s = score.style;
      if (groups.isEmpty) {
        s.meters.remove(c);
      } else {
        s.meters[c] = groups;
      }
      if (parts > 0)
        for (int r = 0; r < n; r++) {
          final node = notesGrid[r][c];
          if (!node.hasContent)
            notesGrid[r][c] = BeatNode()..setParts(parts, depth: 0);
        }
      _restoreScore(score);
    });
  }

  Future<void> _fourNotes(List<String> notes) async {
    final root = selectedRoot;
    final fixed = !root.isLeaf;
    if (fixed && (root.parts > 3 || root.children.any((n) => !n.isLeaf))) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('기존 분할을 유지합니다. 각 소박에 1~3음씩 입력해 주세요.'))));
      return;
    }
    var count = fixed ? root.parts : 3;
    final plan = await showDialog<List<int>>(
        context: context,
        builder: (ctx) => DraftBuilder(snapshot: () {
              final old0 = count;
              return () {
                count = old0;
              };
            }, builder: (ctx, update) {
              final patterns = count == 3
                  ? [
                      [2, 1, 1],
                      [1, 2, 1],
                      [1, 1, 2]
                    ]
                  : [
                      [3, 1],
                      [2, 2],
                      [1, 3]
                    ];
              return AlertDialog(
                  title: Text(tr('네 음의 소박 배치')),
                  scrollable: true,
                  content: SizedBox(
                      width: 370,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (fixed)
                              Text(tr('현재 정간 · $count소박'))
                            else
                              SegmentedButton<int>(
                                  segments: [
                                    ButtonSegment(
                                        value: 2, label: Text(tr('2소박'))),
                                    ButtonSegment(
                                        value: 3, label: Text(tr('3소박')))
                                  ],
                                  selected: {
                                    count
                                  },
                                  onSelectionChanged: (v) =>
                                      update(() => count = v.first)),
                            const SizedBox(height: 14),
                            Text(tr('소박별로 묶을 음을 선택하세요.')),
                            for (final p in patterns)
                              Builder(builder: (_) {
                                int offset = 0;
                                final groups = <String>[];
                                final times = <String>[];
                                for (final n in p) {
                                  groups.add(notes
                                      .sublist(offset, offset + n)
                                      .join(' '));
                                  times.add(n == 1
                                      ? '1/$count박'
                                      : '1/${count * n}박 × $n');
                                  offset += n;
                                }
                                return ListTile(
                                    key: ValueKey('group-${p.join()}'),
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(groups.join('  │  '),
                                        style: const TextStyle(
                                            fontSize: 20,
                                            fontFamilyFallback:
                                                notationFallback,
                                            fontFamily: 'TteoiJeonggan')),
                                    subtitle: Text(times.join('  ·  ')),
                                    onTap: () => Navigator.pop(ctx, p));
                              }),
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const UiLabel('취소'))
                  ]);
            }));
    if (!mounted || plan == null) return;
    if (root.hasContent &&
        !await _confirm('정간 전체 입력',
            '이 정간의 기존 율명을 네 음으로 바꿉니다. 각 소박의 시김새는 해당 소박의 첫 음에 유지됩니다. 계속하시겠습니까?'))
      return;
    if (!mounted) return;
    setState(() {
      _remember();
      root.setParts(plan.length, depth: 0);
      var i = 0;
      for (int j = 0; j < plan.length; j++) {
        final node = root.children[j];
        node.setParts(plan[j], depth: 1);
        for (final leaf in node.timeline()) {
          leaf.note.text = notes[i++];
        }
      }
      selectedPath = root.firstLeafPath();
      _syncInput();
      status = '${plan.length}소박에 ${plan.join(" + ")}음으로 입력했습니다.';
    });
  }

  void _setNote(String value) {
    if (!isLeaf) return;
    final notes = parseNotes(value);
    if (notes != null && notes.length == 4) {
      _fourNotes(notes);
      return;
    }
    if (notes != null && notes.length > 1) {
      final max = selectedPath.isEmpty ? 9 : 3;
      if (notes.length > max || selectedPath.length >= BeatNode.maxDepth) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tr('이 위치에서 자동 분할할 수 없습니다. 최대 $max음, 깊이 4단계입니다.'))));
        return;
      }
      setState(() {
        _remember();
        final node = selectedNode;
        node.setParts(notes.length, depth: selectedPath.length);
        for (int i = 0; i < notes.length; i++) {
          node.children[i].text = notes[i];
        }
        selectedPath = [...selectedPath, 0];
        _syncInput();
        status = '각 음을 ${selectedDuration}박으로 나눴습니다.';
      });
      return;
    }
    setState(() {
      _remember();
      selectedNode.text = notes?.single ?? value;
      _syncInput();
      status = '선택한 ${selectedDuration}박에 율명·문자를 입력했습니다.';
    });
  }

  static const quickIds = [
    'tteoi_e0c0',
    'tteoi_e0c1',
    'tteoi_e0c2',
    'tteoi_e0c3',
    'tteoi_e0c4',
    'tteoi_e0c5',
    'tteoi_e041',
    'tteoi_e042',
    'tteoi_e043'
  ];
  List<LibrarySymbol> get quickMarks => [
        for (final id in quickIds)
          for (final s in librarySymbols)
            if (s.id == id) s
      ];
  Ornament gapSymbol(LibrarySymbol s) => Ornament(
      id: s.id,
      name: s.name,
      text: s.text,
      side: OrnamentSide.right,
      scale: .85);
  bool useGap = false;
  bool useExpressionGap = false;
  bool _usesGap(int section) => section == 0 ? useGap : section == 1 && useExpressionGap;
  Ornament? pendingGap;

  void _armGap(Ornament symbol) {
    if (score.style.leading <= 0 &&
        List.generate(
                score.perLine, (c) => score.style.widths[c] ?? score.style.gap)
            .every((w) => w <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('행간 너비나 첫 행 앞 여백을 늘려 주세요.')),
          action: SnackBarAction(
              label: tr('악보 구성 · 행간과 여백'),
              onPressed: () => _design(section: "행간과 여백"))));
      return;
    }
    scoreFocus.requestFocus();
    setState(() {
      moving = false;
      pendingGap = symbol;
    });
  }

  void _stopGap() => setState(() => pendingGap = null);
  void _putGap(GapMark mark, {int? replace}) {
    if (!mark.fits(score.rows, score.columns, lines: score.style.lines) ||
        mark.end > score.gapRowCount(mark.lane) ||
        (mark.isBreath && !score.isBreathVisible(mark))) return;
    final marks = score.gapMarks;
    for (int i = 0; i < marks.length; i++) {
      if (i != replace && marks[i].intersects(mark)) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('이미 기호가 있는 자리입니다. 빈 곳을 선택해 주세요.'))));
        return;
      }
    }
    setState(() {
      _remember();
      if (replace == null) {
        marks.add(mark);
      } else {
        marks[replace] = mark;
      }
      pendingGap = null;
      status = '${mark.symbol.name} · ${mark.row + 1}번째 정간 옆에 배치했습니다.';
    });
  }

  Future<void> _gapDialog(int lane, int row, [int? index, GapMark? slot]) async {
    final choices = <Ornament>[
      ...quickMarks.map(gapSymbol),
      ...librarySymbols.where((s) => _sectionOf(s) != 2 && !quickIds.contains(s.id)).map(gapSymbol),
    ];
    if (choices.isEmpty && libraryError == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('기호를 불러오는 중입니다. 잠시 후 다시 눌러 주세요.'))));
      return;
    }
    final existing = index == null ? null : score.gapMarks[index];
    final initial = existing ??
        (slot ?? GapMark(lane, row, waveSymbol)).copyWith(
            symbol: pendingGap ?? (choices.isEmpty ? waveSymbol : choices.first));
    if (!initial.isWave && !choices.any((s) => s.id == initial.symbol.id))
      choices.add(initial.symbol);
    int end = score.gapRowCount(lane);
    for (final other in score.gapMarks) {
      if (!other.isBreath && other.lane == lane && other.row > row && other.row < end)
        end = other.row;
    }
    final result = await showGapDialog(context,
        choices: choices,
        initial: initial,
        editing: index != null,
        perLine: score.perLine,
        maxSpan: end - row,
        firstEnd: score.gapSlotAt(lane, initial.start, initial.symbol, part: part).endOffset);
    if (result == null || !mounted) return;
    if (result.mark == null && index != null) {
      setState(() {
        _remember();
        score.gapMarks.removeAt(index);
        pendingGap = null;
        status = '행간 기호를 삭제했습니다.';
      });
    } else if (result.mark != null) {
      _putGap(result.mark!, replace: index);
    }
  }

  // Keep the score and its hit targets still while a symbol is armed.
  Widget _toolStrip() => Stack(children: [
        Visibility(
            visible: pendingGap == null,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: _pageTools()),
        if (pendingGap != null) Positioned.fill(child: _gapHint()),
      ]);

  Widget _gapHint() => Material(
      color: context.studio.tint,
      child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(children: [
            const Icon(Icons.touch_app_outlined, size: 17),
            const SizedBox(width: 7),
            Expanded(
                child: Text(
                    '${pendingGap?.name} · ${tr(pendingGap?.id == GapMark.waveId ? "행간을 위아래로 드래그하세요" : "표시한 행간을 누르세요")}',
                    style: const TextStyle(fontSize: 13))),
            TextButton(
                key: const ValueKey('cancel-gap'),
                onPressed: _stopGap,
                child: Text(tr('취소  Esc')))
          ])));

  Widget _gapMode(int section) {
    final p = context.studio;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Material(
          color: p.keyCap,
          borderRadius: BorderRadius.circular(9),
          child: Row(children: [
            for (final gap in [false, true])
              Expanded(
                  child: TextButton(
                      key: ValueKey(section == 0 ? (gap ? 'target-gap' : 'target-note') : (gap ? 'expression-target-gap' : 'expression-target-note')),
                      style: TextButton.styleFrom(
                          minimumSize: const Size(0, 35),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          foregroundColor: _usesGap(section) == gap ? p.contrast : p.ink,
                          backgroundColor: _usesGap(section) == gap ? p.accent : null),
                      onPressed: () => setState(() {
                            if (section == 0) { useGap = gap; } else { useExpressionGap = gap; }
                            pendingGap = null;
                          }),
                      child: Text(tr(gap ? '행간' : '율명 옆'),
                          style: const TextStyle(fontSize: 13))))
          ])),
      const SizedBox(height: 8),
      if (_usesGap(section)) ...[
        Text(tr('기호를 고른 뒤 행간을 누르세요. 행간을 우클릭해도 기호를 고를 수 있어요.'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        if (section == 0) OutlinedButton.icon(
            key: const ValueKey('arm-wave'),
            icon: const Icon(Icons.gesture_rounded, size: 17),
            onPressed: () => _armGap(waveSymbol),
            label: Text(tr('요성 물결선 그리기'))),
      ],
    ]);
  }

  void _addOrnament(LibrarySymbol symbol, int section) {
    if (_usesGap(section)) {
      _armGap(gapSymbol(symbol));
      return;
    }
    final ornamentPlacement = placements[section];
    if (section == 2 &&
        isLeaf &&
        ornamentPlacement == '자동' &&
        (selectedNode.text.isEmpty ||
            librarySymbols.any(
                (e) => e.category == '장단' && e.text == selectedNode.text))) {
      _setNote(symbol.text);
      scoreFocus.requestFocus();
      if (autoAdvance) _nextLeaf();
      return;
    }
    if (!isLeaf || selectedNode.ornaments.length >= BeatNode.maxOrnaments)
      return;
    final side = ornamentPlacement == '왼쪽'
        ? OrnamentSide.left
        : ornamentPlacement == '오른쪽'
            ? OrnamentSide.right
            : symbol.category == '앞시김새'
                ? OrnamentSide.left
                : OrnamentSide.right;
    setState(() {
      _remember();
      selectedNode.ornaments.add(
        Ornament(
          id: symbol.id,
          name: symbol.name,
          text: symbol.text,
          side: side,
        ),
      );
      status = '율명 옆에 ${symbol.name} 기호를 넣었습니다.';
    });
  }

  Future<void> _customOrnament(int section) async {
    if (!_usesGap(section) &&
        (!isLeaf || selectedNode.ornaments.length >= BeatNode.maxOrnaments))
      return;
    var draft = '';
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(section == 0 ? '시김새 직접 입력' : '악상기호 직접 입력')),
        content: TextFormField(
          onChanged: (text) => draft = text,
          autofocus: true,
          decoration: InputDecoration(
            labelText: trMaybe('문자·기호'),
            hintText: trMaybe('예: ∧, ~ 또는 전용 기호'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const UiLabel('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft),
            child: const UiLabel('추가'),
          ),
        ],
      ),
    );
    if (!mounted || value == null || value.isEmpty) return;
    _addOrnament(
        LibrarySymbol(section == 0 ? 'custom' : 'custom-expression', '사용자 기호',
            value, '기타', '', '직접 입력'),
        section);
  }

  void _changeMark(int index, Ornament mark, {bool record = true}) {
    if (!isLeaf || index >= selectedNode.ornaments.length) return;
    setState(() {
      if (record) _remember();
      selectedNode.ornaments[index] = mark;
    });
  }

  void _removeMark(int index) {
    if (!isLeaf) return;
    setState(() {
      _remember();
      selectedNode.ornaments.removeAt(index);
    });
  }

  void _clearLeaf() {
    if (!isLeaf) return;
    setState(() {
      _remember();
      selectedNode.text = '';
      selectedNode.ornaments.clear();
      _syncInput();
      status = '선택한 소박의 율명과 시김새를 지웠습니다.';
    });
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr(title)),
          content: Text(tr(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const UiLabel('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('계속')),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _changeParts(List<int> path, int count) async {
    final node = selectedRoot.at(path);
    if (node.parts == count) return;
    final lost = node.discardedFilledLeaves(count);
    if (lost > 0 &&
        !await _confirm(
          '소박 축소',
          '입력된 소박 $lost개의 내용이 사라집니다. 남는 소박의 내용은 유지되며, 실행 취소로 되돌릴 수 있습니다. 계속하시겠습니까?',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _remember();
      node.setParts(count, depth: path.length, allowDiscard: lost > 0);
      selectedPath = selectedRoot.firstLeafPath(path);
      _syncInput();
      status = count == 1
          ? '분할을 합쳤습니다.'
          : '소박을 $count등분했습니다. 선택 음의 시가는 ${selectedDuration}박입니다.';
    });
  }

  Future<void> _primarySettings() async {
    var current = selectedRoot.parts;
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => DraftBuilder(
        snapshot: () {
          final old0 = current;
          return () {
            current = old0;
          };
        },
        builder: (ctx, update) => AlertDialog(
          title: Text(tr('한 정간의 소박 설정')),
          scrollable: true,
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('한 정간(1박)을 몇 개의 같은 길이 소박으로 나눌지 선택하세요.')),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(9, (i) {
                    final n = i + 1;
                    return ChoiceChip(
                      key: ValueKey('primary-$n'),
                      label: Text(tr('$n소박')),
                      selected: current == n,
                      onSelected: (_) => update(() => current = n),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                Text(
                  tr('각 소박: ${BeatFraction(1, current)}박'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 34,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.studio.muted),
                  ),
                  child: Row(
                    children: List.generate(
                      current,
                      (i) => Expanded(
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: i == 0
                                    ? Colors.transparent
                                    : context.studio.divider,
                              ),
                            ),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr('각 소박을 다시 2·3등분할 수 있습니다. 예: $current × 3 → 1/${current * 3}박.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const UiLabel('취소'),
            ),
            FilledButton(
              key: const ValueKey('apply-primary'),
              onPressed: () => Navigator.pop(ctx, current),
              child: const UiLabel('적용'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) await _changeParts(const [], chosen);
  }

  void _selectParent() {
    if (selectedPath.isEmpty) return;
    _select(
      selectedRow,
      selectedColumn,
      selectedPath.sublist(0, selectedPath.length - 1),
    );
  }

  Future<void> _merge() async {
    if (selectedNode.isLeaf && selectedPath.isEmpty) return;
    final path = selectedNode.isLeaf
        ? selectedPath.sublist(0, selectedPath.length - 1)
        : List<int>.of(selectedPath);
    await _changeParts(path, 1);
  }

  final pitchFocus = FocusNode(debugLabel: '연속 입력');
  final scoreFocus = FocusNode(debugLabel: '악보 이동');
  final activeCell = GlobalKey();
  bool autoAdvance = false;
  void _nextLeaf() => _step(1);
  void _step(int direction) {
    final leaves = selectedRoot.timeline().toList();
    final current = leaves.indexWhere((e) => _same(e.path, selectedPath));
    final next = current + direction;
    if (next >= 0 && next < leaves.length) {
      _select(selectedRow, selectedColumn, leaves[next].path);
    } else {
      int index = selectedColumn * score.rows + selectedRow + direction;
      if (direction > 0 &&
          selectedRow + 1 >= score.style.countAt(selectedColumn, score.rows))
        index = (selectedColumn + 1) * score.rows;
      if (index < 0 || index >= score.rows * score.columns) {
        final page = pageIndex + direction;
        if (page < 0 || page >= document.pages.length) {
          setState(() => status = direction < 0 ? '첫 소박입니다.' : '마지막 소박입니다.');
          return;
        }
        _switchPage(page);
        index = direction < 0 ? score.rows * score.columns - 1 : 0;
      }
      final c = index ~/ score.rows,
          r = (index % score.rows)
              .clamp(0, score.style.countAt(c, score.rows) - 1);
      final voices = notesGrid[r][c].timeline();
      _select(r, c, (direction < 0 ? voices.last : voices.first).path);
    }
    _reveal();
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = activeCell.currentContext;
      if (ctx != null && mounted)
        Scrollable.ensureVisible(ctx,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      if (ctx != null && mounted)
        Scrollable.ensureVisible(ctx,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    });
  }

  void _side(int delta) {
    final col = selectedColumn + delta;
    if (col < 0 || col >= score.columns) return;
    final from = selectedRoot
        .timeline()
        .firstWhere((v) => _same(v.path, selectedPath),
            orElse: () => selectedRoot.timeline().first)
        .start;
    final row = selectedRow.clamp(0, score.style.countAt(col, score.rows) - 1);
    final to = notesGrid[row][col].timeline().lastWhere((v) =>
        v.start.numerator * from.denominator <=
        from.numerator * v.start.denominator);
    _select(row, col, to.path);
    _reveal();
  }

  void _typeHere() {
    if (!isLeaf) return;
    pitchFocus.requestFocus();
    customController.selection = TextSelection(
        baseOffset: 0, extentOffset: customController.text.length);
  }

  void _submitPitch(String value, {bool back = false}) {
    void advance() {
      _step(back ? -1 : 1);
      _typeHere();
    }

    final notes = parseNotes(value);
    if (value == selectedNode.text || value.trim().isEmpty) {
      advance();
      return;
    }
    if (notes != null && notes.length > 1) {
      final original = selectedNode;
      final path = List<int>.of(selectedPath);
      _setNote(value);
      if (!original.isLeaf && notes.length != 4) {
        selectedPath = [...path, back ? 0 : original.parts - 1];
        advance();
      }
      return;
    }
    _setNote(value);
    advance();
  }

  int? _rhythmDigit(LogicalKeyboardKey key) {
    final digits = {
      LogicalKeyboardKey.digit1: 1, LogicalKeyboardKey.numpad1: 1,
      LogicalKeyboardKey.digit2: 2, LogicalKeyboardKey.numpad2: 2,
      LogicalKeyboardKey.digit3: 3, LogicalKeyboardKey.numpad3: 3,
      LogicalKeyboardKey.digit4: 4, LogicalKeyboardKey.numpad4: 4,
      LogicalKeyboardKey.digit6: 6, LogicalKeyboardKey.numpad6: 6,
      LogicalKeyboardKey.digit9: 9, LogicalKeyboardKey.numpad9: 9,
    };
    return digits[key];
  }

  void _rhythmShortcut(KeyEvent e) {
    if (e is! KeyDownEvent) return;
    final count = _rhythmDigit(e.logicalKey);
    if (count == null) return;
    if (!HardwareKeyboard.instance.isShiftPressed) {
      _changeParts(const [], count);
    } else if (count == 1) {
      _merge();
    } else if (selectedPath.length < BeatNode.maxDepth) {
      _changeParts(List.of(selectedPath), count);
    }
  }

  KeyEventResult _keys(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent || ModalRoute.of(context)?.isCurrent != true)
      return KeyEventResult.ignored;
    if (pendingGap != null && e.logicalKey == LogicalKeyboardKey.escape) {
      _stopGap();
      return KeyEventResult.handled;
    }
    if (pitchFocus.hasFocus &&
        e.logicalKey == LogicalKeyboardKey.escape &&
        !customController.value.composing.isValid) {
      _syncInput();
      scoreFocus.requestFocus();
      return KeyEventResult.handled;
    }
    final f = FocusManager.instance.primaryFocus?.context;
    if (f?.findAncestorWidgetOfExactType<EditableText>() != null ||
        f?.widget is EditableText) return KeyEventResult.ignored;
    if (_octaveKey(e)) return KeyEventResult.handled;
    final k = e.logicalKey;
    final keys = HardwareKeyboard.instance;
    // Commands handles primary shortcuts once per key press on the active route.
    final shift = keys.isShiftPressed;
    if (keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed)
      return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.pageDown || k == LogicalKeyboardKey.pageUp) {
      if (e is KeyDownEvent) {
        _switchPage(pageIndex + (k == LogicalKeyboardKey.pageUp ? -1 : 1));
        _reveal();
      }
    } else if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.arrowUp) {
      _step(k == LogicalKeyboardKey.arrowDown ? 1 : -1);
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight) {
      _side(k == LogicalKeyboardKey.arrowLeft ? 1 : -1);
    } else if (!scoreFocus.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    } else if (k == LogicalKeyboardKey.enter ||
        k == LogicalKeyboardKey.numpadEnter) {
      _step(shift ? -1 : 1);
    } else if (k == LogicalKeyboardKey.delete ||
        k == LogicalKeyboardKey.backspace) {
      _clearLeaf();
    } else if (k == LogicalKeyboardKey.keyI) {
      _typeHere();
    } else if (k == LogicalKeyboardKey.f2) {
      _editSelected();
    } else if (_rhythmDigit(k) != null) {
      _rhythmShortcut(e);
    } else if (k == LogicalKeyboardKey.keyM) {
      _merge();
    } else if (k == LogicalKeyboardKey.space) {
      _setNote('－');
      _nextLeaf();
    } else if (k == LogicalKeyboardKey.keyR) {
      _setNote('△');
      _nextLeaf();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _design({String? section}) async {
    if (pendingGap != null) _stopGap();
    final result = await Navigator.push<PageStyle>(
        context,
        MaterialPageRoute(
            builder: (_) => SheetDesigner(
                score: score, paper: paper, initialSection: section)));
    if (result != null && mounted)
      setState(() {
        _remember();
        _restoreScore(score.designed(result, parts: document.defaultParts));
      });
  }

  bool _same(List<int> a, List<int> b) =>
      a.length == b.length &&
      List.generate(a.length, (i) => a[i] == b[i]).every((v) => v);

  Future<void> _resizeGrid(int newRows, int newColumns) async {
    newRows = newRows.clamp(1, 32).toInt();
    newColumns = newColumns.clamp(1, 32).toInt();
    final next = score.style.clone();
    if (newRows != score.rows) {
      if (!next.manualLines) next.automaticLines = true;
      next.followMeter(newRows);
    }
    final lost = score.lostContent(newRows, newColumns, next);
    final resized = score.resized(newRows, newColumns,
        layout: next, parts: document.defaultParts, allowDiscard: true);
    if (!resized.fitsGaps(resized.style)) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('기호가 있는 각의 여백을 먼저 넓혀 주세요.'))));
      return;
    }
    if (lost > 0 &&
        !await _confirm(
          '정간 삭제',
          '입력한 정간과 기호 중 $lost개가 지면을 벗어나 삭제됩니다. 실행 취소할 수 있습니다. 계속하시겠습니까?',
        )) return;
    if (!mounted) return;
    setState(() {
      _remember();
      _restoreScore(resized);
      status = '악보 크기를 변경했습니다.';
    });
  }

  Future<void> _copyScore() async {
    await Clipboard.setData(
      ClipboardData(
        text: const JsonEncoder.withIndent('  ').convert(score.toJson()),
      ),
    );
    if (mounted) {
      setState(() => status = '율명·시김새·분박 구조를 포함한 JSON을 복사했습니다.');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('악보 JSON이 복사되었습니다.'))));
    }
  }

  Future<void> _pasteScore() async {
    var draft = '';
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('악보 페이지 데이터 불러오기 (JSON)')),
        content: SizedBox(
          width: 520,
          child: TextFormField(
            onChanged: (text) => draft = text,
            minLines: 5,
            maxLines: 12,
            decoration: InputDecoration(
              hintText: trMaybe('v1~v3 악보 JSON을 붙여넣으세요.'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const UiLabel('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft),
            child: Text(tr('불러오기')),
          ),
        ],
      ),
    );
    if (!mounted || value == null || value.trim().isEmpty) return;
    try {
      final loaded = JeongganScore.fromJson(jsonDecode(value));
      setState(() {
        _remember();
        _restoreScore(loaded);
        status = '악보를 불러왔습니다.';
      });
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('올바른 모눈 JSON이 아닙니다.'))),
        );
    }
  }

  Future<void> _editSelected() async {
    if (!isLeaf) return;
    var draft = selectedNode.text;
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('${selectedDuration}박 율명 편집')),
        content: TextFormField(
          initialValue: draft,
          onChanged: (text) => draft = text,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const UiLabel('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft),
            child: const UiLabel('적용'),
          ),
        ],
      ),
    );
    if (mounted && value != null) _setNote(value);
  }

  static const _panelIcons = [
    Icons.grid_on_rounded,
    Icons.music_note_outlined,
    Icons.album_outlined,
    Icons.waves_rounded,
    Icons.show_chart_rounded,
    Icons.layers_outlined
  ];
  Widget _section(String heading, Widget body) {
    final closed = folded.contains(heading);
    final p = context.studio;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Divider(height: 1, color: p.divider),
      Semantics(
          key: heading == '시김새' ? _sigimHeader : null,
          expanded: !closed,
          button: true,
          child: InkWell(
              key: ValueKey('fold-$heading'),
              onTap: () => setState(() {
                    if (closed) {
                      folded.remove(heading);
                      if (heading == '시김새') _revealSigim();
                    } else {
                      folded.add(heading);
                    }
                  }),
              child: SizedBox(
                  height: compactTools ? 36 : 48,
                  child: Row(children: [
                    const SizedBox(width: 3),
                    Icon(_panelIcons[panels.indexOf(heading)],
                        size: 19, color: p.ink),
                    const SizedBox(width: 11),
                    Expanded(
                        child: Text(tr(heading),
                            style: TextStyle(
                                fontSize: compactTools ? 14 : 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -.3))),
                    Icon(
                        closed
                            ? Icons.chevron_right
                            : Icons.expand_less_rounded,
                        color: p.muted,
                        size: 20),
                  ])))),
      if (!closed)
        Padding(
            padding: EdgeInsets.fromLTRB(1, 3, 1, compactTools ? 6 : 14),
            child: body),
    ]);
  }

  Widget _foldTools() => SizedBox(
      height: compactTools ? 39 : 55,
      child: Row(children: [
        Expanded(
            child: Text(tr('편집 도구'),
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.4))),
        IconButton(
            tooltip: trMaybe('모두 접기'),
            onPressed: () => setState(() => folded.addAll(panels)),
            icon: const Icon(Icons.unfold_less_rounded, size: 18)),
        IconButton(
            tooltip: trMaybe('모두 펼치기'),
            onPressed: () => setState(() => folded.clear()),
            icon: const Icon(Icons.unfold_more_rounded, size: 18))
      ]));
  Widget _settingsPanel() => _section(
        '정간 배열',
        Column(
          children: [
            TextField(
              controller: titleController,
              focusNode: titleFocus,
              decoration: InputDecoration(labelText: trMaybe('악보 제목')),
              onChanged: (value) {
                setState(() {
                  _remember();
                  score.title = value;
                });
                _queueSave();
              },
            ),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft,
                child: Text(tr('율명 글꼴'), style: Theme.of(context).textTheme.bodySmall)),
            DropdownButton<String>(
                key: const ValueKey('project-notation-font'),
                isExpanded: true,
                value: document.notationFont,
                items: [
                  for (final e in ScoreDocument.notationFonts.entries)
                    DropdownMenuItem(value: e.key, child: Text(tr(e.value),
                        overflow: TextOverflow.ellipsis))
                ],
                onChanged: (value) {
                  if (value == null || value == document.notationFont) return;
                  setState(() {
                    _remember();
                    document.notationFont = value;
                    status = '프로젝트 율명 글꼴을 변경했습니다.';
                  });
                }),
            Text(tr('설치되지 않은 글꼴은 기본 글꼴로 표시됩니다. 시김새와 전용 기호는 떠이정간체를 유지합니다.'),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: rowController,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: trMaybe('한 각의 정간 수')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: colController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: trMaybe('한 줄의 각 수')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _resizeGrid(
                  int.tryParse(rowController.text) ?? score.rows,
                  int.tryParse(colController.text) ?? score.perLine,
                ),
                child: Text(tr('배열 적용')),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                TextButton(
                  onPressed: () => _resizeGrid(score.rows + 1, score.perLine),
                  child: Text(tr('정간 추가')),
                ),
                TextButton(
                  onPressed: () => _resizeGrid(score.rows, score.perLine + 1),
                  child: Text(tr('각 추가')),
                ),
                TextButton(
                  onPressed: score.rows > 1
                      ? () => _resizeGrid(score.rows - 1, score.perLine)
                      : null,
                  child: Text(tr('정간 삭제')),
                ),
                TextButton(
                  onPressed: score.perLine > 1
                      ? () => _resizeGrid(score.rows, score.perLine - 1)
                      : null,
                  child: Text(tr('각 삭제')),
                ),
              ],
            ),
          ],
        ),
      );
  Widget _subdivisionControls() {
    final enabled = selectedPath.length < BeatNode.maxDepth;
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton(
            tooltip: trMaybe('한 옥타브 내리기 · ${DesktopKeys.device.altName} ↓'),
            onPressed: () => _octave(-1),
            icon: const Icon(Icons.keyboard_double_arrow_down)),
        IconButton(
            tooltip: trMaybe('한 옥타브 올리기 · ${DesktopKeys.device.altName} ↑'),
            onPressed: () => _octave(1),
            icon: const Icon(Icons.keyboard_double_arrow_up)),
        FilledButton.tonalIcon(
          key: const ValueKey('primary-settings'),
          onPressed: _primarySettings,
          icon: const Icon(Icons.grid_3x3, size: 18),
          label: Text(tr('소박 설정 · ${selectedRoot.parts}')),
        ),
        OutlinedButton(
          key: const ValueKey('split-2'),
          onPressed:
              enabled ? () => _changeParts(List.of(selectedPath), 2) : null,
          child: Text(tr('2등분')),
        ),
        OutlinedButton(
          key: const ValueKey('split-3'),
          onPressed:
              enabled ? () => _changeParts(List.of(selectedPath), 3) : null,
          child: Text(tr('3등분')),
        ),
        OutlinedButton(
          onPressed: selectedPath.isNotEmpty ? _selectParent : null,
          child: Text(tr('한 단계 위로')),
        ),
        OutlinedButton(
            key: const ValueKey('choose-pattern'),
            onPressed: _pattern,
            child: Text(tr('분박 모양'))),
        OutlinedButton(
            key: const ValueKey('choose-meter'),
            onPressed: _meter,
            child: Text(tr('각별 장단'))),
        OutlinedButton(
          key: const ValueKey('merge'),
          onPressed: selectedPath.isNotEmpty || !isLeaf ? _merge : null,
          child: Text(tr('합치기')),
        ),
        IconButton(
          tooltip: trMaybe('다음 소박'),
          onPressed: _nextLeaf,
          icon: const Icon(Icons.navigate_next),
        ),
      ],
    );
  }

  void _pressNote(String note) {
    if (note == '<') {
      final mark = score.breathAfter(selectedRow, selectedColumn, selectedPath, part: part);
      if (mark == null) return;
      final index = score.gapMarks.indexWhere((m) => m.intersects(mark));
      if (index >= 0) {
        setState(() { _remember(); score.gapMarks.removeAt(index); });
      } else {
        _putGap(mark);
      }
      scoreFocus.requestFocus();
      return;
    }
    if (batch) {
      customController.text += note;
      return;
    }
    _setNote(note);
    scoreFocus.requestFocus();
    if (autoAdvance) _nextLeaf();
  }

  Widget _notePalette(List<String> items, {bool signs = false}) {
    final p = context.studio;
    final columns = signs ? items.length : 4;
    final height = signs
        ? 26.0
        : compactTools
            ? 30.0
            : 40.0;
    final gap = compactTools ? 3.0 : 5.0;
    return Column(children: [
      for (int row = 0; row < items.length; row += columns) ...[
        if (row != 0) SizedBox(height: gap),
        SizedBox(
            height: height,
            child: Row(children: [
              for (int i = row; i < row + columns && i < items.length; i++) ...[
                if (i > row) SizedBox(width: signs ? 3 : gap),
                Expanded(child: Builder(builder: (ctx) {
                  final note = items[i];
                  final active = isLeaf && selectedNode.text == note;
                  final label = signs ? note : prefixes[register] + names[i];
                  return Tooltip(
                      message: trMaybe(label),
                      child: Semantics(
                          button: true,
                          selected: active,
                          label: label,
                          child: Material(
                              color: active
                                  ? p.accent
                                  : signs
                                      ? p.panel
                                      : p.keyCap,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(signs ? 6 : 10),
                                  side: identical(p, StudioPalette.somok) &&
                                          !active &&
                                          !signs
                                      ? BorderSide(color: p.divider)
                                      : BorderSide.none),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                  key: ValueKey('note-$note'),
                                  onTap: isLeaf ? () => _pressNote(note) : null,
                                  child: Center(
                                      child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(note,
                                              style: TextStyle(
                                                  height: 1.18,
                                                  fontSize: signs
                                                      ? 15
                                                      : compactTools
                                                          ? 19
                                                          : 22,
                                                  fontFamilyFallback:
                                                      const [fontName, ...notationFallback],
                                                  fontFamily: signs ? fontName : document.notationFont,
                                                  color: !isLeaf
                                                      ? p.muted
                                                      : active
                                                          ? p.contrast
                                                          : p.ink))))))));
                }))
              ]
            ]))
      ]
    ]);
  }

  Widget _noteTools() {
    final p = context.studio;
    return _section(
        '음정',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!isLeaf)
            Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(tr('율명을 입력하려면 하위 소박을 선택하세요.'))),
          Material(
              color: p.keyCap,
              borderRadius: BorderRadius.circular(9),
              clipBehavior: Clip.antiAlias,
              child: Row(children: [
                for (int i = 0; i < registerNames.length; i++)
                  Expanded(
                      child: Semantics(
                          selected: register == i,
                          button: true,
                          child: Material(
                              color: register == i ? p.accent : p.keyCap,
                              borderRadius: BorderRadius.circular(8),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                  key: ValueKey('register-$i'),
                                  onTap: () => setState(() => register = i),
                                  child: SizedBox(
                                      height: compactTools ? 29 : 34,
                                      child: Center(
                                          child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(tr(registerNames[i]),
                                                  style: TextStyle(
                                                      color: register == i
                                                          ? p.contrast
                                                          : p.ink,
                                                      fontWeight: register == i
                                                          ? FontWeight.bold
                                                          : FontWeight.w500,
                                                      fontSize: 13)))))))))
              ])),
          SizedBox(height: compactTools ? 6 : 12),
          _notePalette(registers[register]),
          SizedBox(height: compactTools ? 2 : 6),
          _notePalette(basicSymbols, signs: true),
          Row(children: [
            IconButton(
                tooltip: trMaybe('여러 음 모아 입력'),
                isSelected: batch,
                icon: const Icon(Icons.queue_music_rounded, size: 19),
                selectedIcon:
                    Icon(Icons.queue_music_rounded, color: p.accent, size: 19),
                style: IconButton.styleFrom(
                    backgroundColor: batch ? p.tint : null),
                onPressed: () => setState(() {
                      batch = !batch;
                      if (batch) {
                        customController.clear();
                      } else {
                        _syncInput();
                      }
                    })),
            IconButton(
                tooltip: trMaybe('입력 후 다음 칸으로 이동'),
                isSelected: autoAdvance,
                style: IconButton.styleFrom(
                    backgroundColor: autoAdvance ? p.tint : null),
                icon: const Icon(Icons.keyboard_tab_rounded, size: 18),
                selectedIcon:
                    Icon(Icons.keyboard_tab_rounded, size: 18, color: p.accent),
                onPressed: batch
                    ? null
                    : () => setState(() => autoAdvance = !autoAdvance)),
            Expanded(
                child: TextButton(
                    onPressed:
                        isLeaf ? () => _setNote(customController.text) : null,
                    style: TextButton.styleFrom(
                        minimumSize: const Size(46, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 4)),
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(tr(batch ? '모아 입력' : '율명 적용'),
                            style: const TextStyle(fontSize: 12))))),
            IconButton(
                tooltip: trMaybe('율명만 지우기'),
                onPressed: isLeaf ? () => _setNote('') : null,
                icon: const Icon(Icons.backspace_outlined, size: 17)),
            IconButton(
                tooltip: trMaybe('소박 전체 지우기'),
                onPressed: isLeaf ? _clearLeaf : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 19)),
          ])
        ]));
  }

  bool _isSigimsae(LibrarySymbol s) =>
      s.category.contains('시김새') ||
      s.category == '음고 표현' ||
      s.category == '표현·관악 주법';
  int _sectionOf(LibrarySymbol symbol) => symbol.category == '장단'
      ? 2
      : _isSigimsae(symbol)
          ? 0
          : 1;
  int _markSection(Ornament mark) {
    for (final s in librarySymbols) {
      if (s.id == mark.id) return _sectionOf(s);
    }
    return mark.id == 'custom-expression' ? 1 : 0;
  }

  Widget _ornamentTools(int section) {
    final rhythm = section == 2;
    final gap = _usesGap(section);
    final pool = section == 0
        ? [
            ...quickMarks,
            ...librarySymbols
                .where((s) => _sectionOf(s) == 0 && !quickIds.contains(s.id))
          ]
        : librarySymbols.where((s) => _sectionOf(s) == section).toList();
    final categories = rhythm
        ? ['장구 고법', '기타 장단', '전체']
        : ['전체', ...pool.map((s) => s.category).toSet()];
    final symbolCategory = filters[section],
        ornamentPlacement = placements[section];
    final controller =
        [searchController, expressionSearch, rhythmSearch][section];
    final query = controller.text.trim().toLowerCase();
    final candidates = pool.where((s) {
      final confirmed = s.labelStatus.contains('확인');
      return (symbolCategory == '전체' ||
              (rhythm
                  ? ((symbolCategory == '장구 고법') == confirmed)
                  : s.category == symbolCategory)) &&
          '${s.name} ${s.code} ${tr(s.category)} ${s.category} ${s.id == 'tteoi_e0c0' || s.id == 'tteoi_e0c1' ? '요성 떨기 vibrato' : ''}'
              .toLowerCase()
              .replaceAll(' ', '')
              .contains(query.replaceAll(' ', ''));
    }).toList();
    final indices = [
      if (isLeaf)
        for (int i = 0; i < selectedNode.ornaments.length; i++)
          if (_markSection(selectedNode.ornaments[i]) == section ||
              (section == 0 && quickIds.contains(selectedNode.ornaments[i].id)))
            i
    ];
    return _section(
      ['시김새', '악상기호', '장단'][section],
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!rhythm)
            _gapMode(section)
          else
            Text(
                tr(rhythm
                    ? '자동으로 빈칸에는 장구 기호를 넣고, 음이 있으면 오른쪽에 붙입니다.'
                    : '선택한 음 옆에 기호를 추가합니다.'),
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 10),
          if (!gap)
            DropdownButtonFormField<String>(
              key: ValueKey('attach-$section'),
              initialValue: ornamentPlacement,
              isExpanded: true,
              decoration: InputDecoration(labelText: trMaybe('삽입 위치')),
              items: [
                '자동',
                '왼쪽',
                '오른쪽',
              ]
                  .map((x) => DropdownMenuItem(value: x, child: Text(tr(x))))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => placements[section] = v);
              },
            ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey('kind-$section'),
            initialValue: symbolCategory,
            isExpanded: true,
            decoration: InputDecoration(labelText: trMaybe('기호 분류')),
            items: categories
                .map(
                  (x) => DropdownMenuItem(
                    value: x,
                    child: Text(tr(x), overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => filters[section] = v);
            },
          ),
          const SizedBox(height: 8),
          TextField(
            key: ValueKey([
              'ornament-search',
              'expression-search',
              'rhythm-search'
            ][section]),
            controller: controller,
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search, size: 18),
              hintText: trMaybe(
                  ['니레, 니나, 요성…', '셈여림, 시가, 주법…', '덩, 쿵, 덕, 기덕…'][section]),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          if (libraryError != null)
            Text(tr(libraryError!))
          else if (librarySymbols.isEmpty)
            const LinearProgressIndicator()
          else if (candidates.isEmpty)
            Text(tr('일치하는 기호가 없습니다.'))
          else
            SizedBox(
              height: 230,
              child: GridView.builder(
                key: PageStorageKey((section, query, symbolCategory, gap)),
                primary: false,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisExtent: 74,
                  crossAxisSpacing: 5,
                  mainAxisSpacing: 5,
                ),
                itemCount: candidates.length,
                itemBuilder: (ctx, i) {
                  final s = candidates[i];
                  return Tooltip(
                    message: '${s.name} · ${s.code} · ${s.labelStatus}',
                    child: OutlinedButton(
                      key: ValueKey('symbol-${s.id}'),
                      onPressed: gap ||
                              isLeaf &&
                                  selectedNode.ornaments.length <
                                      BeatNode.maxOrnaments
                          ? () => _addOrnament(s, section)
                          : null,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: gap && pendingGap?.id == s.id
                            ? ctx.studio.tint
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            s.text,
                            style: const TextStyle(
                              fontFamilyFallback: notationFallback,
                              fontFamily: fontName,
                              fontSize: 26,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(s.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (!rhythm)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: gap ||
                        isLeaf &&
                            selectedNode.ornaments.length <
                                BeatNode.maxOrnaments
                    ? () => _customOrnament(section)
                    : null,
                icon: const Icon(Icons.add, size: 16),
                label: Text(tr('기호 직접 입력')),
              ),
            ),
          if (!gap && indices.isNotEmpty) ...[
            const Divider(),
            Text(tr('추가한 기호'), style: TextStyle(fontWeight: FontWeight.w700)),
            for (final i in indices) _markEditor(i, selectedNode.ornaments[i]),
          ],
        ],
      ),
    );
  }

  bool resizingOrnament = false;
  Widget _markEditor(int index, Ornament mark) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  mark.text,
                  style: const TextStyle(
                      fontFamilyFallback: notationFallback,
                      fontFamily: fontName,
                      fontSize: 22),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child:
                        Text(tr(mark.name), overflow: TextOverflow.ellipsis)),
                IconButton(
                  tooltip: trMaybe('${mark.name} 삭제'),
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => _removeMark(index),
                ),
              ],
            ),
            Row(
              children: [
                SegmentedButton<OrnamentSide>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                        value: OrnamentSide.left, label: Text(tr('좌'))),
                    ButtonSegment(
                        value: OrnamentSide.right, label: Text(tr('우'))),
                  ],
                  selected: {mark.side},
                  onSelectionChanged: (values) =>
                      _changeMark(index, mark.copyWith(side: values.first)),
                ),
                Expanded(
                  child: Slider(
                    min: Ornament.minScale,
                    max: Ornament.maxScale,
                    divisions: 44,
                    value: mark.scale,
                    label: '${(mark.scale * 100).round()}%',
                    onChangeStart: (_) {
                      resizingOrnament = true;
                      undoStack.add(_snapshot(false));
                      if (undoStack.length > 60) undoStack.removeAt(0);
                      redoStack.clear();
                    },
                    onChanged: (v) => _changeMark(index,
                        mark.copyWith(scale: v), record: !resizingOrnament),
                    onChangeEnd: (_) {
                      resizingOrnament = false;
                      _queueSave();
                    },
                  ),
                ),
                SizedBox(width: 42, child: Text(
                    '${(mark.scale * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 12))),
              ],
            ),
          ],
        ),
      );
  Widget _selectionTools() => _section(
        '정간 설정',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('${tr(placeLabel)}  |  ${selectedDuration}박'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 4, children: [
              for (int d = 0; d <= selectedPath.length; d++)
                ChoiceChip(
                    label: Text(tr(d == 0
                        ? '정간 전체'
                        : d == selectedPath.length && isLeaf
                            ? '선택한 음'
                            : d == 1
                                ? '소박'
                                : '세부박 $d')),
                    selected: d == selectedPath.length,
                    onSelected: (_) => _select(selectedRow, selectedColumn,
                        selectedPath.take(d).toList()))
            ]),
            _subdivisionControls(),
            if (selectedPath.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  tr('선택한 소박  ${selectedPath.map((v) => v + 1).join(" · ")}'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      );
  Widget _editorTools({bool includeSelection = true}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (includeSelection) _selectionTools(),
          _noteTools(),
          _ornamentTools(2),
          _ornamentTools(0),
          _ornamentTools(1),
          _settingsPanel(),
        ],
      );

  Widget _noteGlyph(BeatNode note, [String? preview, int depth = 0]) {
    final glyphSize = noteGlyphPointSize(depth);
    final left = note.ornaments.where((m) => m.side == OrnamentSide.left);
    final right = note.ornaments.where((m) => m.side == OrnamentSide.right);
    TextSpan markSpan(Ornament m) => TextSpan(
          text: m.text,
          style: TextStyle(
              fontFamilyFallback: notationFallback,
              fontFamily: fontName,
              fontSize: glyphSize * m.scale * 1.3,
              height: 1),
        );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: depth >= 2 ? .75 : 3,
            vertical: depth >= 2 ? .25 : 1),
        child: GlyphInk(
          TextSpan(
            style: TextStyle(
              fontFamilyFallback: notationFallback,
              fontFamily: fontName,
              fontSize: glyphSize,
              fontWeight: FontWeight.w400,
              height: 1.12,
              color: const Color(0xFF181818),
            ),
            children: [
              ...left.map(markSpan),
              TextSpan(
                  text: preview ?? note.text,
                  style: TextStyle(
                      fontFamily: (preview ?? note.text).runes.any(
                          (r) => r >= 0xe000 && r <= 0xf8ff)
                          ? fontName : document.notationFont,
                      fontFamilyFallback: const [fontName, ...notationFallback],
                      color: preview == null ? null : sheetAccent)),
              ...right.map(markSpan),
            ],
          ),
          [
            ...left.map((_) => .012),
            depth == 0 ? .012 : 0,
            ...right.map((_) => .012),
          ],
        ),
      ),
    );
  }

  Alignment _subbeatAlignment(int index, int count, int parentDepth) {
    if (parentDepth == 0 || (count != 2 && count != 3)) {
      return Alignment.center;
    }
    final inward = index == 0 ? .35 : index == count - 1 ? -.35 : 0.0;
    return parentDepth.isEven ? Alignment(0, inward) : Alignment(inward, 0);
  }

  Widget _renderBeat(
    BeatNode node,
    int row,
    int column,
    List<int> path,
    int depth, [Alignment glyphAlignment = Alignment.center]
  ) {
    final selected = selectedRow == row &&
        selectedColumn == column &&
        _same(selectedPath, path);
    if (node.isLeaf) {
      return Semantics(
        label: tr(
            '정간 ${column + 1}열 ${row + 1}행, ${notesGrid[row][column].durationAt(path)}박, ${node.text}'),
        button: true,
        selected: selected,
        child: GestureDetector(
          key: ValueKey('cell-$row-$column-${path.join(".")}'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (isLeaf &&
                customController.text != selectedNode.text &&
                customController.text.trim().isNotEmpty) {
              final draft = customController.text;
              final notes = parseNotes(draft);
              if (notes?.length == 4) {
                _setNote(draft);
                return;
              }
              final before = selectedNode;
              _setNote(draft);
              if (notes != null && notes.length > 1 && before.isLeaf) return;
              if (selectedRow == row &&
                  selectedColumn == column &&
                  _same(path, selectedPath.take(path.length).toList()) &&
                  !before.isLeaf) {
                _typeHere();
                return;
              }
            }
            _select(row, column, path);
            if (direct) _typeHere();
          },
          onLongPress: () {
            _select(row, column, path);
            _editSelected();
          },
          child: Container(
            color: selected ? context.studio.selection : Colors.transparent,
            alignment: glyphAlignment,
            child: selected
                ? ValueListenableBuilder<TextEditingValue>(
                    valueListenable: customController,
                    builder: (_, v, __) {
                      final text = v.text == node.text
                          ? null
                          : parseNotes(v.text)?.join(' ') ?? v.text;
                      return _noteGlyph(node, text, depth);
                    })
                : node.hasContent
                    ? _noteGlyph(node, null, depth)
                    : const SizedBox.expand(),
          ),
        ),
      );
    }
    final dividerColor =
        showSubdivisionLines ? const Color(0xffbdb6af) : Colors.transparent;
    return Container(
      foregroundDecoration: selected
          ? BoxDecoration(
              border: Border.all(color: sheetAccent, width: 2),
            )
          : null,
      child: Flex(
        direction: depth.isEven ? Axis.vertical : Axis.horizontal,
        children: List.generate(
          node.children.length,
          (i) => Expanded(
            child: Container(
              foregroundDecoration: BoxDecoration(
                border: Border(
                  top: depth.isEven && i > 0
                      ? BorderSide(color: dividerColor, width: .75)
                      : BorderSide.none,
                  left: !depth.isEven && i > 0
                      ? BorderSide(color: dividerColor, width: .75)
                      : BorderSide.none,
                ),
              ),
              child: _renderBeat(
                  node.children[i],
                  row,
                  column,
                  [
                    ...path,
                    i,
                  ],
                  depth + 1, _subbeatAlignment(i, node.children.length, depth)),
            ),
          ),
        ),
      ),
    );
  }

  bool lockText = false, moving = false;
  bool showTextGuides = true, snapText = true;
  Placement? placement;
  Rect? rawDrag;
  Future<void> _editDrum(int track, int beat) async {
    final next =
        await editRhythm(context, score.style.rhythms[track], score.rows, beat);
    if (next != null && mounted)
      setState(() {
        _remember();
        score.style.rhythms[track] = next;
        status = '첫 각에 장단 기호를 입력했습니다.';
      });
  }

  Future<void> _editSong() async {
    final draft = CaptionBox.read(score.style.songBox!.toJson());
    final result =
        await editCaption(context, draft, creating: false, song: true);
    if (result != null && mounted)
      setState(() {
        _remember();
        if (result == 'delete') {
          score.style.toggleTitle(false, score.title);
          if (!score.fitsGaps(score.style)) score.style.leading = .6;
          score.style.songBox = null;
        } else {
          score.style.songBox = draft;
        }
      });
  }

  Widget passiveNote(BeatNode n, [int depth = 0, Alignment glyphAlignment = Alignment.center]) => n.isLeaf
      ? Align(alignment: glyphAlignment, child: n.hasContent ? _noteGlyph(n, null, depth) : null)
      : Flex(
          direction: depth.isEven ? Axis.vertical : Axis.horizontal,
          children: [
              for (int i = 0; i < n.children.length; i++)
                Expanded(child: passiveNote(n.children[i], depth + 1,
                    _subbeatAlignment(i, n.children.length, depth)))
            ]);
  Widget activeNote(int r, int c) => Container(
      key: r == selectedRow && c == selectedColumn ? activeCell : null,
      foregroundDecoration: r == selectedRow && c == selectedColumn
          ? BoxDecoration(border: Border.all(color: sheetAccent, width: 1.8))
          : null,
      child: _renderBeat(notesGrid[r][c], r, c, [], 0));
  Widget _scorePaper() => ScoreSheet(
      editTitle: moving || lockText ? null : _editSong,
      editRhythm: moving ? null : _editDrum,
      gapTools: moving
          ? null
          : GapTools(
              pending: pendingGap,
              part: part,
              choose: (slot) => _gapDialog(slot.lane, slot.row, null, slot),
              place: _putGap,
              edit: (index) {
                final m = score.gapMarks[index];
                _gapDialog(m.lane, m.row, index);
              },
              move: (index, next) => _putGap(next, replace: index)),
      lockText: lockText,
      ruleStart: () {
        undoStack.add(_snapshot(false));
        if (undoStack.length > 60) undoStack.removeAt(0);
        redoStack.clear();
      },
      ruleChange: (v) => setState(() => score.style.rulePosition = v),
      ruleEnd: _queueSave,
      moving: moving,
      placement: showTextGuides ? placement : null,
      score: score,
      paper: paper,
      number: pageIndex + 1,
      partCell: (r, c, k) => k == part
          ? activeNote(r, c)
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              key: ValueKey('pick-part-$k-$r-$c'),
              onTap: () => pickPart(k, r, c),
              child: passiveNote(score.layer(k)[r][c])),
      cell: activeNote,
      insert: moving || lockText || pendingGap != null
          ? null
          : (x, y, w, h, vertical) => _caption(
              null,
              CaptionBox('', x, y, w.clamp(.01, 1).toDouble(),
                  h.clamp(.01, 1).toDouble(), size: 11, vertical: vertical)),
      edit: moving
          ? null
          : (i) => _caption(i, CaptionBox.read(score.style.boxes[i].toJson())),
      startDrag: (i) {
        final b = score.style.boxes[i];
        rawDrag = isTallTitle(b)
            ? textBounds(b, Size(paper.contentWidth, paper.contentHeight - 20),
                shrinkOnly: true)
            : Rect.fromLTWH(b.x, b.y, b.w, b.h);
        undoStack.add(_snapshot(false));
        if (undoStack.length > 60) undoStack.removeAt(0);
        redoStack.clear();
      },
      move: (i, d) => setState(() {
            final b = score.style.boxes[i];
            if (rawDrag == null) return;
            rawDrag = rawDrag!.shift(d);
            final result = alignFrame(score, i, rawDrag!,
                Size(paper.contentWidth, paper.contentHeight - 20),
                snap: !moving &&
                    snapText &&
                    !HardwareKeyboard.instance.isAltPressed);
            placement = result;
            b.w = result.rect.width;
            b.h = result.rect.height;
            b.x = result.rect.left;
            b.y = result.rect.top;
          }),
      endDrag: () {
        if (rawDrag == null || !mounted) return;
        setState(() {
          placement = null;
          rawDrag = null;
        });
        _queueSave();
      });

  Future<void> _guideSettings() async {
    await showDialog<void>(
        context: context,
        builder: (ctx) => DraftBuilder(
            snapshot: () {
              final old0 = showTextGuides;
              final old1 = snapText;
              return () {
                showTextGuides = old0;
                snapText = old1;
              };
            },
            builder: (ctx, refresh) => AlertDialog(
                    title: const UiLabel('텍스트 정렬'),
                    scrollable: true,
                    content: SizedBox(
                        width: 350,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          SwitchListTile(
                              title: Text(tr('보조선 표시')),
                              value: showTextGuides,
                              onChanged: (v) =>
                                  refresh(() => showTextGuides = v)),
                          SwitchListTile(
                              title: Text(tr('자동 맞춤')),
                              value: snapText,
                              onChanged: (v) => refresh(() => snapText = v)),
                          Text(tr(
                              '텍스트를 끌면 정간선, 행간의 중심, 다른 문구의 가장자리와 중심에 맞춰집니다. ${DesktopKeys.device.altName} 키를 누른 채 끌면 자유롭게 옮길 수 있습니다.')),
                        ])),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const UiLabel('닫기'))
                    ])));
  }

  Future<void> _caption(int? index, CaptionBox b) async {
    final action = await editCaption(context, b, creating: index == null);
    if (action == null || !mounted) return;
    setState(() {
      _remember();
      b.x = b.x.clamp(0.0, 1 - b.w).toDouble();
      b.y = b.y.clamp(0.0, 1 - b.h).toDouble();
      final boxes = score.style.boxes;
      if (index == null) {
        boxes.add(b);
      } else if (action == 'delete') {
        score.style.removeCaption(index);
      } else {
        score.style.editBox(index, b, action);
      }
    });
  }

  void _wheel(PointerSignalEvent signal) {
    if (signal is! PointerScrollEvent ||
        signal.scrollDelta.dy == 0 ||
        !DesktopKeys.primary(HardwareKeyboard.instance)) return;
    GestureBinding.instance.pointerSignalResolver.register(signal, (_) {
      if (!mounted) return;
      setState(() => zoom =
          (zoom - signal.scrollDelta.dy.sign * .1).clamp(.5, 1.5).toDouble());
    });
  }

  Widget _scoreView() => LayoutBuilder(builder: (context, c) {
        final gutter = c.maxWidth < 700 ? 14.0 : 24.0;
        final inner = c.maxWidth - 2 * gutter;
        final scale = inner / paper.width * zoom;
        return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(gutter),
            child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: inner),
                child: Center(
                    child: Container(
                        width: paper.width * scale,
                        height: paper.height * scale,
                        decoration: const BoxDecoration(boxShadow: [
                          BoxShadow(
                              color: Color(0x1a000000),
                              blurRadius: 13,
                              offset: Offset(0, 4)),
                          BoxShadow(color: Color(0x11000000), blurRadius: 2)
                        ]),
                        child: FittedBox(
                            fit: BoxFit.fill,
                            child: Listener(
                                key: const ValueKey("wheel-zoom"),
                                behavior: HitTestBehavior.opaque,
                                onPointerSignal: _wheel,
                                child: _scorePaper()))))));
      });

  Widget _footer() => LayoutBuilder(builder: (context, c) {
        final p = context.studio;
        final tiny = c.maxWidth < (language.value == 0 ? 610 : 850),
            small = c.maxWidth < (language.value == 0 ? 760 : 980);
        final failed = saveStatus.startsWith('저장 실패');
        final pages = Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
              tooltip: trMaybe('이전 페이지'),
              onPressed:
                  pageIndex > 0 ? () => _switchPage(pageIndex - 1) : null,
              icon: const Icon(Icons.chevron_left)),
          Text(tr('${pageIndex + 1} / ${document.pages.length} 페이지'),
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          IconButton(
              tooltip: trMaybe('다음 페이지'),
              onPressed: pageIndex + 1 < document.pages.length
                  ? () => _switchPage(pageIndex + 1)
                  : null,
              icon: const Icon(Icons.chevron_right)),
        ]);
        return Material(
            color: p.panel,
            shape: Border(top: BorderSide(color: p.divider, width: .8)),
            child: SafeArea(
                top: false,
                child: SizedBox(
                    height: 46,
                    child: Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: tiny ? 3 : 14),
                        child: Row(children: [
                          if (!tiny)
                            Expanded(
                                child: Row(children: [
                              Tooltip(
                                  message: '${tr(saveStatus)} · ${tr(status)}',
                                  child: TextButton.icon(
                                      onPressed: _saveNow,
                                      style: TextButton.styleFrom(
                                          foregroundColor: failed
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .error
                                              : p.ink),
                                      icon: Icon(
                                          failed
                                              ? Icons.error_outline
                                              : saveStatus == '저장 중…'
                                                  ? Icons.more_horiz
                                                  : Icons.check_rounded,
                                          size: 17),
                                      label: Text(
                                          tr(failed
                                              ? '저장 재시도'
                                              : saveStatus == '저장 중…'
                                                  ? saveStatus
                                                  : '저장됨'),
                                          style:
                                              const TextStyle(fontSize: 13)))),
                              if (c.maxWidth >= 1040)
                                Expanded(
                                    child: Padding(
                                        padding: const EdgeInsets.only(
                                            left: 8, right: 12),
                                        child: Text(tr(status),
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis))),
                            ])),
                          if (!tiny)
                            IconButton(
                                tooltip: trMaybe('현재 페이지 삭제'),
                                onPressed: document.pages.length > 1
                                    ? _deletePage
                                    : null,
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 17)),
                          pages,
                          if (!tiny)
                            IconButton(
                                key: const ValueKey('add-page'),
                                tooltip: trMaybe('페이지 추가'),
                                onPressed: document.pages.length < 100
                                    ? _addPage
                                    : null,
                                icon: const Icon(Icons.add_rounded, size: 19)),
                          Expanded(
                              child: Align(
                                  alignment: Alignment.centerRight,
                                  child: SizedBox(
                                      width: small ? 185 : 250,
                                      child: _viewTools()))),
                        ])))));
      });

  Widget _pageTools() => LayoutBuilder(builder: (context, c) {
        final p = context.studio;
        final short = c.maxWidth < (language.value == 0 ? 735 : 980);
        final tools = Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
              tooltip: trMaybe('악보 구성 · 행간과 여백'),
              onPressed: () => _design(section: "행간과 여백"),
              icon: const Icon(Icons.table_rows_outlined)),
          IconButton(
              tooltip: trMaybe('용지 설정 · ${paper.label}'),
              onPressed: _paperSettings,
              icon: const Icon(Icons.description_outlined)),
          IconButton(
              key: const ValueKey('toggle-number'),
              tooltip: trMaybe('페이지 번호'),
              isSelected: score.style.showNumber,
              selectedIcon: Icon(Icons.pin, color: p.accent),
              icon: const Icon(Icons.pin_outlined),
              onPressed: () => setState(() {
                    _remember();
                    score.style.showNumber = !score.style.showNumber;
                  })),
          const SizedBox(height: 18, child: VerticalDivider(width: 14)),
          if (!short)
            TextButton.icon(
                onPressed: _toggleMove,
                icon: const Icon(Icons.open_with_rounded, size: 16),
                label: const UiLabel('텍스트 이동'),
                style: TextButton.styleFrom(
                    backgroundColor: moving ? p.tint : null,
                    foregroundColor: moving ? p.accent : p.ink))
          else
            IconButton(
                tooltip: tr('텍스트 이동'),
                style: IconButton.styleFrom(
                    backgroundColor: moving ? p.tint : null),
                onPressed: _toggleMove,
                icon: const Icon(Icons.open_with_rounded, size: 18)),
          IconButton(
              tooltip: tr('텍스트 잠금'),
              icon: Icon(
                  lockText ? Icons.lock_outline : Icons.lock_open_rounded,
                  size: 18),
              onPressed: () => setState(() {
                    lockText = !lockText;
                    if (lockText) moving = false;
                  })),
          IconButton(
              tooltip: tr('텍스트 정렬'),
              icon: const Icon(Icons.grid_4x4, size: 18),
              onPressed: _guideSettings),
          IconButton(
              tooltip: trMaybe(showSubdivisionLines ? '분박선 숨기기' : '분박선 표시'),
              onPressed: () =>
                  setState(() => showSubdivisionLines = !showSubdivisionLines),
              icon: Icon(showSubdivisionLines ? Icons.grid_on : Icons.grid_off,
                  size: 18)),
        ]);
        return Material(
            color: p.panel,
            shape: Border(bottom: BorderSide(color: p.divider, width: .8)),
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: c.maxWidth < (language.value == 0 ? 510 : 810)
                    ? Column(children: [
                        _entry(),
                        SingleChildScrollView(
                            scrollDirection: Axis.horizontal, child: tools)
                      ])
                    : Row(children: [
                        Expanded(
                            child: Align(
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 470),
                                    child: _entry()))),
                        tools
                      ])));
      });

  void _toggleMove() => setState(() {
        pendingGap = null;
        moving = !moving;
        if (moving) lockText = false;
      });

  bool direct = true;
  Widget _entry() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(children: [
        FilterChip(
            label: Text(tr('바로 입력')),
            selected: direct,
            onSelected: (v) {
              setState(() => direct = v);
              if (v) {
                _typeHere();
              } else {
                scoreFocus.requestFocus();
              }
            }),
        const SizedBox(width: 10),
        Expanded(
            child: TextField(
                key: const ValueKey('pitch-input'),
                focusNode: pitchFocus,
                controller: customController,
                onChanged: (_) => draftRedo = null,
                enabled: isLeaf,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                    isDense: true,
                    labelText:
                        trMaybe('${tr(placeLabel)} · ${selectedDuration}박'),
                    hintText: trMaybe('황종 또는 황 태 중'),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 12),
                    suffixIconConstraints:
                        const BoxConstraints(minHeight: 32, minWidth: 34),
                    suffixIcon: IconButton(
                        tooltip: trMaybe('확정하고 다음 음으로'),
                        icon: const Icon(Icons.keyboard_return),
                        onPressed: isLeaf
                            ? () => _submitPitch(customController.text)
                            : null)),
                onEditingComplete: () {},
                onSubmitted: _submitPitch)),
      ]));
  KeyEventResult _pitchKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent ||
        customController.value.composing.isValid ||
        !isLeaf ||
        ModalRoute.of(context)?.isCurrent != true)
      return KeyEventResult.ignored;
    if (_octaveKey(e)) return KeyEventResult.handled;
    final k = e.logicalKey;
    final keys = HardwareKeyboard.instance;
    if (keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed)
      return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.escape) {
      _syncInput();
      scoreFocus.requestFocus();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      if (e is KeyDownEvent)
        _submitPitch(customController.text, back: keys.isShiftPressed);
      return KeyEventResult.handled;
    }
    if (customController.text != selectedNode.text) {
      if (k == LogicalKeyboardKey.arrowDown ||
          k == LogicalKeyboardKey.arrowUp) {
        if (e is KeyDownEvent)
          _submitPitch(customController.text,
              back: k == LogicalKeyboardKey.arrowUp);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.arrowUp) {
      _step(k == LogicalKeyboardKey.arrowDown ? 1 : -1);
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight) {
      _side(k == LogicalKeyboardKey.arrowLeft ? 1 : -1);
    } else if (k == LogicalKeyboardKey.space) {
      _setNote('－');
      _nextLeaf();
    } else if (_rhythmDigit(k) != null) {
      _rhythmShortcut(e);
    } else {
      return KeyEventResult.ignored;
    }
    _typeHere();
    return KeyEventResult.handled;
  }

  Widget _viewTools() => Row(children: [
        Text(tr('크기'), style: TextStyle(fontSize: 13)),
        Expanded(
            child: Slider(
                min: .5,
                max: 1.5,
                divisions: 10,
                value: zoom,
                label: '${(zoom * 100).round()}%',
                onChanged: (v) => setState(() => zoom = v))),
        InkWell(
            onTap: () => setState(() => zoom = 1),
            child: Tooltip(
                message: trMaybe('100%로 재설정'),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('${(zoom * 100).round()}%',
                        style: const TextStyle(fontSize: 13))))),
      ]);

  Widget _moreMenu(double w) => PopupMenuButton<String>(
      tooltip: trMaybe('더 보기'),
      icon: const Icon(Icons.more_horiz),
      onSelected: (item) {
        switch (item) {
          case 'ensemble':
            configureParts();
            break;
          case 'export':
            _export();
            break;
          case 'copy':
            _copyScore();
            break;
          case 'paste':
            _pasteScore();
            break;
          case 'save':
            _saveNow();
            break;
          case 'add':
            _addPage();
            break;
          case 'delete':
            _deletePage();
            break;
          case 'help':
            openHelp(context);
            break;
          case 'design':
            _design();
            break;
          case 'text':
            _caption(null, score.style.newCaption(''));
            break;
          case 'undo':
            _undo();
            break;
          case 'redo':
            _redo();
            break;
        }
      },
      itemBuilder: (_) => [
            if (w < 540) ...[
              PopupMenuItem(
                  value: 'undo',
                  enabled: undoStack.isNotEmpty,
                  child: const UiLabel('실행 취소')),
              PopupMenuItem(
                  value: 'redo',
                  enabled: redoStack.isNotEmpty,
                  child: const UiLabel('다시 실행')),
              const PopupMenuItem(value: 'design', child: UiLabel('악보 구성')),
              const PopupMenuItem(value: 'text', child: UiLabel('텍스트 입력')),
            ],
            if (w < 610) ...[
              PopupMenuItem(
                  key: const ValueKey('add-page'),
                  value: 'add',
                  enabled: document.pages.length < 100,
                  child: const UiLabel('페이지 추가')),
              PopupMenuItem(
                  value: 'delete',
                  enabled: document.pages.length > 1,
                  child: const UiLabel('현재 페이지 삭제')),
            ],
            PopupMenuItem(value: 'ensemble', child: Text(tr('악보 형식 · 총보'))),
            const PopupMenuItem(value: 'export', child: UiLabel('내보내기')),
            PopupMenuItem(
                value: 'save',
                child: Text(tr('문서 저장     ${DesktopKeys.device.chord("S")}'))),
            PopupMenuItem(value: 'copy', child: Text(tr('페이지 데이터 복사 (JSON)'))),
            PopupMenuItem(
                value: 'paste', child: Text(tr('페이지 데이터 불러오기 (JSON)'))),
            const PopupMenuDivider(),
            PopupMenuItem(
                value: 'help',
                child: Text(tr('도움말     ${DesktopKeys.device.chord("/")}'))),
          ]);

  PreferredSizeWidget _toolbar() {
    final w = MediaQuery.sizeOf(context).width;
    final p = context.studio;
    final style = TextButton.styleFrom(
        foregroundColor: p.ink,
        padding: const EdgeInsets.symmetric(horizontal: 9));
    return AppBar(
        titleSpacing: 0,
        leadingWidth: 44,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context) ? const BackButton() : null,
        title: Row(children: [
          IconButton(
              key: const ValueKey('toggle-toolbox'),
              tooltip: trMaybe(hideTools ? '편집 도구 펼치기' : '편집 도구 접기'),
              onPressed: toggleTools,
              icon: Icon(hideTools
                  ? Icons.view_sidebar_outlined
                  : Icons.view_sidebar_rounded)),
          if (w >= 765) ...[
            const SizedBox(width: 9),
            const StudioMark(size: 32)
          ],
          const SizedBox(width: 6),
          Expanded(
              child: Tooltip(
                  message: trMaybe('악보 편집'),
                  child: Text(score.title.isEmpty ? tr('제목 없음') : score.title,
                      key: const ValueKey('score-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis))),
        ]),
        actions: [
          if (w >= 1050)
            IconButton(
                key: const ValueKey("ensemble"),
                tooltip: trMaybe("악보 형식 · 총보"),
                onPressed: configureParts,
                icon: const Icon(Icons.library_music_outlined)),
          if (w >= 990)
            IconButton(
                tooltip: tr('내보내기'),
                key: const ValueKey('export'),
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: _export),
          IconButton(
              key: const ValueKey('music'),
              tooltip: trMaybe('듣기 · 황종 조율'),
              onPressed: _music,
              icon: const Icon(Icons.play_circle_fill_rounded)),
          if (w >= 540) ...[
            IconButton(
                tooltip: tr('실행 취소'),
                onPressed: undoStack.isEmpty ? null : _undo,
                icon: const Icon(Icons.undo_rounded)),
            IconButton(
                tooltip: tr('다시 실행'),
                onPressed: redoStack.isEmpty ? null : _redo,
                icon: const Icon(Icons.redo_rounded)),
            if (w >= 765)
              const SizedBox(height: 19, child: VerticalDivider(width: 22)),
            if (w >= 765 && (language.value == 0 || w >= 1300))
              TextButton.icon(
                  onPressed: _design,
                  style: style,
                  icon: const Icon(Icons.space_dashboard_outlined, size: 18),
                  label: const UiLabel('악보 구성'))
            else
              IconButton(
                  tooltip: trMaybe('악보 구성'),
                  onPressed: _design,
                  icon: const Icon(Icons.space_dashboard_outlined)),
            if (w >= 960 && (language.value == 0 || w >= 1300))
              TextButton.icon(
                  style: style,
                  onPressed: () => _caption(null, score.style.newCaption('')),
                  icon: const Icon(Icons.title_rounded, size: 19),
                  label: const UiLabel('텍스트 입력'))
            else
              IconButton(
                  tooltip: tr('텍스트 입력'),
                  onPressed: () => _caption(null, score.style.newCaption('')),
                  icon: const Icon(Icons.title_rounded)),
          ],
          if (w >= 765 && (language.value == 0 || w >= 1300))
            TextButton.icon(
                style: style,
                onPressed: previewPages,
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const UiLabel('인쇄 미리보기'))
          else
            IconButton(
                tooltip: tr('인쇄 미리보기'),
                onPressed: previewPages,
                icon: const Icon(Icons.print_outlined)),
          _moreMenu(w),
          const HelpButton(),
          if (w >= 1150) const LanguageButton(),
          const AppearanceButton(),
          const SizedBox(width: 10)
        ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) leave();
      },
      child: AbsorbPointer(
          absorbing: leaving,
          child: Focus(
              focusNode: scoreFocus,
              autofocus: true,
              onKeyEvent: _keys,
              child: Scaffold(
                  appBar: _toolbar(),
                  bottomNavigationBar: _footer(),
                  body: LayoutBuilder(builder: (context, c) {
                    final p = context.studio;
                    final wide = c.maxWidth >= 720 && c.maxHeight >= 370;
                    if (!wide)
                      return ListView(children: [
                        if (score.ensemble) partBar(),
                        _toolStrip(),
                        _scoreView(),
                        if (!hideTools)
                          Material(
                              color: p.panel,
                              child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 15),
                                  child: Column(children: [
                                    _foldTools(),
                                    _editorTools()
                                  ]))),
                      ]);
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!hideTools)
                            Material(
                                color: p.panel,
                                shape: Border(
                                    right: BorderSide(
                                        color: p.divider, width: .8)),
                                child: SizedBox(
                                    width: c.maxWidth < 980
                                        ? 267
                                        : c.maxWidth < 1200
                                            ? 289
                                            : 312,
                                    child: Column(children: [
                                      Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 17),
                                          child: _foldTools()),
                                      Expanded(
                                          child: ListView(
                                              key: const PageStorageKey(
                                                  'side-tools'),
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      15, 0, 15, 12),
                                              children: [_editorTools()]))
                                    ]))),
                          Expanded(
                              child: Column(children: [
                            if (score.ensemble) partBar(),
                            _toolStrip(),
                            Expanded(
                                child:
                                    SingleChildScrollView(child: _scoreView())),
                          ]))
                        ]);
                  })))));
}

