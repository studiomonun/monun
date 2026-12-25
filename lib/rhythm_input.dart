import 'language.dart';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'appearance.dart';
import 'commands.dart';

/// A separate first gak. Its strokes never consume melody columns or beats.
Future<Map<int, String>?> editRhythm(BuildContext context,
    Map<int, String> original, int beats, int initial) async {
  Future<List<Map>> read() async {
    final raw = jsonDecode(await rootBundle
        .loadString('assets/gugak_symbols.json', cache: false)) as List;
    return raw.cast<Map>().where((e) => e['category'] == '장단').toList();
  }

  final symbols = read();
  int active = initial;
  var track = Map<int, String>.of(original);
  return showDialog<Map<int, String>>(
      context: context,
      builder: (ctx) => FutureBuilder<List<Map>>(
          future: symbols,
          builder: (ctx, snapshot) {
            if (snapshot.hasError)
              return AlertDialog(
                  content: Text(tr('장단 기호를 불러오지 못했습니다.')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(tr('닫기')))
                  ]);
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final signs = snapshot.requireData;
            return DraftBuilder(snapshot: () {
              final before = Map<int, String>.of(track), pos = active;
              return () {
                track = before;
                active = pos;
              };
            }, builder: (ctx, change) {
              final p = ctx.studio;
              Widget stroke(String s, [Color? color]) => Text(tr(s),
                  style: TextStyle(
                      fontFamily: 'TteoiJeonggan',
                      fontFamilyFallback: notationFallback,
                      fontSize: 23,
                      height: 1.2,
                      color: color ?? p.ink));
              Widget choice(Map sign) {
                final glyph = sign['text'] as String;
                return SizedBox(
                    width: 86,
                    child: TextButton(
                        key: ValueKey('strike-${sign["id"]}'),
                        style: TextButton.styleFrom(
                            backgroundColor:
                                track[active] == glyph ? p.tint : p.keyCap,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 6)),
                        onPressed: () => change(() {
                              track[active] = glyph;
                              if (active + 1 < beats) active++;
                            }),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              stroke(glyph),
                              Text(tr(sign['name']),
                                  style: const TextStyle(fontSize: 12))
                            ])));
              }

              return AlertDialog(
                  scrollable: true,
                  insetPadding: const EdgeInsets.all(14),
                  title: Text(tr('장단 기호 입력')),
                  content: SizedBox(
                      width: 398,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tr('첫 각  ·  ${active + 1}박 선택'),
                                style: Theme.of(ctx).textTheme.titleSmall),
                            const SizedBox(height: 8),
                            Wrap(spacing: 5, runSpacing: 5, children: [
                              for (int j = 0; j < beats; j++)
                                SizedBox(
                                    width: 43,
                                    child: TextButton(
                                        key: ValueKey('beat-tab-$j'),
                                        style: TextButton.styleFrom(
                                            backgroundColor: active == j
                                                ? p.accent
                                                : p.keyCap,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4)),
                                        onPressed: () =>
                                            change(() => active = j),
                                        child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text('${j + 1}',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: active == j
                                                          ? p.contrast
                                                          : p.muted)),
                                              stroke(
                                                  track[j] ?? '·',
                                                  active == j
                                                      ? p.contrast
                                                      : p.ink)
                                            ])))
                            ]),
                            const SizedBox(height: 10),
                            Text(tr('기호를 선택하면 다음 박으로 이동합니다.'),
                                style: Theme.of(ctx).textTheme.bodySmall),
                            const SizedBox(height: 12),
                            Wrap(spacing: 6, runSpacing: 5, children: [
                              for (final sign in signs.where(
                                  (e) => e['label_status'].contains('확인')))
                                choice(sign),
                              SizedBox(
                                  width: 86,
                                  height: 57,
                                  child: TextButton(
                                      key: const ValueKey('erase-rhythm'),
                                      onPressed: () =>
                                          change(() => track.remove(active)),
                                      child: Text(tr('지우기'))))
                            ]),
                            ExpansionTile(
                                title: Text(tr('기타 장단')),
                                tilePadding: EdgeInsets.zero,
                                children: [
                                  Wrap(spacing: 6, runSpacing: 5, children: [
                                    for (final sign in signs.where((e) =>
                                        !e['label_status'].contains('확인')))
                                      choice(sign)
                                  ])
                                ])
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(tr('취소'))),
                    FilledButton(
                        key: const ValueKey('rhythm-apply'),
                        onPressed: () => Navigator.pop(ctx, track),
                        child: Text(tr('적용')))
                  ]);
            });
          }));
}
