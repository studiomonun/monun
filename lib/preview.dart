import 'language.dart';
import 'appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'document_model.dart';
import 'score_model.dart';
import 'sheet.dart';
import 'export.dart';

class PrintPreview extends StatefulWidget {
  final List<JeongganScore> pages;
  final PaperSpec paper;
  final int initial;
  final ScoreDocument? document;
  final bool pending;
  final Widget Function(BeatNode) glyph;
  final Widget Function(BeatNode, int)? depthGlyph;
  const PrintPreview(
      {super.key,
      this.document,
      required this.pages,
      required this.paper,
      required this.initial,
      required this.glyph,
      this.depthGlyph,
      required this.pending});
  @override
  State<PrintPreview> createState() => _PreviewState();
}

class _PreviewState extends State<PrintPreview> {
  late int page = widget.initial;
  final transform = TransformationController();
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  void turn(int step) {
    final next = page + step;
    if (next < 0 || next >= widget.pages.length) return;
    setState(() => page = next);
    transform.value = Matrix4.identity();
  }

  Widget beat(BeatNode n, [int depth = 0]) {
    if (n.isLeaf) return Center(child: n.hasContent ? (widget.depthGlyph?.call(n, depth) ?? widget.glyph(n)) : null);
    return Flex(
        direction: depth.isEven ? Axis.vertical : Axis.horizontal,
        children: [
          for (final child in n.children)
            Expanded(child: beat(child, depth + 1))
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.pages[page], p = widget.paper;
    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.pageUp): () => turn(-1),
          const SingleActivator(LogicalKeyboardKey.pageDown): () => turn(1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => turn(-1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => turn(1),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.pop(context),
        },
        child: Focus(
            autofocus: true,
            child: Scaffold(
                backgroundColor: context.studio.canvas,
                appBar: AppBar(
                    leading: IconButton(
                        tooltip: trMaybe('미리보기 닫기'),
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context)),
                    title: Text(tr('인쇄 미리보기'), style: TextStyle(fontSize: 18)),
                    actions: [
                      if (widget.document != null)
                        IconButton(
                            tooltip: trMaybe('내보내기'),
                            icon: const Icon(Icons.ios_share_rounded),
                            onPressed: () => exportDialog(
                                context,
                                widget.document!,
                                widget.pages,
                                page,
                                widget.glyph,
                                widget.pending, depthGlyph: widget.depthGlyph)),
                      TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: context.studio.ink),
                          onPressed: () => transform.value = Matrix4.identity(),
                          icon: const Icon(Icons.fit_screen),
                          label: Text(tr('쪽 맞춤')))
                    ]),
                body: Column(children: [
                  if (widget.pending)
                    Padding(
                        padding: EdgeInsets.all(6),
                        child: Text(tr('확정하지 않은 율명은 미리보기에 반영되지 않습니다.'))),
                  Expanded(
                      child: InteractiveViewer(
                          transformationController: transform,
                          minScale: 1,
                          maxScale: 6,
                          child: Center(
                              child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: FittedBox(
                                      child: DecoratedBox(
                                          decoration: const BoxDecoration(
                                              boxShadow: [
                                                BoxShadow(
                                                    color: Colors.black26,
                                                    blurRadius: 9,
                                                    offset: Offset(0, 3))
                                              ]),
                                          child: IgnorePointer(
                                              child: ScoreSheet(
                                                  key: ValueKey('proof-$page'),
                                                  proof: true,
                                                  paper: p,
                                                  number: page + 1,
                                                  score: s,
                                                  partCell: (r, c, k) =>
                                                      beat(s.layer(k)[r][c]),
                                                  cell: (r, c) => beat(
                                                      s.cells[r][c]))))))))),
                  Material(
                      color: context.studio.panel,
                      child: SafeArea(
                          top: false,
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              child: Center(
                                  child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 14,
                                      children: [
                                    Text(tr(
                                        '${p.label}   ${p.widthMm} × ${p.heightMm} mm   ·   여백 ${p.marginMm.round()} mm')),
                                    Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                              tooltip: trMaybe('미리보기 이전 쪽'),
                                              onPressed: page == 0
                                                  ? null
                                                  : () => turn(-1),
                                              icon: const Icon(
                                                  Icons.chevron_left)),
                                          Text(tr('${page + 1} / ${widget.pages.length}쪽'),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          IconButton(
                                              tooltip: trMaybe('미리보기 다음 쪽'),
                                              onPressed: page + 1 ==
                                                      widget.pages.length
                                                  ? null
                                                  : () => turn(1),
                                              icon: const Icon(
                                                  Icons.chevron_right))
                                        ]),
                                    Text(tr(s.style.showNumber
                                        ? '페이지 번호 표시'
                                        : '페이지 번호 숨김')),
                                  ])))))
                ]))));
  }
}

