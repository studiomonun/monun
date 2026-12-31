import 'language.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'dart:convert';
import 'dart:ui' as ui;
import 'dart:isolate';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'document_model.dart';
import 'score_model.dart';
import 'sheet.dart';
import 'player.dart';
import 'music.dart';
import 'output_formats.dart';
import 'hangul.dart';
import 'reports.dart';

const desktop = MethodChannel('monun/audio');
const types = {
  'pdf': 'PDF',
  'hwpx': '한글 HWPX',
  'png': 'PNG',
  'jpg': 'JPG',
  'svg': 'SVG',
  'mid': 'MIDI',
  'wav': 'WAV',
  'monun': '모눈 원본'
};
Uint8List projectFile(ScoreDocument doc, List<JeongganScore> pages,
        {String? voice}) =>
    bytes(jsonEncode({
      'format': 'MONUN',
      'version': 1,
      'document': {
        ...doc.toJson(),
        if (voice != null) 'sound': {...doc.sound, 'voice': voice},
        'pages': pages.map((p) => p.toJson()).toList(),
        'folderId': null
      }
    }));
ScoreDocument readProject(Uint8List data, String? parent) {
  final j = jsonDecode(utf8.decode(data));
  if (j is! Map || j['format'] != 'MONUN' || j['version'] != 1)
    throw const FormatException();
  final raw = j['document'] as Map;
  if ((raw['pages'] as List).length > 100) throw const FormatException();
  return ScoreDocument.fromJson({
    ...raw,
    'id': ScoreCollection.newId(),
    'folderId': parent,
    'modified': DateTime.now().toIso8601String()
  });
}

List<int> pageRange(String text, int max) {
  final result = <int>{};
  for (final part in text.split(',')) {
    final pair = part.trim().split(RegExp(r'\s*[-~]\s*'));
    if (pair.length > 2) throw const FormatException();
    final a = int.parse(pair.first), b = int.parse(pair.last);
    if (a < 1 || b > max || a > b) throw const FormatException();
    for (int i = a; i <= b; i++) result.add(i - 1);
  }
  return result.toList();
}

Future<void> exportDialog(
    BuildContext context,
    ScoreDocument doc,
    List<JeongganScore> pages,
    int current,
    Widget Function(BeatNode) glyph,
    bool pending, {Widget Function(BeatNode, int)? depthGlyph}) async {
  final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ExportWindow(doc, pages, current, glyph, pending, depthGlyph: depthGlyph));
  if (result != null && context.mounted)
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr('$result 파일을 저장했습니다.'))));
}

class ExportWindow extends StatefulWidget {
  final ScoreDocument doc;
  final List<JeongganScore> pages;
  final int current;
  final Widget Function(BeatNode) glyph;
  final Widget Function(BeatNode, int)? depthGlyph;
  final bool pending;
  const ExportWindow(
      this.doc, this.pages, this.current, this.glyph, this.pending,
      {super.key, this.depthGlyph});
  @override
  State<ExportWindow> createState() => _ExportState();
}

Future<Uint8List> _compress(Uint8List data) =>
    Isolate.run(() => compressPage(data));

class _ExportState extends State<ExportWindow> {
  String type = 'pdf', scope = '전체', numbers = '원본', range = '', status = '';
  int dpi = 300;
  int? part;
  List<String> get voices => widget.pages[widget.current].voices;
  bool get canSplit =>
      voices.isNotEmpty &&
      widget.pages.every((s) => listEquals(voices, s.voices));
  JeongganScore source(int i) =>
      part == null ? widget.pages[i] : widget.pages[i].singlePart(part!);

  bool alpha = false, busy = false, cancelled = false;
  final capture = GlobalKey();
  final lines = <Rect>[];
  late int index = widget.current;
  late JeongganScore page =
      JeongganScore.fromJson(widget.pages[index].toJson());
  PaperSpec get paper => widget.doc.paper;
  bool get picture => ['jpg', 'png', 'svg'].contains(type);
  bool get layout => picture || type == 'pdf' || type == 'hwpx';
  bool get canAlpha => type == 'png' || type == 'svg';
  void choose(int i) {
    index = i;
    page = JeongganScore.fromJson(source(i).toJson());
    if (numbers != '원본') page.style.showNumber = numbers == '표시';
  }

