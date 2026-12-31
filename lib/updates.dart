import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'appearance.dart';
import 'language.dart';

const _repository = 'https://github.com/studiomonun/monun';
const _api = 'https://api.github.com/repos/studiomonun/monun/releases?per_page=50';

/// Only the beta channel of our own repository is eligible. Compare numbers,
/// not strings; Linux previews precede the full release of the same version.
List<int>? betaVersion(String tag) {
  final match = RegExp(r'^v(\d+)\.(\d+)\.(\d+)-beta\.(\d+)(?:\.(\d+))?(?:-linux\.(\d+))?$').firstMatch(tag);
  if (match == null) return null;
  return [for (var i = 1; i <= 5; i++) int.parse(match.group(i) ?? '0'),
    match.group(6) == null ? 1 : 0, int.parse(match.group(6) ?? '0')];
}
int compareBeta(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return a[i].compareTo(b[i]);
  }
  return 0;
}

String? installerSuffix(Abi abi) => switch (abi) {
  Abi.macosArm64 => '-macOS-Apple-Silicon.dmg',
  Abi.macosX64 => '-macOS-Intel.dmg',
  Abi.windowsX64 => '-Windows-x64-Setup.exe',
  Abi.linuxX64 => '-Linux-x64.deb',
  _ => null,
};

class UpdateCandidate {
  final String tag, name, notes;
  final Uri download, checksum;
  final String? digest;
  const UpdateCandidate(this.tag, this.name, this.notes, this.download,
      this.checksum, this.digest);
}

/// Never accept an arbitrary asset URL, draft, wrong architecture or a release
/// without a matching checksum sidecar, even if its version is higher.
UpdateCandidate? chooseUpdate(Object? data, String current, Abi abi) {
  final version = betaVersion(current), suffix = installerSuffix(abi);
  if (version == null || suffix == null || data is! List) return null;
  UpdateCandidate? best;
  var latest = version;
  for (final release in data) {
    if (release is! Map || release['draft'] != false ||
        release['prerelease'] != true || release['tag_name'] is! String) continue;
    final tag = release['tag_name'] as String;
    final v = betaVersion(tag);
    if (v == null || compareBeta(v, latest) <= 0) continue;
    final name = 'MONUN-$tag$suffix';
    final assets = release['assets'];
    if (assets is! List) continue;
    Map? asset, checksum;
    for (final a in assets) {
      if (a is! Map || a['state'] != 'uploaded') continue;
      if (a['name'] == name) asset = a;
      if (a['name'] == '$name.sha256') checksum = a;
    }
    final url = '$_repository/releases/download/$tag/$name';
    if (asset == null || checksum == null ||
        asset['browser_download_url'] != url ||
        checksum['browser_download_url'] != '$url.sha256') continue;
    final digest = asset['digest'];
    best = UpdateCandidate(tag, name,
        (release['body'] is String ? release['body'] as String : ''),
        Uri.parse(url), Uri.parse('$url.sha256'), digest is String ? digest : null);
    latest = v;
  }
  return best;
}

String checksumFor(String text, String name) {
  final lines = text.trim().split(RegExp(r'\r?\n'));
  if (lines.length != 1) throw const FormatException('invalid checksum');
  final match = RegExp(r'^([0-9a-fA-F]{64})[ \t]+\*?(.+)$').firstMatch(lines.single);
  if (match == null || match.group(2) != name)
    throw const FormatException('invalid checksum');
  return match.group(1)!.toLowerCase();
}

class UpdateService {
  final HttpClient _http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  static const _allowedHosts = {'api.github.com', 'github.com',
    'release-assets.githubusercontent.com', 'objects.githubusercontent.com'};
  Future<HttpClientResponse> _get(Uri uri) async {
    for (int i = 0; i < 6; i++) {
      if (uri.scheme != 'https' || !_allowedHosts.contains(uri.host) ||
          uri.userInfo.isNotEmpty || (uri.hasPort && uri.port != 443)) {
        throw const FormatException('untrusted download');
      }
      final request = await _http.getUrl(uri);
      request.followRedirects = false;
      request.headers.set('User-Agent', 'MONUN/$studioVersion');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      await response.drain<void>().timeout(const Duration(seconds: 10));
      if (response.statusCode < 300 || response.statusCode >= 400 || location == null)
        throw HttpException('HTTP ${response.statusCode}');
      uri = uri.resolve(location);
    }
    throw const HttpException('too many redirects');
  }

