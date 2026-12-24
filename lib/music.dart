import 'dart:convert';
import 'dart:math' as m;
import 'dart:typed_data';
import 'notation.dart';
import 'score_model.dart';

const sampleRate = 22050;
const eb4 = 311.1269837220809, c4 = 261.6255653005986;
const presets = <String, List<int>>{
  '상령산 · 중령산': [6, 4, 4, 6],
  '세령산 · 가락덜이': [3, 2, 2, 3],
  '삼현도드리 · 염불도드리': [2, 1, 1, 2],
  '타령 · 군악': [3, 3, 3, 3],
  '가곡': [11, 5],
  '세조실록 6대강': [3, 2, 3, 3, 2, 3],
};
const patterns = [
  '1/2',
  '1/-2',
  '12/-',
  '1/23',
  '12/-3',
  '12/34',
  '1/2/3',
  '1/-/2',
  '1/2/-',
  '12/-/3',
  '12/3/-',
  '1/-/-2',
  '1/-2/3',
  '1/2/34',
  '1/23/4',
  '12/3/4',
  '12/34/5',
  '12/3/45',
  '1/23/45',
  '12/34/56'
];
BeatNode arrange(String pattern, List<BeatNode> notes) {
  BeatNode part(String s) => s == '-'
      ? BeatNode(text: '－')
      : int.parse(s) <= notes.length
          ? BeatNode.fromJson(notes[int.parse(s) - 1].toJson())
          : BeatNode();
  return BeatNode(children: [
    for (final row in pattern.split('/'))
      row.length == 1
          ? part(row)
          : BeatNode(children: row.split('').map(part).toList())
  ]);
}

class Tuning {
  final double hz;
  final int bpm;
  final bool drums;
  final String voice;
  const Tuning(
      {this.hz = eb4, this.bpm = 72, this.drums = true, this.voice = '대금'});
  Map<String, dynamic> json() =>
      {'hz': hz, 'bpm': bpm, 'drums': drums, 'voice': voice};
  factory Tuning.read(Map? j) => Tuning(
      hz: ((j?['hz'] as num?) ?? eb4).clamp(80, 880).toDouble(),
      bpm: ((j?['bpm'] as int?) ?? 72).clamp(12, 240),
      drums: j?['drums'] != false,
      voice: voiceLabels.containsKey(j?['voice']) ? j!['voice'] : '대금');
  double frequency(int semitones) => hz * m.pow(2, semitones / 12);
}

int? pitch(String name) {
  final glyph = pitchMap[name.trim()] ?? name.trim();
  for (int i = 0; i < 5; i++) {
    final n = registers[i].indexOf(glyph);
    if (n >= 0) return (i - 2) * 12 + n;
  }
  return null;
}

class Sound {
  final double start;
  double end;
  final int tone;
  final bool drum;
  int wave;
  int part = 0;
  String? voice;
  double gain = 1;
  Sound(this.start, this.end, this.tone, {this.drum = false, this.wave = 0});
}