  Widget beat(BeatNode n, [int depth = 0]) => n.isLeaf
      ? Center(child: n.hasContent ? (widget.depthGlyph?.call(n, depth) ?? widget.glyph(n)) : null)
      : Flex(
          direction: depth.isEven ? Axis.vertical : Axis.horizontal,
          children: [
              for (final child in n.children)
                Expanded(child: beat(child, depth + 1))
            ]);
  Future<(String, Uint8List)> generate(List<int> indices) async {
    final pages = indices.map(source).toList();
    final voice = part == null ? null : voices[part!];
    if (type == 'monun') {
      final data = projectFile(widget.doc, pages, voice: voice);
      if (data.length > 67108864) throw StateError('64MB를 넘습니다. 범위를 줄여 주세요.');
      return (type, data);
    }
    if (!layout) {
      final t = Tuning.read(
              {...widget.doc.sound, if (voice != null) 'voice': voice}),
          m = Music(pages, t);
      if (m.events.isEmpty) throw StateError('선택한 쪽에 재생할 음이나 장단이 없습니다.');
      if (type == 'mid') return (type, midi(m));
      final sound = await renderSound(m, await loadBank());
      return (type, usesBank(m) ? creditedWave(sound, m) : sound);
    }
    final pdfs = <(int, int, Uint8List)>[], files = <String, Uint8List>{};
    int size = 0;
    for (int j = 0; j < indices.length; j++) {
      if (!mounted || cancelled) throw StateError('취소했습니다.');
      setState(() {
        choose(indices[j]);
        status = '${j + 1} / ${indices.length}쪽 준비 중';
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || cancelled) throw StateError('취소했습니다.');
      final boundary =
          capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: dpi / 72);
      try {
        final raw = await img.toByteData(
            format: type == 'pdf'
                ? ui.ImageByteFormat.rawRgba
                : ui.ImageByteFormat.png);
        if (raw == null) throw StateError('페이지를 그리지 못했습니다. 해상도를 낮춰 주세요.');
        final data =
            raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes);
        if (type == 'pdf') {
          final compressed = await _compress(data);
          pdfs.add((img.width, img.height, compressed));
          size += compressed.length;
        } else {
          var out = pngDensity(data, dpi);
          if (type == 'jpg')
            out = jpgDensity(
                (await desktop.invokeMethod<Uint8List>('jpeg', out))!, dpi);
          if (type == 'svg') {
            final p = paper;
            final grid = lines
                .map((r) =>
                    '<rect x="${r.left}" y="${r.top}" width="${r.width}" height="${r.height}"/>')
                .join();
            out = bytes(
                '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${p.widthMm}mm" height="${p.heightMm}mm" viewBox="0 0 ${p.width} ${p.height}">${alpha ? "" : '<rect width="100%" height="100%" fill="white"/>'}<g fill="#201e1c">$grid</g><image width="${p.width}" height="${p.height}" preserveAspectRatio="none" xlink:href="data:image/png;base64,${base64Encode(out)}"/></svg>');
          }
          files['MONUN-${(index + 1).toString().padLeft(3, "0")}.$type'] = out;
          size += out.length;
        }
      } finally {
        img.dispose();
      }
      if (size > 200 * 1024 * 1024)
        throw StateError('200MB를 넘습니다. 페이지 범위나 해상도를 줄여 주세요.');
    }
    if (type == 'pdf') return (type, pdf(paper, pdfs));
    if (type == 'hwpx')
      return (type, hwpx(paper, widget.doc.title, files.values.toList()));
    return files.length == 1
        ? (type, files.values.single)
        : ('zip', pack(files));
  }

  Future<void> save() async {
    if (busy) return;
    final List<int> indices;
    try {
      indices = scope == '전체'
          ? List.generate(widget.pages.length, (i) => i)
          : scope == '현재 쪽'
              ? [widget.current]
              : pageRange(range, widget.pages.length);
    } catch (_) {
      setState(() => status = '1~${widget.pages.length}쪽 안에서 범위를 입력하세요.');
      return;
    }
    setState(() {
      busy = true;
      cancelled = false;
      status = '파일 준비 중';
    });
    try {
      final (ext, data) = await generate(indices);
      if (cancelled || !mounted) return;
      setState(() => status = '저장 위치 선택');
      final ok = await desktop.invokeMethod<bool>(ext, data);
      if (!mounted) return;
      if (ok == true) {
        Navigator.pop(context, ext.toUpperCase());
        return;
      }
      status = '저장을 취소했습니다.';
    } catch (e) {
      if (!cancelled) recordProblem('내보내기 $type', e);
      status = e is StateError
          ? e.message
          : '저장에 실패했습니다. 파일 권한과 용량을 확인하세요. (${e.runtimeType})';
    } finally {
      if (mounted)
        setState(() {
          busy = false;
          if (cancelled) status = '취소했습니다.';
        });
    }
  }

  Widget choices(
          List<String> items, String value, ValueChanged<String> change) =>
      Wrap(spacing: 6, runSpacing: 4, children: [
        for (final k in items)
          ChoiceChip(
              label: Text(tr(k)),
              selected: k == value,
              showCheckmark: false,
              onSelected: (_) => setState(() => change(k)))
      ]);
  @override
  Widget build(BuildContext context) {
    final total = widget.pages.length;
    final settings = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(spacing: 6, runSpacing: 5, children: [
            for (final f in types.entries)
              ChoiceChip(
                  key: ValueKey('export-${f.key}'),
                  label: Text(tr(f.value)),
                  selected: f.key == type,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                        type = f.key;
                        status = '';
                      }))
          ]),
          const SizedBox(height: 14),
          if (canSplit) ...[
            DropdownButtonFormField<int>(
                key: const ValueKey('export-part'),
                initialValue: part ?? -1,
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: trMaybe('내보낼 파트'), border: OutlineInputBorder()),
                items: [
                  DropdownMenuItem(value: -1, child: Text(tr('총보 전체'))),
                  for (int i = 0; i < voices.length; i++)
                    DropdownMenuItem(
                        value: i,
                        child: Text(
                            '${i + 1} · ${widget.pages[widget.current].voiceName(i)}'))
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                          part = v == null || v < 0 ? null : v;
                          choose(index);
                          status = '';
                        })),
            const SizedBox(height: 14)
          ],
          Text(tr('페이지 범위  ·  총 $total쪽')),
          choices(['전체', '현재 쪽', '범위 지정'], scope, (v) {
            scope = v;
            choose(v == '현재 쪽' ? widget.current : 0);
          }),
          if (scope == '범위 지정')
            TextFormField(
                initialValue: range,
                onChanged: (v) {
                  range = v;
                  try {
                    final i = pageRange(v, total).first;
                    setState(() => choose(i));
                  } catch (_) {}
                },
                decoration: InputDecoration(hintText: trMaybe('예) 1-3, 5'))),
          if (layout) ...[
            const SizedBox(height: 12),
            Text(tr('해상도')),
            choices(['150 DPI', '300 DPI', '600 DPI'], '$dpi DPI',
                (v) => dpi = int.parse(v.split(' ').first)),
            const SizedBox(height: 10),
            Text(tr('쪽 번호')),
            choices(['원본', '표시', '숨김'], numbers, (v) {
              numbers = v;
              choose(index);
            }),
            if (canAlpha)
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr('배경 투명하게')),
                  value: alpha,
                  onChanged: (v) => setState(() => alpha = v!))
          ],
          const SizedBox(height: 10),
          Text(
              tr(switch (type) {
                'hwpx' => '한글 문서에 각 쪽을 그림 한 장으로 넣습니다.',
                'monun' => '선택한 쪽과 연주 설정을 저장합니다. 내 문서에서 다시 열 수 있습니다.',
                'mid' || 'wav' => '저장된 연주 설정으로 만듭니다.',
                'svg' => '정간선은 벡터로, 글자와 기호는 이미지로 저장합니다.',
                'pdf' => '원본 용지 크기를 유지한 인쇄용 PDF입니다.',
                _ => '원본 용지 비율을 유지합니다.'
              }),
              style: Theme.of(context).textTheme.bodySmall),
          if (picture && total > 1 && scope != '현재 쪽')
            Text(tr('여러 쪽은 ZIP 파일로 묶습니다.')),
          if (widget.pending)
            Text(tr('미확정 음은 제외됩니다. 포함하려면 먼저 입력을 확정하세요.'),
                style: TextStyle(color: Colors.deepOrange))
        ]);
    return PopScope(
        canPop: !busy,
        child: Dialog(
            insetPadding: const EdgeInsets.all(16),
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 750, maxHeight: 620),
                child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(children: [
                      Row(children: [
                        Expanded(
                            child: Text(tr('내보내기'),
                                style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold))),
                        Text(tr(paper.label))
                      ]),
                      const SizedBox(height: 14),
                      Expanded(
                          child: LayoutBuilder(
                              builder: (context, c) => Row(children: [
                                    SizedBox(
                                        width: c.maxWidth >= 520
                                            ? c.maxWidth * .40
                                            : 2,
                                        child: Column(children: [
                                          Expanded(
                                              child: Center(
                                                  child: FittedBox(
                                                      child: RepaintBoundary(
                                                          key: capture,
                                                          child: ScoreSheet(
                                                              key: ValueKey(
                                                                  'export-page-$index'),
                                                              score: page,
                                                              proof: true,
                                                              transparent: type ==
                                                                      'svg' ||
                                                                  (canAlpha &&
                                                                      alpha),
                                                              vectorLines:
                                                                  type == 'svg'
                                                                      ? lines
                                                                      : null,
                                                              paper: paper,
                                                              number: index + 1,
                                                              partCell: (r, c,
                                                                      k) =>
                                                                  beat(page.layer(
                                                                      k)[r][c]),
                                                              cell: (r, c) =>
                                                                  beat(page.cells[r][c])))))),
                                          if (c.maxWidth >= 520)
                                            Text(tr('${index + 1} / $total쪽  ·  ${paper.widthMm} × ${paper.heightMm} mm'),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall)
                                        ])),
                                    if (c.maxWidth >= 520)
                                      const SizedBox(width: 22),
                                    Expanded(
                                        child: AbsorbPointer(
                                            absorbing: busy,
                                            child: SingleChildScrollView(
                                                child: settings)))
                                  ]))),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                            child: Text(tr(status),
                                maxLines: 3, overflow: TextOverflow.ellipsis)),
                        TextButton(
                            onPressed: busy
                                ? () => setState(() => cancelled = true)
                                : () => Navigator.pop(context),
                            child: Text(tr(busy ? '중단' : '취소'))),
                        FilledButton(
                            key: const ValueKey('export-save'),
                            onPressed: busy ? null : save,
                            child: Text(tr(busy ? '준비 중' : '저장')))
                      ])
                    ])))));
  }
}

