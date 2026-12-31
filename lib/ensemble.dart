import 'language.dart';
import 'package:material_ui/material_ui.dart';
import 'score_model.dart';

const ensembles = <String, List<String>>{
  '독주보': [],
  '이중주': ['대금', '가야금'],
  '삼중주': ['대금', '해금', '가야금'],
  '관악 합주': ['향피리', '대금', '해금', '정악아쟁'],
  '현악 합주': ['가야금', '정악거문고', '해금', '정악아쟁'],
  '관현 합주': ['향피리', '대금', '해금', '가야금', '정악거문고', '정악아쟁'],
};
typedef EnsembleChoice = ({List<String> voices, List<String?> names});

Future<EnsembleChoice?> chooseEnsemble(
    BuildContext context, List<String> old, {List<String?>? oldNames}) async {
  var voices = List.of(old);
  var names = List<String?>.generate(old.length, (i) =>
      oldNames != null && i < oldNames.length ? oldNames[i] : null);
  final history = <EnsembleChoice>[], redo = <EnsembleChoice>[];
  int revision = 0;
  EnsembleChoice snapshot() => (voices: List.of(voices), names: List.of(names));
  void restore(EnsembleChoice choice) {
    voices = choice.voices; names = choice.names; revision++;
  }
  return showDialog<EnsembleChoice>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
            void change(List<String> next, {List<String?>? labels, bool reset = true}) => refresh(() {
                  history.add(snapshot());
                  redo.clear();
                  voices = next;
                  names = labels ?? List<String?>.filled(next.length, null);
                  if (reset) revision++;
                });
            return AlertDialog(
                scrollable: true,
                title: Row(children: [
                  Expanded(child: Text(tr('악보 형식'))),
                  IconButton(
                      tooltip: trMaybe('실행 취소'),
                      onPressed: history.isEmpty
                          ? null
                          : () => refresh(() {
                                redo.add(snapshot());
                                restore(history.removeLast());
                              }),
                      icon: const Icon(Icons.undo)),
                  IconButton(
                      tooltip: trMaybe('다시 실행'),
                      onPressed: redo.isEmpty
                          ? null
                          : () => refresh(() {
                                history.add(snapshot());
                                restore(redo.removeLast());
                              }),
                      icon: const Icon(Icons.redo))
                ]),
                content: SizedBox(
                    width: 455,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('독주보 또는 총보를 선택하세요.')),
                          const SizedBox(height: 10),
                          Wrap(spacing: 7, runSpacing: 5, children: [
                            for (final e in ensembles.entries)
                              ChoiceChip(
                                  key: ValueKey('ensemble-${e.key}'),
                                  label: Text(tr(e.key)),
                                  showCheckmark: false,
                                  selected:
                                      voices.join('|') == e.value.join('|'),
                                  onSelected: (selected) {
                                    // Reselecting the active preset must not clear
                                    // user-defined labels (including explicit blanks).
                                    if (selected) change(List.of(e.value));
                                  })
                          ]),
                          if (voices.isNotEmpty) ...[
                            const Divider(height: 26),
                            Text(tr('오른쪽부터 같은 박에 연주합니다.')),
                            for (int i = 0; i < voices.length; i++)
                              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(children: [
                                SizedBox(
                                    width: 65, child: Text(tr('${i + 1}파트'))),
                                Expanded(
                                    child: DropdownButton<String>(
                                        key: ValueKey('ensemble-voice-$i'),
                                        value: voices[i],
                                        isExpanded: true,
                                        items: [
                                          for (final item
                                              in voiceLabels.entries)
                                            DropdownMenuItem(
                                                value: item.key,
                                                child: Text(tr(item.value)))
                                        ],
                                        onChanged: (v) {
                                          if (v != null)
                                            change(List.of(voices)..[i] = v, labels: List.of(names));
                                        })),
                              ]),
                              TextFormField(
                                key: ValueKey('ensemble-name-$i-$revision'),
                                initialValue: names[i] ?? voices[i],
                                maxLength: 48,
                                decoration: InputDecoration(
                                  labelText: tr('표시 악기명'),
                                  counterText: '',
                                ),
                                onChanged: (value) => change(List.of(voices),
                                    labels: List.of(names)..[i] = value, reset: false),
                              ),
                              const SizedBox(height: 8),
                              ]),
                            Wrap(children: [
                              TextButton.icon(
                                  onPressed: voices.length >= 6
                                      ? null
                                      : () => change([...voices, '해금'], labels: [...names, null]),
                                  icon: const Icon(Icons.add),
                                  label: Text(tr('파트 추가'))),
                              TextButton(
                                  onPressed: voices.length <= 2
                                      ? null
                                      : () => change(
                                          voices.sublist(0, voices.length - 1), labels: names.sublist(0, names.length - 1)),
                                  child: Text(tr('마지막 파트 빼기')))
                            ]),
                            Text(tr('정간과 대강은 공유하고, 음과 시김새는 파트마다 입력합니다.'))
                          ],
                        ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(tr('취소'))),
                  FilledButton(
                      key: const ValueKey('ensemble-apply'),
                      onPressed: () => Navigator.pop(ctx, snapshot()),
                      child: Text(tr('적용')))
                ]);
          }));
}
