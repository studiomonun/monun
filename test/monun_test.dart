import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeongganbo_studio/document_model.dart';
import 'package:jeongganbo_studio/notation.dart';
import 'package:jeongganbo_studio/export.dart';
import 'package:jeongganbo_studio/hangul.dart';
import 'package:jeongganbo_studio/output_formats.dart';
import 'package:jeongganbo_studio/reports.dart';
import 'package:jeongganbo_studio/documents_screen.dart';
import 'entry_test.dart' show setup, by;
import 'commands_test.dart' show cmd, Store;

void main() {
  test('five registers accept both names for all pitches', () {
    expect(registerNames, ['배탁성', '탁성', '중성', '청성', '중청성']);
    for (var i = 0; i < 5; i++) {
      for (var j = 0; j < 12; j++) {
        for (final p in [
          registerNames[i],
          ['하배성', '배성', '정성', '청성', '중청성'][i]
        ]) {
          expect(parseNotes(p + names[j]), [registers[i][j]]);
        }
      }
    }
  });
  test('ranges avoid duplicates, preserve order and reject invalid input', () {
    expect(pageRange('2-4, 1, 4', 5), [1, 2, 3, 0]);
    for (final s in ['', '0', '1-6', '2-1', '1,,2', '1-2-3'])
      expect(() => pageRange(s, 5), throwsFormatException);
  });
  test('HWPX orientation and image sizing', () {
    for (final landscape in [true, false]) {
      final p = PaperSpec(landscape: landscape);
      final source =
          utf8.decode(hwpx(p, '연습 <1>', [bytes('test')]), allowMalformed: true);
      expect(source,
          contains(landscape ? 'landscape="NARROWLY"' : 'landscape="WIDELY"'));
      expect(
          source,
          contains(
              '<hp:orgSz width="${(p.width * 100).round()}" height="${(p.height * 100).round()}"'));
      expect(source, contains('연습 &lt;1&gt;'));
    }
  });
  test('HWPX signature, PDF and ZIP headers, jpeg density', () {
    final b = Uint8List.fromList([
      255,
      216,
      255,
      224,
      0,
      16,
      74,
      70,
      73,
      70,
      0,
      1,
      1,
      0,
      0,
      1,
      0,
      1,
      0,
      0,
      255,
      217
    ]);
    expect(jpgDensity(b, 600).sublist(13, 18), [1, 2, 88, 2, 88]);
    expect(crc(bytes('123456789')), 0xcbf43926);
    expect(ascii.decode(hwpx(const PaperSpec(), '가&나', [b]).sublist(38, 57)),
        'application/hwp+zip');
    expect(
        ascii.decode(
            pdf(const PaperSpec(), [(1, 1, compressPage(Uint8List(4)))])
                .sublist(0, 5)),
        '%PDF-');
  });
  test('mail preview contains only selected details and attachment', () {
    expect(
        utf8.decode(draft('제보', '내용', null)), isNot(contains('attachment;')));
    final text =
        utf8.decode(draft('제보', '내용', Uint8List.fromList([137, 80, 78, 71])));
    expect(text, contains('To: $recipient'));
    expect(text, contains('screen.png'));
    expect(text, contains('X-Unsent: 1'));
  });
  test('anchored title widths follow layout; independent titles stay put', () {
    final s = PageStyle.blank()
      ..outer = .12
      ..inner = .1;
    final b = s.newCaption('악곡')
      ..role = '악곡명란'
      ..x = s.x + s.width * .78
      ..w = s.width * .1;
    s.boxes.add(b);
    s.setOuterWidth(.18);
    s.setInnerWidth(.13);
    expect(b.x + b.w, closeTo(s.x + s.width * .82, .0001));
    b.x = .33;
    s.setOuterWidth(.21);
    expect(b.x, .33);
    expect(PageStyle.read(s.toJson()).boxes.single.text, '악곡');
  });
  testWidgets('Export shortcut, range guard, every format, and project reopen',
      (t) async {
    await setup(t);
    await cmd(t, LogicalKeyboardKey.keyE);
    expect(find.byType(ExportWindow), findsOneWidget);
    for (final f in types.keys) {
      await t.tap(by('export-$f'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('범위 지정'));
    await t.pumpAndSettle();
    await t.tap(by('export-save'));
    await t.pumpAndSettle();
    expect(find.textContaining('범위를 입력하세요'), findsOneWidget);
    await t.tap(find.text('전체'));
    await t.pumpAndSettle();
    Uint8List? raw;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(desktop, (c) async {
      if (c.method == 'monun') {
        raw = c.arguments as Uint8List;
        return true;
      }
      if (c.method == 'project') return raw;
      return null;
    });
    await t.tap(by('export-save'));
    await t.pumpAndSettle();
    expect(readProject(raw!, null).pages.first.cells[0][0].children.length, 3);
    final store = Store();
    await t.pumpWidget(
        MaterialApp(key: UniqueKey(), home: DocumentsScreen(store: store)));
    await t.pumpAndSettle();
    await cmd(t, LogicalKeyboardKey.keyO);
    expect(store.data.documents.length, 1);
    expect(store.data.documents.first.id, isNot('abc'));
  });
  testWidgets(
      'Feedback review requires explicit handoff and encodes Korean content',
      (t) async {
    await setup(t);
    String? mail;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(desktop, (c) async {
      if (c.method == 'mail') mail = c.arguments as String;
      return true;
    });
    await t.sendKeyEvent(LogicalKeyboardKey.f1);
    await t.pumpAndSettle();
    await t.tap(by('feedback'));
    await t.pumpAndSettle();
    await t.enterText(by('report-body'), '기호 & 박자');
    await t.pumpAndSettle();
    await t.tap(find.text('내용 확인'));
    await t.pumpAndSettle();
    expect(mail, isNull);
    await t.tap(find.text('메일 앱 열기'));
    await t.pumpAndSettle();
    expect(Uri.parse(mail!).path, recipient);
    expect(Uri.parse(mail!).queryParameters['body'], startsWith('기호 & 박자'));
  });
}