class Music {
  final events = <Sound>[];
  final points = <(double, String)>[];
  double beats = 0;
  int unknown = 0;
  final Tuning tuning;
  double get seconds => beats * 60 / tuning.bpm;
  Music(List<JeongganScore> pages, this.tuning,
      {int page = 0,
      int? column,
      int? row,
      bool single = false,
      int? solo,
      bool sharedRhythm = true}) {
    if (pages.any((p) => p.ensemble)) {
      for (int i = page; i < pages.length; i++) {
        final s = pages[i];
        // Continue sustained notes across page breaks while the ensemble is unchanged.
        var last = i;
        while (!single &&
            last + 1 < pages.length &&
            pages[last + 1].voices.join('|') == s.voices.join('|')) {
          last++;
        }

        final selected = solo != null && solo >= 0 && solo < s.partCount
            ? [solo]
            : List.generate(s.partCount, (j) => j);
        double duration = 0;
        for (final k in selected) {
          final voice = s.ensemble ? s.voices[k] : tuning.voice;
          final part = Music(
              [
                for (int page = i; page <= last; page++)
                  pages[page].singlePart(k)
              ],
              Tuning(
                  hz: tuning.hz,
                  bpm: tuning.bpm,
                  voice: voice,
                  drums: tuning.drums),
              sharedRhythm: k == selected.first,
              column: i == page ? column : null,
              row: i == page ? row : null,
              single: single);
          duration = part.beats;
          if (k == selected.first)
            points.addAll(part.points.map((p) => (
                  p.$1 + beats,
                  p.$2.replaceFirstMapped(
                      RegExp(r'^(\d+)쪽'), (m) => '${i + int.parse(m[1]!)}쪽')
                )));
          for (final e in part.events) {
            events.add(Sound(e.start + beats, e.end + beats, e.tone,
                drum: e.drum, wave: e.wave)
              ..voice = voice
              ..part = k
              ..gain = (e.drum ? 1 : 1 / m.sqrt(selected.length)));
          }
          unknown += part.unknown;
        }
        beats += duration;
        i = last;
        if (single) break;
      }
      events.sort((a, b) => a.start.compareTo(b.start));
      return;
    }
    Sound? held;
    int drumCode(String s) =>
        ['\ue011', '\ue012', '\ue013', '\ue014', '\ue015', '\ue016'].indexOf(s);
    void strike(String s, double at) {
      final code = drumCode(s);
      if (code >= 0 && tuning.drums)
        events.add(Sound(at, at + .28, code, drum: true));
    }

    for (int p = page; p < pages.length; p++) {
      final score = pages[p];
      for (int c = p == page ? column ?? 0 : 0; c < score.columns; c++) {
        final mark = score.style.meters[c];
        final count = mark?.fold<int>(0, (a, b) => a + b) ?? score.rows;
        for (int r = (p == page && c == column) ? row ?? 0 : 0;
            r < count;
            r++) {
          points.add((beats, '${p + 1}쪽 · ${c + 1}각 · ${r + 1}정간'));
          if (sharedRhythm)
            for (final track in score.style.rhythms) {
              strike(track[r] ?? '', beats);
            }
          var side = 0;
          for (final g in score.gapMarks) {
            if ((g.lane == c + 1 ||
                    (c % score.perLine == 0 &&
                        g.lane <= 0 &&
                        (-g.lane) ~/ 2 == c ~/ score.perLine)) &&
                r >= g.row &&
                r < g.row + g.span &&
                (g.isWave || g.symbol.name.contains('요성')))
              side = g.symbol.name.contains('겹') ? 2 : 1;
          }
          for (final t in score.cells[r][c].timeline()) {
            final at = beats + t.start.numerator / t.start.denominator;
            final end = at + t.duration.numerator / t.duration.denominator;
            final n = t.note, s = n.text.trim();
            int wave = side;
            for (final o in n.ornaments) {
              strike(o.text, at);
              if (o.name.contains('요성')) wave = o.name.contains('겹') ? 2 : 1;
            }
            if (s == '－' || s == '-' || s == '—') {
              if (held != null) {
                held.end = end;
                held.wave = m.max(held.wave, wave);
              }
              continue;
            }
            held = null;
            final key = pitch(s);
            if (key != null) {
              held = Sound(at, end, key, wave: wave);
              events.add(held);
            } else if (drumCode(s) >= 0) {
              strike(s, at);
            } else if (s.isNotEmpty && s != '△') {
              unknown++;
            }
          }
          beats++;
        }
        if (single) return;
      }
    }
  }
}

class Bank {
  final Map<int, Int16List> samples;
  const Bank(this.samples);
}

