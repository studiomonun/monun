import 'language.dart';
import 'package:material_ui/material_ui.dart';
import 'appearance.dart';
import 'commands.dart';
import 'gap_marks.dart';
import 'score_model.dart';

/// A quick picker for right-click / long press and editing an existing symbol.
/// Returns null when dismissed. A deletion has a separate explicit result.
typedef GapResult = ({GapMark? mark});

Future<GapResult?> showGapDialog(BuildContext context,
    {required List<Ornament> choices,
    required GapMark initial,
    required bool editing,
    required int perLine,
    required int maxSpan,
    double firstEnd = 1}) {
  var draft = initial;
  return showDialog<GapResult>(
      context: context,
      builder: (ctx) => DraftBuilder(snapshot: () {
            final old = draft;
            return () => draft = old;
          }, builder: (ctx, change) {
            final p = ctx.studio;
            void select(Ornament symbol) => change(() {
                  draft = draft.copyWith(
                      symbol: symbol.copyWith(scale: draft.symbol.scale),
                      span: symbol.id == GapMark.waveId ? draft.span : 1,
                      endOffset: symbol.id == GapMark.waveId || draft.span == 1
                          ? draft.endOffset : firstEnd);
                });
            return AlertDialog(
                scrollable: true,
                insetPadding: const EdgeInsets.all(16),
                title: Text(tr(editing ? '행간 기호 편집' : '행간 기호 입력')),
                content: SizedBox(
                    width: 332,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(children: [
                            Container(
                                width: 46,
                                height: 52,
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: p.paper),
                                child: GapGlyph(draft.copyWith(span: 1))),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(tr(draft.symbol.name),
                                      style:
                                          Theme.of(ctx).textTheme.titleMedium),
                                  Text(
                                      tr('${draft.lane <= 0 ? "${(-draft.lane) ~/ 2 + 1}줄 첫 각 오른쪽" : "${(draft.lane - 1) ~/ perLine + 1}줄 ${(draft.lane - 1) % perLine + 1}각 왼쪽"} · ${draft.row + 1}번째 정간'),
                                      style: Theme.of(ctx).textTheme.bodySmall),
                                ]))
                          ]),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 180,
                            child: SingleChildScrollView(
                              child: Column(children: [
                          for (int i = 0; i < choices.length; i += 3)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(children: [
                                  for (int j = i; j < i + 3; j++)
                                    Expanded(
                                        child: j >= choices.length
                                            ? const SizedBox.shrink()
                                            : Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 2),
                                                child: TextButton(
                                                    key: ValueKey(
                                                        'gap-choice-${choices[j].id}'),
                                                    style: TextButton.styleFrom(
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                            horizontal: 2,
                                                            vertical: 6),
                                                        foregroundColor: choices[j]
                                                                    .id ==
                                                                draft.symbol.id
                                                            ? p.contrast
                                                            : p.ink,
                                                        backgroundColor:
                                                            choices[j].id ==
                                                                    draft.symbol
                                                                        .id
                                                                ? p.accent
                                                                : p.keyCap),
                                                    onPressed: () =>
                                                        select(choices[j]),
                                                    child: Column(children: [
                                                      Text(choices[j].text,
                                                          style: const TextStyle(
                                                              fontSize: 21,
                                                              fontFamily:
                                                                  'TteoiJeonggan',
                                                              height: 1.2,
                                                              fontFamilyFallback:
                                                                  notationFallback)),
                                                      Text(tr(choices[j].name),
                                                          style:
                                                              const TextStyle(
                                                                  fontSize: 12),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis),
                                                    ]))))
                                ])),
                              ]),
                            ),
                          ),
                          ChoiceChip(
                              key: const ValueKey('gap-choice-wave'),
                              label: Text(tr('요성 물결선')),
                              selected: draft.isWave,
                              onSelected: (_) => select(waveSymbol)),
                          if (draft.isWave)
                            Row(children: [
                              Expanded(child: Text(tr('길이'))),
                              IconButton(
                                  tooltip: trMaybe('한 정간 줄이기'),
                                  onPressed: draft.span <= 1
                                      ? null
                                      : () => change(() => draft =
                                          draft.copyWith(span: draft.span - 1,
                                              endOffset: draft.span == 2 ? firstEnd : draft.endOffset)),
                                  icon: const Icon(Icons.remove)),
                              Text('${draft.duration.toStringAsFixed(2)} 정간'),
                              IconButton(
                                  tooltip: trMaybe('한 정간 늘리기'),
                                  onPressed: draft.span >= maxSpan
                                      ? null
                                      : () => change(() => draft =
                                          draft.copyWith(span: draft.span + 1)),
                                  icon: const Icon(Icons.add)),
                            ]),
                          Row(children: [
                            Text(tr('크기')),
                            Expanded(
                                child: Slider(
                                    key: const ValueKey('gap-size'),
                                    value: draft.symbol.scale,
                                    min: Ornament.minScale,
                                    max: Ornament.maxScale,
                                    divisions: 44,
                                    onChanged: (scale) => change(() => draft =
                                        draft.copyWith(
                                            symbol: draft.symbol
                                                .copyWith(scale: scale))))),
                            Text('${(draft.symbol.scale * 100).round()}%')
                          ]),
                        ])),
                actions: [
                  if (editing)
                    TextButton(
                        key: const ValueKey('gap-delete'),
                        onPressed: () =>
                            Navigator.pop<GapResult>(ctx, (mark: null,)),
                        style: TextButton.styleFrom(
                            foregroundColor: Theme.of(ctx).colorScheme.error),
                        child: Text(tr('삭제'))),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('취소'))),
                  FilledButton(
                      key: const ValueKey('gap-apply'),
                      onPressed: () =>
                          Navigator.pop<GapResult>(ctx, (mark: draft,)),
                      child: Text(tr(editing ? '적용' : '넣기')))
                ]);
          }));
}

