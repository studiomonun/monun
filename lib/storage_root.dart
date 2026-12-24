import 'dart:io';
import 'package:path_provider/path_provider.dart';

// The Windows path depends on product metadata, which changed with the name.
// Prefer an existing collection and never copy or silently overwrite it.
Future<Directory> storageRoot() async {
  final base = await getApplicationSupportDirectory();
  if (!Platform.isWindows) return base;
  final legacy = Directory(
      '${base.parent.parent.path}/Jeongganbo Studio/Jeongganbo Studio');
  for (final file in [
    'collection-v1.json',
    'collection-v1.json.bak',
    'appearance-v1.txt'
  ]) {
    for (final dir in [base, legacy]) {
      if (await File('${dir.path}/JeongganboStudio/$file').exists()) return dir;
    }
  }
  return base;
}