Uint8List audio(Music music, Bank bank) {
  final t = music.tuning, unit = sampleRate * 60 / t.bpm;
  final length = (music.beats * unit).round();
  if (length > sampleRate * 900) throw StateError('15분 이내의 구간을 선택하세요.');
  final out = Uint8List(44 + length * 2), v = ByteData.sublistView(out);
  void ascii(int i, String s) => out.setAll(i, s.codeUnits);
  void put(int i, int n) => v.setUint32(i, n, Endian.little);
  ascii(0, 'RIFF');
  put(4, out.length - 8);
  ascii(8, 'WAVEfmt ');
  put(16, 16);
  put(20, 65537);
  put(24, sampleRate);
  put(28, sampleRate * 2);
  put(32, 1048578);
  ascii(36, 'data');
  put(40, length * 2);
  final random = m.Random(92);
  for (final e in music.events) {
    final start = (e.start * unit).round();
    final stop =
        m.min(length, e.drum ? start + sampleRate : (e.end * unit).round());
    final freq = t.frequency(e.tone);
    final target = 69 + 12 * m.log(freq / 440) / m.ln2;
    final voice = e.voice ?? t.voice;
    final offset = voiceOffsets[voice] ?? 0;
    final sustained =
        !const {'가야금', '산조가야금', '정악거문고', '양금', '순음'}.contains(voice);
    int? key;
    if (e.drum) {
      key = 300 + e.tone;
    } else if (voice != '순음') {
      for (final k in bank.samples.keys) {
        if (k >= offset &&
            k < offset + 128 &&
            (key == null ||
                (k - offset - target).abs() < (key - offset - target).abs()))
          key = k;
      }
    }
    final sample = bank.samples[key];
    final ratio = sample == null || e.drum
        ? 1.0
        : freq / (440 * m.pow(2, (key! - offset - 69) / 12));
    double phase = 0;
    for (int i = start; i < stop; i++) {
      final x = (i - start) / sampleRate;
      final vib = e.wave == 0
          ? 1.0
          : 1 + .017 * e.wave * m.min(1.0, x * 6) * m.sin(2 * m.pi * 4.8 * x);
      double y;
      if (sample != null) {
        final last = sample.length - 1;
        if (phase >= last) break;
        final j = phase.floor();
        y = (sample[j] + (sample[j + 1] - sample[j]) * (phase - j)) / 32768;
        if (!e.drum && sustained && last > 4000) {
          final a = (last * .45).floor(),
              b = (last * .85).floor(),
              fade = (last * .09).floor();
          if (phase >= b - fade) {
            final u = (phase - b + fade) / fade;
            y = y * (1 - u) +
                sample[a + (phase - b + fade).floor()] / 32768 * u;
          }
          phase += ratio * vib;
          if (phase >= b) phase -= b - a - fade;
        } else {
          phase += ratio * vib;
        }
      } else if (e.drum) {
        final low = e.tone < 2;
        final hit = x %
            (e.tone == 4
                ? .072
                : e.tone == 3
                    ? .096
                    : 2);
        y = (m.sin(6.283185 * (low ? 115 : 265) * hit) * .58 +
                (random.nextDouble() - .5) * .75) *
            m.exp(-hit * (low ? 14 : 33)) *
            m.exp(-x * (e.tone == 4 ? 4 : 9));
      } else {
        phase += 2 * m.pi * freq * vib / sampleRate;
        y = m.sin(phase) * .68;
        if (!sustained && voice != '순음')
          y = (y + .19 * m.sin(2 * phase) + .1 * m.sin(3 * phase)) *
              m.exp(-3.2 * x);
        if (sustained)
          y += .14 * m.sin(2 * phase) +
              .09 * m.sin(3 * phase) +
              .03 * (random.nextDouble() - .5);
      }
      final env = m.min(
          1.0,
          m.min(
              (i - start) /
                  (e.drum
                      ? 10
                      : sustained
                          ? 320
                          : 52),
              (stop - i) / 210));
      final pos = 44 + i * 2;
      v.setInt16(
          pos,
          (v.getInt16(pos, Endian.little) +
                  y * env * e.gain * (e.drum ? 12800 : 20800))
              .round()
              .clamp(-32767, 32767),
          Endian.little);
    }
  }
  return out;
}

