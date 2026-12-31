import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const bridge = MethodChannel('monun/audio');

// Silent PCM only: exercises the native bridge without copyrighted material.
Uint8List silence() {
  const sampleCount = 4000;
  final bytes = ByteData(44 + sampleCount * 2);
  void ascii(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, bytes.lengthInBytes - 8, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, 8000, Endian.little);
  bytes.setUint32(28, 16000, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  bytes.setUint32(40, sampleCount * 2, Endian.little);
  return bytes.buffer.asUint8List();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Directionality(
      textDirection: TextDirection.ltr, child: SizedBox.expand()));
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await bridge.invokeMethod<void>('stop');
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2),
          ui.Paint()..color = const ui.Color(0xffffffff));
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final jpg = await bridge.invokeMethod<Uint8List>(
          'jpeg', png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
      image.dispose();
      picture.dispose();
      if (jpg == null ||
          jpg.length < 4 ||
          jpg[0] != 0xff ||
          jpg[1] != 0xd8 ||
          jpg[jpg.length - 2] != 0xff ||
          jpg.last != 0xd9) {
        throw StateError('Native JPEG did not return a valid JPEG envelope');
      }
      try {
        await bridge.invokeMethod<Uint8List>('jpeg', Uint8List(0));
        throw StateError('Empty bytes should have been rejected');
      } on PlatformException catch (e) {
        if (e.code != 'data') rethrow;
      }
      if (await bridge.invokeMethod<bool>('mail', 'https://example.invalid') !=
          false) {
        throw StateError('Only mailto: may be opened');
      }
      await bridge.invokeMethod<void>('play', silence());
      await Future<void>.delayed(const Duration(milliseconds: 650));
      await bridge.invokeMethod<void>('stop');
      stdout.writeln('MONUN Linux native bridge smoke PASS');
      exit(0);
    } catch (e, stack) {
      stderr.writeln('MONUN Linux native bridge smoke FAIL: $e\n$stack');
      exit(1);
    }
  });
}
