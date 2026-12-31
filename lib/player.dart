import 'language.dart';
import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'music.dart';
import 'reports.dart';
import 'score_model.dart';

Future<String?> choosePattern(BuildContext context, int count) =>
    showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: Text(tr('분박 모양')),
                scrollable: true,
                content: SizedBox(
                    width: 425,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(count > 6
                              ? '음이 6개를 넘습니다. 개별 소박에서 조절하세요.'
                              : '기존 음과 시김새는 순서대로 배치합니다. 지속표는 선택한 모양대로 다시 넣습니다.')),
                          for (final parts in [2, 3]) ...[
                            const SizedBox(height: 12),
                            Text(tr('$parts분박'),
                                style: Theme.of(ctx).textTheme.titleMedium),
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              for (final s in patterns
                                  .where((x) => x.split('/').length == parts))
                                OutlinedButton(
                                    key: ValueKey('form-$s'),
                                    style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.all(5),
                                        minimumSize: const Size(58, 68)),
                                    onPressed:
                                        RegExp('[1-6]').allMatches(s).length <
                                                count
                                            ? null
                                            : () => Navigator.pop(ctx, s),
                                    child: Column(children: [
                                      for (final r in s.split('/'))
                                        Text(
                                            r
                                                .split('')
                                                .join('  ')
                                                .replaceAll('-', '－'),
                                            style: const TextStyle(
                                                height: 1.3, fontSize: 14))
                                    ]))
                            ])
                          ]
                        ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('취소')))
                ]));
Future<(List<int>, int)?> chooseMeter(
    BuildContext context, JeongganScore score, int c) async {
  final initial = score.style.meters[c] ?? score.style.groups;
  final ctrl = TextEditingController(
      text: initial.isEmpty ? '${score.rows}' : initial.join('+'));
  int parts = 0;
  String? error;
  final result = await showDialog<(List<int>, int)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => AlertDialog(
                  scrollable: true,
                  title: Text(tr('${c + 1}각 장단 설정')),
                  content: SizedBox(
                      width: 420,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr(
                                '이 각에만 적용합니다. 현재 지면은 최대 ${score.rows}정간입니다.')),
                            const SizedBox(height: 12),
                            Wrap(spacing: 6, runSpacing: 4, children: [
                              for (final e in presets.entries)
                                ActionChip(
                                    label:
                                        Text('${e.key}  ${e.value.join("·")}'),
                                    onPressed: e.value.reduce((a, b) => a + b) >
                                            score.rows
                                        ? null
                                        : () => set(() {
                                              ctrl.text = e.value.join('+');
                                              error = null;
                                            }))
                            ]),
                            const SizedBox(height: 14),
                            TextField(
                                controller: ctrl,
                                decoration: InputDecoration(
                                    labelText:
                                        trMaybe('대강 구분 · 숫자 하나만 쓰면 대강선 없음'),
                                    errorText: trMaybe(error))),
                            const SizedBox(height: 12),
                            Text(tr('아직 입력하지 않은 정간의 소박')),
                            SegmentedButton<int>(
                                showSelectedIcon: false,
                                segments: [
                                  for (final n in [0, 2, 3])
                                    ButtonSegment(
                                        value: n,
                                        label: Text(tr(n == 0 ? '유지' : '$n소박')))
                                ],
                                selected: {parts},
                                onSelectionChanged: (v) =>
                                    set(() => parts = v.first))
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, (<int>[], 0)),
                        child: Text(tr('지면 기본값'))),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(tr('취소'))),
                    FilledButton(
                        onPressed: () {
                          final groups = ctrl.text
                              .trim()
                              .split(RegExp(r'[+·,\s]+'))
                              .map((v) => int.tryParse(v) ?? 0)
                              .toList();
                          if (groups.any((n) => n < 1 || n > 32) ||
                              groups.reduce((a, b) => a + b) > score.rows) {
                            set(() =>
                                error = '합계를 1~${score.rows} 사이로 입력해 주세요.');
                            return;
                          }
                          Navigator.pop(ctx, (groups, parts));
                        },
                        child: Text(tr('적용')))
                  ])));
  Future.delayed(const Duration(milliseconds: 500), ctrl.dispose);
  return result;
}

class Player extends StatefulWidget {
  final List<JeongganScore> pages;
  final int page, col, row;
  final Tuning value;
  final bool draft;
  const Player(
      this.pages, this.page, this.col, this.row, this.value, this.draft,
      {super.key});
  @override
  State<Player> createState() => _Player();
}

class _Player extends State<Player> {
  static const bridge = MethodChannel('monun/audio');
  late final input =
      TextEditingController(text: widget.value.hz.toStringAsFixed(4));
  late int bpm = widget.value.bpm;
  late bool drums = widget.value.drums;
  late String voice = widget.value.voice;
  int scope = 0, token = 0;
  int? solo;
  bool active = false, busy = false;
  String message = '재생할 범위를 선택하세요.';
  double progress = 0;
  Timer? timer;
  Tuning? get tuning {
    final hz = double.tryParse(input.text);
    if (hz == null || !hz.isFinite || hz < 80 || hz > 880) return null;
    return Tuning(
        hz: (hz - eb4).abs() < .0001
            ? eb4
            : (hz - c4).abs() < .0001
                ? c4
                : hz,
        bpm: bpm,
        drums: drums,
        voice: voice);
  }