Uint8List midi(Music music) {
  const ppq = 2160;
  final t = music.tuning, tempo = (60000000 / music.tuning.bpm).round();
  final base = 69 + 12 * m.log(t.hz / 440) / m.ln2;
  final bend = (8192 + 4096 * (base - base.round())).round();
  final events = <(int, int, List<int>)>[];
  void add(double at, int order, List<int> data) =>
      events.add(((at * ppq).round(), order, data));
  add(0, 0, [255, 81, 3, tempo >> 16, (tempo >> 8) & 255, tempo & 255]);
  const programs = {
    '가야금': 107,
    '산조가야금': 107,
    '해금': 110,
    '향피리': 68,
    '태평소': 111,
    '정악아쟁': 42,
    '정악거문고': 106,
    '단소': 75,
    '소금': 72,
    '양금': 15,
    '순음': 80
  };
  final active = <int, String>{};
  for (final e in music.events) {
    final n = e.drum
        ? [36, 41, 38, 37, 40, 39][e.tone]
        : (base.round() + e.tone).clamp(0, 127);
    final ch = e.drum ? 9 : e.part, voice = e.voice ?? t.voice;
    if (!e.drum && active[ch] != voice) {
      active[ch] = voice;
      add(e.start, 2, [192 + ch, programs[voice] ?? 73]);
      add(e.start, 2, [224 + ch, bend & 127, bend >> 7]);
    }
    add(e.start, 5, [144 + ch, n, 90]);
    add(m.min(e.end, music.beats), 1, [128 + ch, n, 0]);
  }
  add(music.beats, 7, [255, 47, 0]);
  events.sort(
      (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
  final bytes = <int>[];
  int prev = 0;
  for (final e in events) {
    var n = e.$1 - prev;
    prev = e.$1;
    final d = [n & 127];
    while ((n >>= 7) > 0) {
      d.add(128 | (n & 127));
    }
    bytes
      ..addAll(d.reversed)
      ..addAll(e.$3);
  }
  final l = bytes.length;
  return Uint8List.fromList([
    ...'MThd'.codeUnits,
    0,
    0,
    0,
    6,
    0,
    0,
    0,
    1,
    ppq >> 8,
    ppq & 255,
    ...'MTrk'.codeUnits,
    l >> 24,
    l >> 16,
    l >> 8,
    l,
    ...bytes
  ]);
}

bool usesBank(Music score) =>
    score.events.any((e) => e.drum || (e.voice ?? score.tuning.voice) != '순음');

/// Append source attribution to the exported RIFF file without changing the PCM.
Uint8List creditedWave(Uint8List wave, [Music? score]) {
  final voices = <String>{};
  if (score != null)
    for (final e in score.events) {
      final voice = e.voice ?? score.tuning.voice;
      if (e.drum) {
        voices.add('장구');
      } else if (voice != '순음') {
        voices.add(voiceLabels[voice] ?? voice);
      }
    }

  final note = utf8.encode(
      '국립국악원 〈국악기 디지털 음원〉 단음 (2020년 누리집 개설) · ${voices.join(", ")} · 발췌·조율·음량 조정 · 공공누리 제1유형 · National Gugak Center, edited samples, KOGL Type 1 · https://www.gugak.go.kr/digitaleum/front/monotone/list.do');
  final size = note.length + 1;
  final i = wave.length;
  final b = Uint8List(i + 20 + size + size % 2)
    ..setAll(0, wave)
    ..setAll(i, 'LIST'.codeUnits)
    ..setAll(i + 8, 'INFOICMT'.codeUnits)
    ..setAll(i + 20, note);
  final v = ByteData.sublistView(b);
  v.setUint32(4, b.length - 8, Endian.little);
  v.setUint32(i + 4, b.length - i - 8, Endian.little);
  v.setUint32(i + 16, size, Endian.little);
  return b;
}
