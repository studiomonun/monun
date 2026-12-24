import 'dart:convert';
import 'dart:io';

import 'storage_root.dart';

import 'document_model.dart';

abstract class CollectionStore {
  Future<ScoreCollection> load();
  Future<void> save(ScoreCollection collection);
}

/// Separate application-support directory on each device. Saves are serialized
/// and written to a temporary file before replacing the main file.
class LocalCollectionStore implements CollectionStore {
  final Directory? directory;
  LocalCollectionStore({this.directory});
  Future<void> _tail = Future.value();
  Future<File> _file() async {
    final base = directory ?? await storageRoot();
    final folder = Directory(
      '${base.path}${Platform.pathSeparator}JeongganboStudio',
    );
    await folder.create(recursive: true);
    return File('${folder.path}${Platform.pathSeparator}collection-v1.json');
  }

  @override
  Future<ScoreCollection> load() async {
    final file = await _file();
    final backup = File('${file.path}.bak');
    if (!await file.exists()) {
      if (!await backup.exists()) return ScoreCollection();
      return ScoreCollection.fromJson(jsonDecode(await backup.readAsString()));
    }
    // Never silently overwrite malformed data with an empty collection.
    return ScoreCollection.fromJson(jsonDecode(await file.readAsString()));
  }

  @override
  Future<void> save(ScoreCollection collection) {
    final snapshot = jsonEncode(collection.toJson());
    final operation = _tail.then((_) async {
      final file = await _file();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(snapshot, flush: true);
      if (await file.exists()) await file.copy('${file.path}.bak');
      await tmp.rename(file.path);
    });
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }
}

/// Injected by widget tests to avoid platform plugins.
class MemoryCollectionStore implements CollectionStore {
  String data = jsonEncode(ScoreCollection().toJson());
  @override
  Future<ScoreCollection> load() async =>
      ScoreCollection.fromJson(jsonDecode(data));
  @override
  Future<void> save(ScoreCollection collection) async {
    data = jsonEncode(collection.toJson());
  }
}