  Future<String> _text(Uri uri, int limit) async {
    final response = await _get(uri);
    final data = <int>[];
    await for (final chunk in response.timeout(const Duration(seconds: 15))) {
      if (data.length + chunk.length > limit) throw const FormatException('too large');
      data.addAll(chunk);
    }
    return utf8.decode(data);
  }
  Future<UpdateCandidate?> check() async => chooseUpdate(
      jsonDecode(await _text(Uri.parse(_api), 8 * 1024 * 1024)),
      studioVersion, Abi.current());

  Future<({File file, String hash})> download(UpdateCandidate candidate) async {
    final expected = checksumFor(await _text(candidate.checksum, 4096), candidate.name);
    if (candidate.digest != null && candidate.digest != 'sha256:$expected')
      throw const FormatException('digest mismatch');
    final folder = await Directory.systemTemp.createTemp('monun-update-');
    final file = File('${folder.path}${Platform.pathSeparator}${candidate.name}');
    try {
      final response = await _get(candidate.download);
      var size = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.timeout(const Duration(seconds: 20))) {
          size += chunk.length;
          if (size > 512 * 1024 * 1024) throw const FormatException('too large');
          sink.add(chunk);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      final hash = (await sha256.bind(file.openRead()).first).toString();
      if (hash != expected) throw const FormatException('checksum mismatch');
      return (file: file, hash: hash);
    } catch (_) {
      await folder.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> openVerified(File file, String hash) async {
    if ((await sha256.bind(file.openRead()).first).toString() != hash)
      throw const FormatException('checksum mismatch');
    if (Platform.isWindows) {
      await Process.start(file.path, [], mode: ProcessStartMode.detached);
    } else {
      final result = await Process.run(Platform.isMacOS ? 'open' : 'xdg-open', [file.path]);
      if (result.exitCode != 0) throw const FileSystemException('installer unavailable');
    }
  }

  void close() => _http.close(force: true);
}

Future<void> showUpdate(BuildContext context, UpdateCandidate candidate,
    UpdateService service) async {
  await showDialog<void>(context: context, barrierDismissible: false,
    builder: (_) => _UpdateDialog(candidate, service));
}

class _UpdateDialog extends StatefulWidget {
  final UpdateCandidate candidate;
  final UpdateService service;
  const _UpdateDialog(this.candidate, this.service);
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}
class _UpdateDialogState extends State<_UpdateDialog> {
  ({File file, String hash})? downloaded;
  bool busy = false;
  String? error;
  Future<void> act() async {
    setState(() { busy = true; error = null; });
    try {
      if (downloaded == null) {
        final result = await widget.service.download(widget.candidate);
        if (mounted) setState(() => downloaded = result);
      } else {
        final verified = downloaded!;
        await widget.service.openVerified(verified.file, verified.hash);
        if (mounted) Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) setState(() => error = tr('업데이트 파일을 다운로드하거나 열지 못했습니다. 체크섬을 확인하세요.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(tr('새 버전이 있습니다.')),
      scrollable: true,
      content: SizedBox(width: 440, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$studioVersion → ${widget.candidate.tag}'),
          const SizedBox(height: 8),
          SelectableText(widget.candidate.name),
          const SizedBox(height: 12),
          Text(widget.candidate.notes.length > 4000
              ? widget.candidate.notes.substring(0, 4000) : widget.candidate.notes),
          const SizedBox(height: 12),
          Text(tr('악보를 저장하고 앱을 닫은 뒤 설치하세요. 자동 설치하지 않습니다.')),
          if (busy) const LinearProgressIndicator(),
          if (downloaded != null) ...[
            Text(tr('SHA-256 검증 완료')),
            SelectableText(downloaded!.file.path),
          ],
          if (error != null) Text(error!),
        ],
      )),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(tr('나중에'))),
        FilledButton(onPressed: busy ? null : act,
          child: Text(tr(downloaded == null ? '다운로드' : '설치 파일 열기'))),
      ],
    ),
  );
}
