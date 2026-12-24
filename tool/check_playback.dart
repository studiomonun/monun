import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import '../lib/music.dart';
import '../lib/score_model.dart';

void main(List<String> args) {
  final out = Directory(args.isEmpty ? 'build/audio-check' : args.first)
    ..createSync(recursive: true);
  final keys =
      jsonDecode(File('assets/sounds/index.json').readAsStringSync()) as List;
  final bank = Bank({
    for (final k in keys)
      k: Int16List.view(File('assets/sounds/$k.pcm').readAsBytesSync().buffer)
  });
  if (bank.samples.length != 148 ||
      bank.samples.values.any((sample) => sample.isEmpty))
    throw StateError('missing samples');
  for (final hz in [eb4, c4, 300.0]) {
    final s = JeongganScore.empty(rows: 2, columns: 1);
    s.cells[0][0].text = '黃';
    s.cells[1][0].text = '－';
    File('${out.path}/test${hz.round()}.wav')
        .writeAsBytesSync(audio(Music([s], Tuning(hz: hz, bpm: 60)), bank));
  }
  final s = JeongganScore.empty(rows: 12, columns: 2, title: '모눈 재생 연습');
  final bars = [
    ['黃', '－', '太', '仲', '林', '－', '南', '林', '仲', '太', '黃', '－'],
    ['黃', '仲', '林', '南', '潢', '－', '南', '林', '仲', '太', '黃', '－']
  ];
  for (var c = 0; c < 2; c++)
    for (var i = 0; i < 12; i++) s.cells[i][c].text = bars[c][i];
  s.cells[3][0] = arrange(
      '1/23/4', ['仲', '太', '仲', '林'].map((v) => BeatNode(text: v)).toList());
  s.cells[4][1].ornaments
      .add(const Ornament(id: 'tteoi_e0c0', name: '요성표', text: '\ue0c0'));
  s.style.groups = [3, 3, 3, 3];
  s.style.rhythms.add({
    0: '\ue011',
    3: '\ue012',
    5: '\ue013',
    6: '\ue012',
    9: '\ue014',
    11: '\ue013'
  });
  final score = Music([s], const Tuning(bpm: 112));
  final a = audio(score, bank);
  final b =
      audio(Music([s], const Tuning(voice: '가야금', bpm: 112, hz: c4)), bank);
  final pair =
      Uint8List.fromList([...a, ...List.filled(sampleRate, 0), ...b.skip(44)]);
  final v = ByteData.sublistView(pair);
  v.setUint32(4, pair.length - 8, Endian.little);
  v.setUint32(40, pair.length - 44, Endian.little);
  File('${out.path}/Monun_R7.wav').writeAsBytesSync(creditedWave(pair));
  File('${out.path}/Monun_R7.mid').writeAsBytesSync(midi(score));
  File('${out.path}/example.json').writeAsStringSync(jsonEncode(s.toJson()));
  print(
      'verified ${keys.length} samples · ${score.events.length} events · ${score.seconds}s');
}
