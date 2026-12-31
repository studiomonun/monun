import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'storage_root.dart';

const customFontPrefix = 'MONUN Custom: ';
final customFonts = <String, String>{};
const _channel = MethodChannel('monun/audio');
const _fontLimit = 16 * 1024 * 1024;

Future<Directory> _fontDirectory() async =>
    Directory('${(await storageRoot()).path}/JeongganboStudio/custom-fonts');

bool _validFont(Uint8List bytes) {
  if (bytes.length < 12 || bytes.length > _fontLimit) return false;
  final magic = ByteData.sublistView(bytes).getUint32(0);
  return magic == 0x00010000 || magic == 0x4f54544f || magic == 0x74727565;
}

Future<void> _register(String name, Uint8List bytes) async {
  if (!_validFont(bytes)) throw const FormatException('invalid font');
  final family = '$customFontPrefix$name';
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
  customFonts[family] = name;
}

Future<void> loadCustomFonts() async {
  try {
    final dir = await _fontDirectory();
    if (!await dir.exists()) return;
    await for (final entry in dir.list(followLinks: false)) {
      if (entry is! File || !entry.path.endsWith('.font')) continue;
      try {
        final stem = entry.uri.pathSegments.last;
        final name = utf8.decode(base64Url.decode(stem.substring(0, stem.length - 5)));
        if (name.isEmpty || name.length > 80 || await entry.length() > _fontLimit) continue;
        final family = '$customFontPrefix$name';
        if (!customFonts.containsKey(family)) await _register(name, await entry.readAsBytes());
      } catch (e) {
        debugPrint('Custom font unavailable: $e');
      }
    }
  } catch (e) {
    debugPrint('Custom fonts unavailable: $e');
  }
}

Future<Uint8List?> selectFontFile() => _channel.invokeMethod<Uint8List>('font');

Future<String> importCustomFont(String name, Uint8List bytes) async {
  name = name.trim();
  if (name.isEmpty || name.length > 80 || !_validFont(bytes)) {
    throw const FormatException('invalid font');
  }
  final dir = await _fontDirectory();
  await dir.create(recursive: true);
  final file = File('${dir.path}/${base64Url.encode(utf8.encode(name))}.font');
  final family = '$customFontPrefix$name';
  if (customFonts.containsKey(family) || await file.exists()) {
    throw const FormatException('duplicate font');
  }
  final tmp = File('${file.path}.tmp');
  try {
    await tmp.writeAsBytes(bytes, flush: true);
    await _register(name, bytes);
    await tmp.rename(file.path);
  } catch (_) {
    customFonts.remove(family);
    if (await tmp.exists()) await tmp.delete();
    rethrow;
  }
  return family;
}
