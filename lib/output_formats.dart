import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'document_model.dart';

Uint8List bytes(String text) => utf8.encode(text);
final _table = List.generate(256, (i) {
  var n = i;
  for (var j = 0; j < 8; j++) n = (n >> 1) ^ ((n & 1) == 0 ? 0 : 0xedb88320);
  return n;
});
int crc(List<int> a) {
  int v = 0xffffffff;
  for (final c in a) v = (v >> 8) ^ _table[(v ^ c) & 255];
  return v ^ 0xffffffff;
}

Uint8List pngDensity(Uint8List png, int dpi) {
  final density = (dpi / .0254).round();
  final buf = ByteData(21)
    ..setUint32(0, 9)
    ..setUint32(4, 0x70485973)
    ..setUint32(8, density)
    ..setUint32(12, density)
    ..setUint8(16, 1);
  buf.setUint32(17, crc(buf.buffer.asUint8List(4, 13)));
  int off = 33;
  final b = ByteData.sublistView(png);
  while (off + 12 <= png.length) {
    final type = b.getUint32(off + 4);
    if (type == 0x49444154) break;
    off += 12 + b.getUint32(off);
    if (type == 0x70485973) return png;
  }
  return (BytesBuilder(copy: false)
        ..add(Uint8List.sublistView(png, 0, 33))
        ..add(buf.buffer.asUint8List())
        ..add(Uint8List.sublistView(png, 33)))
      .takeBytes();
}

Uint8List jpgDensity(Uint8List jpg, int dpi) {
  if (jpg.length < 20 || jpg[0] != 255 || jpg[1] != 216)
    throw const FormatException('JPG');
  if (jpg[3] == 224 &&
      ascii.decode(jpg.sublist(6, 10), allowInvalid: true) == 'JFIF') {
    ByteData.sublistView(jpg)
      ..setUint8(13, 1)
      ..setUint16(14, dpi)
      ..setUint16(16, dpi);
    return jpg;
  }
  return (BytesBuilder(copy: false)
        ..add([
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
          1,
          dpi >> 8,
          dpi & 255,
          dpi >> 8,
          dpi & 255,
          0,
          0
        ])
        ..add(Uint8List.sublistView(jpg, 2)))
      .takeBytes();
}

Uint8List pack(Map<String, Uint8List> files) {
  final out = BytesBuilder(copy: false), idx = BytesBuilder(copy: false);
  void put(BytesBuilder b, int n, int len) {
    for (int i = 0; i < len; i++) b.addByte((n >> (8 * i)) & 255);
  }

  for (final f in files.entries) {
    final name = bytes(f.key),
        data = f.value,
        offset = out.length,
        sum = crc(data);
    for (final b in [out, idx]) {
      final central = b == idx;
      put(b, central ? 0x02014b50 : 0x04034b50, 4);
      if (central) put(b, 20, 2);
      for (final i in [20, 2048, 0, 0, 0x5821]) put(b, i, 2);
      for (final i in [sum, data.length, data.length]) put(b, i, 4);
      put(b, name.length, 2);
      put(b, 0, 2);
      if (central) {
        put(b, 0, 10);
        put(b, offset, 4);
      }
      b.add(name);
    }
    out.add(data);
  }
  final start = out.length, size = idx.length;
  out.add(idx.takeBytes());
  put(out, 0x06054b50, 4);
  put(out, 0, 4);
  put(out, files.length, 2);
  put(out, files.length, 2);
  put(out, size, 4);
  put(out, start, 4);
  put(out, 0, 2);
  return out.takeBytes();
}

Uint8List compressPage(Uint8List rgba) {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  for (int i = 0, j = 0; i < rgba.length; i += 4) {
    rgb[j++] = rgba[i];
    rgb[j++] = rgba[i + 1];
    rgb[j++] = rgba[i + 2];
  }
  return Uint8List.fromList(zlib.encode(rgb));
}

Uint8List pdf(PaperSpec p, List<(int, int, Uint8List)> images) {
  final out = BytesBuilder(copy: false), offsets = <int>[];
  void write(String s) => out.add(bytes(s));
  void obj(String s, [Uint8List? data]) {
    offsets.add(out.length);
    write('${offsets.length} 0 obj\n<< $s');
    if (data != null) {
      write(' /Length ${data.length} >>\nstream\n');
      out.add(data);
      write('\nendstream');
    } else {
      write(' >>');
    }
    write('\nendobj\n');
  }

  write('%PDF-1.4\n%MONUN\n');
  obj('/Type /Catalog /Pages 2 0 R');
  obj('/Type /Pages /Count ${images.length} /Kids [${List.generate(images.length, (i) => '${3 + i * 3} 0 R').join(' ')}]');
  final w = p.width.toStringAsFixed(4), h = p.height.toStringAsFixed(4);
  for (final (x, y, data) in images) {
    final n = offsets.length + 1;
    obj('/Type /Page /Parent 2 0 R /MediaBox [0 0 $w $h] /Resources << /XObject << /Score ${n + 1} 0 R >> >> /Contents ${n + 2} 0 R');
    obj('/Type /XObject /Subtype /Image /Width $x /Height $y /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode',
        data);
    obj('', bytes('q $w 0 0 $h 0 0 cm /Score Do Q'));
  }
  final off = out.length;
  write('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) write('${o.toString().padLeft(10, '0')} 00000 n \n');
  write(
      'trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R >>\nstartxref\n$off\n%%EOF\n');
  return out.takeBytes();
}
