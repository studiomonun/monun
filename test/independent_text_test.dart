import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/text_tools.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Copy is independent, stays on paper and loses template role', () {
    final p = PageStyle();
    final a = CaptionBox('가사', .9, .7, .1, .3)
      ..role = '악곡명란'
      ..ink = 0xff123456;
    p.boxes.add(a);
    final i =
        p.editBox(0, CaptionBox.read(a.toJson())..text = '사설', 'duplicate');
    final b = p.clone().boxes[i];
    expect(a.text, '가사');
    expect(b.text, '사설');
    expect(b.role, '');
    expect(b.ink, a.ink);
    expect(b.x, lessThan(a.x));
    expect(b.y, lessThan(a.y));
  });
  test('Layer order survives save and restore', () {
    final p = PageStyle();
    final a = p.newCaption('가'), b = p.newCaption('나');
    p.boxes.addAll([a, b]);
    expect(p.editBox(0, a, 'front'), 1);
    expect(p.clone().boxes.last.text, '가');
    expect(p.editBox(1, a, 'back'), 0);
    expect(p.clone().boxes.first.text, '가');
  });
  testWidgets('Center and duplicate using the shared dialog', (t) async {
    final b = CaptionBox('청산리', 0, 0, .2, .4);
    String? result;
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      result = await editCaption(context, b, creating: false);
                    },
                    child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('지면 중앙으로'));
    await t.pumpAndSettle();
    expect(b.x, .4);
    expect(b.y, .3);
    await t.tap(find.text('복제 및 순서 ▾'));
    await t.pumpAndSettle();
    await t.tap(find.text('독립 텍스트로 복제'));
    await t.pumpAndSettle();
    expect(result, 'duplicate');
  });
}
