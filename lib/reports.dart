import 'language.dart';
import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'appearance.dart';

// Override in a release build with --dart-define=MONUN_SUPPORT=...
const recipient = String.fromEnvironment('MONUN_SUPPORT',
    defaultValue: '');
final problems = <String>[];
void recordProblem(String action, Object e) {
  if (problems.length >= 8) problems.removeAt(0);
  problems.add(
      '${DateTime.now().toIso8601String().substring(0, 19)}  $action  ${e.runtimeType}');
}

String mimeData(List<int> data) => RegExp('.{1,76}')
    .allMatches(base64Encode(data))
    .map((e) => e[0]!)
    .join('\r\n');
Uint8List draft(String subject, String body, Uint8List? picture) {
  final boundary = 'monun-${DateTime.now().microsecondsSinceEpoch}';
  final kind = picture?.first == 137 ? 'png' : 'jpeg';
  return utf8.encode([
    'X-Unsent: 1',
    'To: $recipient',
    'Subject: =?UTF-8?B?${base64Encode(utf8.encode(subject))}?=',
    'MIME-Version: 1.0',
    'Content-Type: multipart/mixed; boundary="$boundary"',
    '',
    '--$boundary',
    'Content-Type: text/plain; charset=UTF-8',
    'Content-Transfer-Encoding: base64',
    '',
    mimeData(utf8.encode(body)),
    if (picture != null) ...[
      '--$boundary',
      'Content-Type: image/$kind; name="screen.$kind"',
      'Content-Disposition: attachment; filename="screen.$kind"',
      'Content-Transfer-Encoding: base64',
      '',
      mimeData(picture)
    ],
    '--$boundary--',
    ''
  ].join('\r\n'));
}

Future<void> report(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _Report());

class _Report extends StatefulWidget {
  const _Report();
  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  static const channel = MethodChannel('monun/audio');
  String category = '오류 제보', message = '', notice = '';
  bool logs = false, info = true, review = false;
  Uint8List? image;
  String get subject => '[MONUN] ${tr(category)}';
  String get body => [
        message.trim(),
        if (info)
          '\n${tr('모눈')} $studioVersion · ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
        if (logs && problems.isNotEmpty)
          '\n${tr('최근 오류')}\n${problems.join("\n")}'
      ].join('\n');
  void notify(String s) {
    if (mounted) setState(() => notice = s);
  }

  Future<void> run(String action) async {
    try {
      if (action == 'picture') {
        final data = await channel.invokeMethod<Uint8List>('picture');
        if (!mounted || data == null) return;
        if (data.length < 8 ||
            data.length > 8388608 ||
            !(data.first == 137 &&
                    data[1] == 80 &&
                    data[2] == 78 &&
                    data[3] == 71 ||
                data.first == 255 && data[1] == 216))
          throw const FormatException();
        setState(() {
          image = data;
          notice = '첨부할 화면에 개인정보가 없는지 확인하세요.';
        });
        return;
      }
      if (action == 'copy') {
        await Clipboard.setData(
            ClipboardData(text: '$recipient\n$subject\n$body'));
        notify('메일 주소와 본문을 복사했습니다.');
        return;
      }
      if (action == 'eml') {
        final ok = await channel.invokeMethod<bool>(
            'eml', draft(subject, body, image));
        notify(ok == true
            ? '메일 초안을 저장했습니다. 메일 앱에서 열어 받는 사람을 확인한 뒤 보내세요.'
            : '저장을 취소했습니다.');
        return;
      }
      final uri =
          'mailto:$recipient?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
      if (uri.length > 1900) {
        notify('내용이 길어 메일 초안 저장 또는 복사를 이용해 주세요.');
        return;
      }
      final ok = await channel.invokeMethod<bool>('mail', uri);
      notify(ok == true
          ? '메일 앱에서 내용을 확인한 뒤 보내기를 눌러 주세요.'
          : '기본 메일 앱이 없습니다. 복사하거나 초안을 저장하세요.');
    } catch (e) {
      notify(action == 'picture'
          ? '8MB 이하의 PNG 또는 JPG를 선택하세요.'
          : '메일 앱을 열거나 저장하지 못했습니다. 본문 복사를 이용해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          scrollable: true,
          title: Text(tr('오류 제보 및 의견 보내기')),
          content: SizedBox(
              width: 465,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SelectableText(tr('받는 사람  $recipient')),
                    const SizedBox(height: 12),
                    if (!review) ...[
                      Wrap(spacing: 6, children: [
                        for (final v in ['오류 제보', '기능 제안', '사용 불편'])
                          ChoiceChip(
                              label: Text(tr(v)),
                              selected: category == v,
                              showCheckmark: false,
                              onSelected: (_) => setState(() => category = v))
                      ]),
                      const SizedBox(height: 10),
                      TextFormField(
                          key: const ValueKey('report-body'),
                          initialValue: message,
                          onChanged: (v) => setState(() => message = v),
                          minLines: 4,
                          maxLines: 9,
                          maxLength: 3000,
                          decoration: InputDecoration(
                              hintText: trMaybe(
                                  '어떤 작업 중에 무슨 일이 있었나요?\n원하시는 동작도 함께 적어 주세요.'),
                              border: OutlineInputBorder())),
                      CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: info,
                          onChanged: (v) => setState(() => info = v!),
                          title: Text(tr('모눈 버전과 운영체제 정보 포함'))),
                      CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: logs,
                          onChanged: problems.isEmpty
                              ? null
                              : (v) => setState(() => logs = v!),
                          title: Text(
                              tr('이번 실행의 오류 기록 포함 (${problems.length}건)'))),
                      if (image == null)
                        TextButton.icon(
                            onPressed: () => run('picture'),
                            icon: const Icon(Icons.attach_file),
                            label: Text(tr('화면 이미지 첨부 · 8MB 이하'))),
                    ] else ...[
                      Text(subject,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      SelectableText(body)
                    ],
                    if (image != null) ...[
                      Image.memory(image!,
                          height: 105,
                          cacheHeight: 210,
                          errorBuilder: (_, __, ___) =>
                              Text(tr('이미지 미리보기 불가'))),
                      if (!review)
                        TextButton(
                            onPressed: () => setState(() => image = null),
                            child: Text(tr('첨부 삭제')))
                    ],
                    Text(
                        tr(image == null
                            ? '악보는 자동으로 첨부되지 않습니다. 메일 앱에서 직접 보내야 접수됩니다.'
                            : '첨부파일을 포함하려면 메일 초안(.eml)을 저장하고 지원되는 메일 앱에서 열어 보내세요. 복사 시 본문만 포함됩니다.'),
                        style: Theme.of(context).textTheme.bodySmall),
                    if (notice.isNotEmpty)
                      Text(tr(notice),
                          style: const TextStyle(fontWeight: FontWeight.bold))
                  ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context), child: Text(tr('닫기'))),
            if (!review)
              FilledButton(
                  onPressed: message.trim().isEmpty
                      ? null
                      : () => setState(() {
                            review = true;
                            notice = '';
                          }),
                  child: Text(tr('내용 확인')))
            else ...[
              TextButton(
                  onPressed: () => setState(() {
                        review = false;
                        notice = '';
                      }),
                  child: Text(tr('수정'))),
              TextButton(onPressed: () => run('copy'), child: Text(tr('복사'))),
              TextButton(onPressed: () => run('eml'), child: Text(tr('초안 저장'))),
              if (image == null)
                FilledButton(
                    onPressed: () => run('mail'), child: Text(tr('메일 앱 열기')))
            ]
          ]);
}