  Future<void> halt() async {
    timer?.cancel();
    token++;
    try {
      await bridge.invokeMethod('stop');
    } catch (_) {}
  }

  @override
  void dispose() {
    halt();
    input.dispose();
    super.dispose();
  }

  void stop() {
    halt();
    setState(() {
      busy = active = false;
      progress = 0;
      message = '정지했습니다.';
    });
  }

  Future<void> run(String mode) async {
    final t = tuning;
    if (t == null) {
      setState(() => message = '황종을 80~880 Hz 사이로 입력해 주세요.');
      return;
    }
    await halt();
    if (!mounted) return;
    final id = token;
    setState(() {
      busy = true;
      active = false;
      progress = 0;
      message = '악보를 소리로 바꾸고 있습니다…';
    });
    try {
      final pages = scope == 1 ? [widget.pages[widget.page]] : widget.pages;
      final reference = mode == 'reference';
      final note = JeongganScore.empty(rows: 1, columns: 1);
      note.cells.first.first.text = '黃';
      final score = reference
          ? Music([note], Tuning(hz: t.hz, bpm: 40, voice: t.voice))
          : Music(pages, t,
              page: scope >= 2 ? widget.page : 0,
              column: scope >= 2 ? widget.col : null,
              row: scope == 2 ? widget.row : null,
              single: scope == 3,
              solo: solo);
      if (score.events.isEmpty) {
        throw StateError('이 범위에 재생할 율명이나 장구 기호가 없습니다.');
      }
      final bank = mode == 'mid' ? const Bank({}) : await loadBank();
      final data = mode == 'mid' ? midi(score) : await renderSound(score, bank);
      if (id != token || !mounted) return;
      if (mode != 'play' && !reference) {
        final saved = await bridge.invokeMethod<bool>(
            mode,
            mode == 'wav' && usesBank(score)
                ? creditedWave(data, score)
                : data);
        if (mounted && id == token)
          setState(() {
            busy = false;
            message = saved == true ? '저장했습니다.' : '저장을 취소했습니다.';
          });
        return;
      }
      await bridge.invokeMethod('play', data);
      if (id != token || !mounted) return;
      final watch = Stopwatch()..start();
      int n = 0;
      final real = score.events.any((e) {
        final offset = voiceOffsets[e.voice ?? t.voice];
        return offset != null &&
            bank.samples.keys.any((k) => k >= offset && k < offset + 128);
      });
      final label = tr(real ? '국립국악원 단음' : '합성음');
      setState(() {
        busy = false;
        active = true;
      });
      timer = Timer.periodic(const Duration(milliseconds: 80), (timer) {
        if (!mounted || id != token) {
          timer.cancel();
          return;
        }
        final seconds = watch.elapsedMilliseconds / 1000;
        while (n + 1 < score.points.length &&
            score.points[n + 1].$1 <= seconds * bpm / 60) n++;
        setState(() {
          progress = (seconds / score.seconds).clamp(0, 1);
          final location = reference
              ? '黃  ${t.hz.toStringAsFixed(2)} Hz'
              : score.points[n].$2;
          message =
              '${tr(scope == 1 ? location.replaceFirst("1쪽", "${widget.page + 1}쪽") : location)}   ·   $label${score.unknown > 0 ? "   ·   ${tr('미인식')} ${score.unknown}" : ""}';
          if (progress >= 1) {
            timer.cancel();
            active = false;
            message = '재생 완료  ·  $label';
          }
        });
      });
    } catch (e) {
      recordProblem('소리', e);
      if (mounted && id == token)
        setState(() {
          busy = active = false;
          message = e is StateError ? e.message : '재생 또는 저장 실패 · $e';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = active || busy;
    Widget group<T>(Map<T, String> items, T current, ValueChanged<T> on) =>
        Wrap(spacing: 6, runSpacing: 3, children: [
          for (final i in items.entries)
            ChoiceChip(
                showCheckmark: false,
                label: Text(tr(i.value)),
                selected: i.key == current,
                onSelected: locked ? null : (_) => setState(() => on(i.key)))
        ]);
    return AlertDialog(
        scrollable: true,
        title: Text(tr('악보 재생')),
        content: SizedBox(
            width: 480,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.draft) Text(tr('아직 확정하지 않은 율명은 재생에서 제외됩니다.')),
                  group({0: '전체', 1: '현재 쪽', 2: '여기부터', 3: '현재 각'}, scope,
                      (v) => scope = v),
                  const SizedBox(height: 10),
                  if (widget.pages[widget.page].ensemble) ...[
                    Text(tr('총보 듣기')),
                    group<int>({
                      -1: '함께 듣기',
                      for (int i = 0;
                          i < widget.pages[widget.page].partCount;
                          i++)
                        i: '${i + 1} · ${widget.pages[widget.page].voiceName(i)}'
                    }, solo ?? -1, (v) {
                      solo = v < 0 ? null : v;
                      if (solo != null)
                        voice = widget.pages[widget.page].voices[v];
                    }),
                  ] else
                    DropdownButtonFormField<String>(
                        key: const ValueKey('voice-picker'),
                        initialValue: voice,
                        isExpanded: true,
                        decoration:
                            InputDecoration(labelText: trMaybe('듣기 악기')),
                        items: [
                          for (final v in voiceLabels.entries)
                            DropdownMenuItem(
                                value: v.key, child: Text(tr(v.value)))
                        ],
                        onChanged:
                            locked ? null : (v) => setState(() => voice = v!)),
                  CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: drums,
                      onChanged:
                          locked ? null : (v) => setState(() => drums = v!),
                      title: Text(tr('장구 함께 듣기'))),
                  Row(children: [
                    Text(tr('분당 $bpm정간')),
                    Expanded(
                        child: Slider(
                            min: 12,
                            max: 240,
                            divisions: 228,
                            value: bpm.toDouble(),
                            onChanged: locked
                                ? null
                                : (v) => setState(() => bpm = v.round())))
                  ]),
                  const Divider(),
                  Text(tr('황종 기준음  ·  12평균율')),
                  Wrap(spacing: 6, children: [
                    for (final e in {'향악 E♭4': eb4, '아악·당악 C4': c4}.entries)
                      ChoiceChip(
                          label: Text(tr(e.key)),
                          selected: tuning?.hz == e.value,
                          onSelected: locked
                              ? null
                              : (_) => setState(() =>
                                  input.text = e.value.toStringAsFixed(4)))
                  ]),
                  const SizedBox(height: 10),
                  TextField(
                      key: const ValueKey('hz'),
                      controller: input,
                      enabled: !locked,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                          labelText: trMaybe('황종 직접 조율'),
                          suffixText: 'Hz',
                          errorText:
                              trMaybe(tuning == null ? '80~880 Hz' : null))),
                  Wrap(spacing: 5, children: [
                    for (final sign in [-1, 1])
                      TextButton(
                          onPressed: locked || tuning == null
                              ? null
                              : () {
                                  final f = tuning!.hz * math.pow(2, sign / 12);
                                  if (f >= 80 && f <= 880)
                                    setState(() =>
                                        input.text = f.toStringAsFixed(4));
                                },
                          child: Text(tr(sign < 0 ? '− 반음' : '+ 반음'))),
                    TextButton.icon(
                        onPressed: locked || tuning == null
                            ? null
                            : () => run('reference'),
                        icon: const Icon(Icons.volume_up_outlined),
                        label: Text(tr('황종 듣기')))
                  ]),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: busy ? null : progress),
                  const SizedBox(height: 6),
                  Text(tr(message)),
                  const SizedBox(height: 8),
                  TextButton(
                      onPressed: () async {
                        final text = await rootBundle
                            .loadString('assets/sounds/CREDITS.txt');
                        if (context.mounted)
                          showDialog<void>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                      title: Text(tr('음원 출처')),
                                      scrollable: true,
                                      content: SizedBox(
                                          width: 500,
                                          child: SelectableText(tr(text))),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: Text(tr('닫기')))
                                      ]));
                      },
                      child: Text(tr('음원 출처'))),
                  Text(
                      tr('국립국악원 〈국악기 디지털 음원〉 단음 편집 · 공공누리 제1유형\n이 음색을 그대로 저장하려면 WAV를 선택하세요.'),
                      style: Theme.of(context).textTheme.bodySmall)
                ])),
        actions: [
          TextButton(
              onPressed: locked ? null : () => run('mid'),
              child: Text(tr('MIDI 저장'))),
          TextButton(
              onPressed: locked ? null : () => run('wav'),
              child: Text(tr('WAV 저장'))),
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text(tr('닫기'))),
          TextButton(
              onPressed: locked || tuning == null
                  ? null
                  : () => Navigator.pop(context, tuning),
              child: Text(tr('설정 적용'))),
          FilledButton.icon(
              key: const ValueKey('play-toggle'),
              onPressed: locked ? stop : () => run('play'),
              icon: Icon(locked ? Icons.stop : Icons.play_arrow),
              label: Text(tr(locked ? '정지' : '재생')))
        ]);
  }
}

Future<Uint8List> renderSound(Music s, Bank b) =>
    Isolate.run(() => audio(s, b));
Future<Bank> loadBank() async {
  final index = jsonDecode(
          await rootBundle.loadString('assets/sounds/index.json', cache: false))
      as List;
  final samples = <int, Int16List>{};
  for (final k in index) {
    final data = await rootBundle.load('assets/sounds/$k.pcm');
    samples[k] = Int16List.view(
        data.buffer, data.offsetInBytes, data.lengthInBytes ~/ 2);
  }
  return Bank(samples);
}
