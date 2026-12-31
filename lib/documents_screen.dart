import 'language.dart';
import 'updates.dart';
import 'desktop_keys.dart';
import 'export.dart';
import 'ensemble.dart';
import 'reports.dart';
import 'appearance.dart';
import 'package:flutter/services.dart';
import 'commands.dart';
import 'help.dart';
import 'designer.dart';
import 'sheet.dart';
import 'notation.dart';
import 'package:material_ui/material_ui.dart';

import 'collection_store.dart';
import 'document_model.dart';
import 'editor_screen.dart';
import 'score_model.dart';

class DocumentsScreen extends StatefulWidget {
  final CollectionStore store;
  final bool checkForUpdates;
  const DocumentsScreen({super.key, required this.store, this.checkForUpdates = false});
  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen>
    with Commands<DocumentsScreen> {
  @override
  bool get pageHelp => true;
  final history = Changes();
  VoidCallback snapshot() {
    final folders =
        data.folders.map((f) => ScoreFolder.fromJson(f.toJson())).toList();
    final docs = [
      for (final doc in data.documents) (doc, doc.title, doc.folderId)
    ];
    final at = folderId;
    return () {
      folderId = at;
      data.folders
        ..clear()
        ..addAll(folders);
      data.documents.clear();
      for (final (doc, title, parent) in docs) {
        doc.title = title;
        doc.folderId = parent;
        for (final p in doc.pages) {
          p.title = title;
        }
        data.documents.add(doc);
      }
    };
  }

  void mutate(VoidCallback action) {
    setState(() {
      history.remember(snapshot());
      action();
    });
  }

  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (collection == null || busy) return false;
    if (k == LogicalKeyboardKey.keyO && !shift) {
      _import();
      return true;
    }
    if (k == LogicalKeyboardKey.keyN) {
      if (shift) {
        _newFolder();
      } else {
        _newDocument();
      }
      return true;
    }
    if (k == LogicalKeyboardKey.keyZ && !typing) {
      setState(() => history.move(shift, snapshot));
      _commit();
      return true;
    }
    return false;
  }

  ScoreCollection? collection;
  String? folderId;
  String? loadError, saveError;
  bool busy = false;
  bool listMode = false;
  bool checkingUpdates = false;
  UpdateService? updates;
  Future<void> checkUpdates({bool manual = false}) async {
    if (checkingUpdates || !mounted) return;
    checkingUpdates = true;
    final service = updates ??= UpdateService();
    try {
      final candidate = await service.check();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true || busy) return;
      if (candidate != null) {
        await showUpdate(context, candidate, service);
      } else if (manual) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('설치할 수 있는 새 버전이 없습니다.'))));
      }
    } catch (_) {
      if (mounted && manual) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('업데이트를 확인하지 못했습니다.'))));
    } finally {
      checkingUpdates = false;
      service.close();
      if (identical(updates, service)) updates = null;
    }
  }
  String search = '';
  @override
  void dispose() {
    updates?.close();
    language.removeListener(refreshLanguage);
    super.dispose();
  }

  void refreshLanguage() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    language.addListener(refreshLanguage);
    _load();
    if (widget.checkForUpdates) WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkUpdates();
    });
  }

  Future<void> _load() async {
    try {
      final loaded = await widget.store.load();
      if (mounted)
        setState(() {
          collection = loaded;
          loadError = null;
        });
    } catch (error) {
      if (mounted)
        setState(
          () => loadError = '보관함을 열 수 없습니다. 기존 저장 파일은 변경하지 않았습니다.\n$error',
        );
    }
  }

  ScoreCollection get data => collection!;
  ScoreFolder? get folder => folderId == null
      ? null
      : data.folders.firstWhere((f) => f.id == folderId);
  Future<void> _save() async {
    try {
      await widget.store.save(data);
      if (mounted && saveError != null) setState(() => saveError = null);
    } catch (e) {
      recordProblem('문서 저장', e);
      if (mounted)
        setState(() => saveError = '기기에 저장하지 못했습니다. 다시 저장해 주세요. ($e)');
      rethrow;
    }
  }

  Future<void> _commit() async {
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await _save();
    } catch (_) {
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _name(String heading, {String initial = ''}) async {
    var draft = initial;
    return showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(tr(heading)),
              content: TextFormField(
                  initialValue: initial,
                  autofocus: true,
                  decoration: InputDecoration(labelText: trMaybe('이름')),
                  onChanged: (v) => draft = v,
                  onFieldSubmitted: (v) {
                    if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
                  }),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const UiLabel('취소')),
                FilledButton(
                    onPressed: () {
                      if (draft.trim().isNotEmpty)
                        Navigator.pop(ctx, draft.trim());
                    },
                    child: const UiLabel('확인')),
              ],
            ));
  }

  Future<bool> _confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('삭제 확인')),
          content: Text(tr(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const UiLabel('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const UiLabel('삭제'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> _newFolder() async {
    final name = await _name('새 폴더');
    if (!mounted || name == null) return;
    mutate(
      () => data.folders.add(
        ScoreFolder(
          id: ScoreCollection.newId(),
          name: name,
          parentId: folderId,
        ),
      ),
    );
    await _commit();
  }

  Future<void> _import() async {
    try {
      final bytes = await desktop.invokeMethod<Uint8List>('project');
      if (bytes == null || !mounted) return;
      final doc = readProject(bytes, folderId);
      mutate(() => data.documents.add(doc));
      await _commit();
      if (mounted && saveError == null) await _open(doc);
    } catch (e) {
      recordProblem('원본 열기', e);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tr('원본을 열지 못했습니다. 64MB 이하의 .monun 파일인지 확인하세요.'))));
    }
  }

  Future<void> _newDocument() async {
    final doc = await Navigator.of(context).push<ScoreDocument>(
      MaterialPageRoute(
        builder: (_) => NewDocumentScreen(
          folderId: folderId,
          folderName: folder?.name ?? tr('내 문서'),
        ),
      ),
    );
    if (!mounted || doc == null) return;
    mutate(() => data.documents.add(doc));
    await _commit();
    if (mounted) await _open(doc);
  }

  Future<void> _open(ScoreDocument doc) async {
    final prior = doc.title;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditorScreen(
          document: doc,
          onSave: () async {
            doc.modified = DateTime.now();
            await _save();
          },
        ),
      ),
    );
    if (mounted)
      setState(() {
        if (doc.title != prior) {
          history.before.clear();
          history.after.clear();
        }
      });
  }

  Future<void> _folderAction(ScoreFolder item, String action) async {
    if (action == 'rename') {
      final name = await _name('폴더 이름 변경', initial: item.name);
      if (!mounted || name == null) return;
      mutate(() => item.name = name);
    } else if (action == 'delete') {
      if (data.folders.any((f) => f.parentId == item.id) ||
          data.documents.any((d) => d.folderId == item.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('내용이 있는 폴더는 삭제할 수 없습니다. 먼저 문서를 이동해 주세요.')),
          ),
        );
        return;
      }
      if (!await _confirm('빈 폴더 “${item.name}”을 삭제하시겠습니까?') || !mounted) return;
      mutate(() => data.folders.remove(item));
    }
    await _commit();
  }

  Future<void> _documentAction(ScoreDocument doc, String action) async {
    if (action == 'rename') {
      final title = await _name('악보 이름 변경', initial: doc.title);
      if (!mounted || title == null) return;
      mutate(() {
        doc.title = title;
        for (final p in doc.pages) {
          p.title = title;
        }
        doc.modified = DateTime.now();
      });
    } else if (action == 'duplicate') {
      final copy = ScoreDocument.fromJson(doc.toJson());
      final newTitle = tr('${copy.title} 복사본');
      final duplicate = ScoreDocument(
        id: ScoreCollection.newId(),
        folderId: doc.folderId,
        title: newTitle,
        paper: copy.paper,
        pages: copy.pages,
        defaultParts: copy.defaultParts,
      );
      for (final p in duplicate.pages) {
        p.title = newTitle;
      }
      mutate(() => data.documents.add(duplicate));
    } else if (action == 'move') {
      final choices = [null, ...data.folders.map((f) => f.id)];
      final index = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(tr('이동할 폴더')),
          children: [
            for (var i = 0; i < choices.length; i++)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, i),
                child: Text(_folderPath(choices[i])),
              ),
          ],
        ),
      );
      if (!mounted || index == null) return;
      mutate(() {
        doc.folderId = choices[index];
        doc.modified = DateTime.now();
      });
    } else if (action == 'delete') {
      if (!await _confirm('“${doc.title}” 악보의 모든 페이지를 삭제하시겠습니까?') || !mounted)
        return;
      mutate(() => data.documents.remove(doc));
    }
    await _commit();
  }

  String _folderPath(String? id) {
    final names = <String>[];
    while (id != null) {
      final f = data.folders.firstWhere((f) => f.id == id);
      names.insert(0, f.name);
      id = f.parentId;
    }
    return [tr('내 문서'), ...names].join(' / ');
  }

  Widget _tile({
    required Widget preview,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Widget menu,
  }) {
    if (listMode)
      return Card(
        color: context.studio.panel,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 6),
        child: ListTile(
          leading: SizedBox(width: 48, height: 48, child: ClipRect(child: preview)),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(tr(subtitle), maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: menu,
          onTap: onTap,
        ),
      );
    return Card(
      margin: EdgeInsets.zero,
      color: context.studio.panel,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: context.studio.divider)),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: context.studio.keyCap,
                padding: const EdgeInsets.all(12),
                child: preview,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 3, 5),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          tr(subtitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  menu,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (collection == null)
      return Scaffold(
        appBar: AppBar(
            title: Row(children: [
          const StudioMark(size: 36),
          const SizedBox(width: 8),
          Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('MONUN',
                      semanticsLabel: trMaybe('모눈'),
                      style: TextStyle(
                          fontFamily: 'MONUN Sans',
                          fontSize: 25,
                          fontWeight: FontWeight.normal)))),
          if (MediaQuery.sizeOf(context).width >= 590) ...[
            const SizedBox(width: 10),
            Text(studioVersion, style: Theme.of(context).textTheme.bodySmall)
          ]
        ])),
        body: Center(
          child: loadError == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr(loadError!)),
                      TextButton(onPressed: _load, child: Text(tr('다시 열기'))),
                    ],
                  ),
                ),
        ),
      );
    final p = context.studio;
    final compact =
        MediaQuery.sizeOf(context).width < (language.value == 0 ? 670 : 950);
    final query = search.trim().toLowerCase();
    final folders = data.folders
        .where(
          (f) => f.parentId == folderId && f.name.toLowerCase().contains(query),
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final docs = data.documents
        .where(
          (d) =>
              d.folderId == folderId && d.title.toLowerCase().contains(query),
        )
        .toList()
      ..sort((a, b) => b.modified.compareTo(a.modified));
    final items = <Widget>[
      for (final f in folders)
        _tile(
          title: f.name,
          subtitle:
              '${data.documents.where((d) => d.folderId == f.id).length}개 악보',
          preview: Center(
            child: Icon(
              Icons.folder_rounded,
              color: context.studio.accent,
              size: listMode ? 32 : 72,
            ),
          ),
          onTap: () => setState(() {
            folderId = f.id;
            search = '';
          }),
          menu: PopupMenuButton<String>(
            enabled: !busy,
            onSelected: (v) => _folderAction(f, v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: UiLabel('이름 변경')),
              PopupMenuItem(value: 'delete', child: UiLabel('삭제')),
            ],
          ),
        ),
      for (final d in docs)
        _tile(
          title: d.title,
          subtitle: '${d.paper.kind.label} · ${d.pages.length}페이지',
          preview: PaperThumbnail(paper: d.paper, score: d.pages.first),
          onTap: busy ? () {} : () => _open(d),
          menu: PopupMenuButton<String>(
            enabled: !busy,
            onSelected: (v) => _documentAction(d, v),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'rename', child: UiLabel('이름 변경')),
              PopupMenuItem(value: 'duplicate', child: Text(tr('복제'))),
              PopupMenuItem(value: 'move', child: Text(tr('폴더 이동'))),
              PopupMenuItem(value: 'delete', child: UiLabel('삭제')),
            ],
          ),
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const StudioMark(size: 36),
          const SizedBox(width: 8),
          Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('MONUN',
                      semanticsLabel: trMaybe('모눈'),
                      style: TextStyle(
                          fontFamily: 'MONUN Sans',
                          fontSize: 25,
                          fontWeight: FontWeight.normal)))),
          if (MediaQuery.sizeOf(context).width >= 590) ...[
            const SizedBox(width: 10),
            Text(studioVersion, style: Theme.of(context).textTheme.bodySmall)
          ]
        ]),
        actions: [
          IconButton(
              tooltip: tr('모눈 원본 열기'),
              onPressed: busy ? null : _import,
              icon: const Icon(Icons.file_open_outlined)),
          if (widget.checkForUpdates) IconButton(
            tooltip: tr('업데이트 확인'),
            onPressed: busy ? null : () => checkUpdates(manual: true),
            icon: const Icon(Icons.system_update_alt),
          ),
          const HelpButton(),
          if (MediaQuery.sizeOf(context).width >= 440) const LanguageButton(),
          AppearanceButton(withLabel: !compact),
          const SizedBox(width: 14)
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      if (folderId != null)
                        IconButton(
                            tooltip: trMaybe('상위 폴더'),
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => setState(() {
                                  folderId = folder?.parentId;
                                  search = '';
                                })),
                      Expanded(
                          child: Text(folder?.name ?? tr('내 문서'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  Theme.of(context).textTheme.headlineMedium)),
                      if (!compact) ...[
                        OutlinedButton.icon(
                            key: const ValueKey('new-folder'),
                            onPressed: busy ? null : _newFolder,
                            icon: const Icon(Icons.create_new_folder_outlined,
                                size: 19),
                            label: const UiLabel('새 폴더'),
                            style: OutlinedButton.styleFrom(
                                backgroundColor: p.panel)),
                      ] else
                        IconButton(
                            key: const ValueKey('new-folder'),
                            tooltip: tr('새 폴더'),
                            icon: const Icon(Icons.create_new_folder_outlined),
                            onPressed: busy ? null : _newFolder),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                          key: const ValueKey('new-document'),
                          onPressed: busy ? null : _newDocument,
                          icon: const Icon(Icons.add_rounded, size: 19),
                          label: const UiLabel('새 악보')),
                    ]),
                    if (folderId != null)
                      Text(_folderPath(folderId),
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 14),
                    Row(children: [
                      if (!compact) ...[
                        Icon(Icons.laptop_mac_outlined,
                            color: p.muted, size: 16),
                        const SizedBox(width: 7),
                        Expanded(
                            child: Text(
                                tr(query.isEmpty
                                    ? '이 기기  ·  폴더 ${folders.length}개   악보 ${docs.length}개'
                                    : '검색 결과 ${items.length}개'),
                                style: Theme.of(context).textTheme.bodySmall))
                      ],
                      if (!compact) const Spacer(),
                      Flexible(
                          flex: compact ? 1 : 2,
                          child: TextFormField(
                              key: ValueKey(folderId),
                              initialValue: search,
                              decoration: InputDecoration(
                                  fillColor: p.panel,
                                  prefixIcon: const Icon(Icons.search_rounded,
                                      size: 19),
                                  hintText: trMaybe('현재 폴더 검색'),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  prefixIconConstraints: const BoxConstraints(
                                      minWidth: 40, minHeight: 36)),
                              onChanged: (v) => setState(() => search = v))),
                      const SizedBox(width: 8),
                      IconButton(
                          tooltip: trMaybe(listMode ? '격자로 보기' : '목록으로 보기'),
                          icon: Icon(listMode
                              ? Icons.grid_view_rounded
                              : Icons.format_list_bulleted_rounded),
                          onPressed: () => setState(() => listMode = !listMode))
                    ]),
                  ])),
          if (busy) const LinearProgressIndicator(),
          if (saveError != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(saveError!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : _commit,
                    child: Text(tr('다시 저장')),
                  ),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                        child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (query.isEmpty)
                                    const StudioMark(size: 82)
                                  else
                                    Icon(Icons.search_off_rounded,
                                        color: p.muted, size: 48),
                                  const SizedBox(height: 14),
                                  Text(
                                      tr(query.isEmpty
                                          ? '첫 악보를 만들어 보세요'
                                          : '검색 결과가 없습니다'),
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  const SizedBox(height: 8),
                                  Text(
                                      tr(query.isEmpty
                                          ? '용지와 정간을 정한 뒤 지면을 자유롭게 배치할 수 있습니다.'
                                          : '폴더나 악보 이름을 다시 확인해 주세요.'),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: p.muted)),
                                  if (query.isEmpty) ...[
                                    const SizedBox(height: 14),
                                    TextButton.icon(
                                        onPressed: busy ? null : _newDocument,
                                        icon: const Icon(Icons.add_rounded),
                                        label: Text(tr(
                                            '새 악보 만들기  ${DesktopKeys.device.chord("N")}')))
                                  ]
                                ]))))
                : listMode
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        children: items)
                    : GridView.extent(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        maxCrossAxisExtent: 248,
                        childAspectRatio: .84,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        children: items,
                      ),
          ),
        ],
      ),
    );
  }
}

class PaperThumbnail extends StatelessWidget {
  final PaperSpec paper;
  final JeongganScore score;
  const PaperThumbnail({super.key, required this.paper, required this.score});
  @override
  Widget build(BuildContext context) => Center(
      child: FittedBox(
          child: DecoratedBox(
              decoration: const BoxDecoration(boxShadow: [
                BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 14,
                    offset: Offset(0, 4))
              ]),
              child: ScoreSheet(paper: paper, score: score))));
}

class NewDocumentScreen extends StatefulWidget {
  final String? folderId;
  final String folderName;
  const NewDocumentScreen({super.key, this.folderId, required this.folderName});
  @override
  State<NewDocumentScreen> createState() => _NewDocumentScreenState();
}

class _NewDocumentScreenState extends State<NewDocumentScreen>
    with Commands<NewDocumentScreen> {
  @override
  bool get pageHelp => true;
  final history = Changes();
  List<String> voices = [];
  List<String?> voiceNames = [];
  String lastTitle = tr('새 정간보');
  VoidCallback snapshot() {
    final previousVoices = List<String>.of(voices);
    final previousNames = List<String?>.of(voiceNames);
    final prev = (
      lastTitle,
      kind,
      landscape,
      margin,
      layout.clone(),
      rows,
      cols,
      initialPages,
      primary
    );
    return () {
      voices = previousVoices;
      voiceNames = previousNames;
      lastTitle = prev.$1;
      kind = prev.$2;
      landscape = prev.$3;
      margin = prev.$4;
      layout = prev.$5;
      rows = prev.$6;
      cols = prev.$7;
      initialPages = prev.$8;
      primary = prev.$9;
      if (title.text != lastTitle)
        title.value = TextEditingValue(
            text: lastTitle,
            selection: TextSelection.collapsed(offset: lastTitle.length));
    };
  }

  void change(VoidCallback action) {
    setState(() {
      history.remember(snapshot());
      action();
    });
  }

  @override
  bool command(LogicalKeyboardKey k, bool shift, bool typing) {
    if (k != LogicalKeyboardKey.keyZ || title.value.composing.isValid)
      return false;
    setState(() => history.move(shift, snapshot));
    return true;
  }

  final title = TextEditingController(text: tr('새 정간보'));
  final formKey = GlobalKey<FormState>();
  PaperKind kind = PaperKind.a4;
  bool landscape = false;
  double margin = 15;
  PageStyle layout = PageStyle.blank()
    ..automaticLines = true
    ..rightRule = false;
  int rows = 12, cols = 6, initialPages = 1, primary = 1;
  PaperSpec get paper =>
      PaperSpec(kind: kind, landscape: landscape, marginMm: margin);
  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  int meterRevision = 0;
  Widget _number(String label, int value, int max, ValueChanged<int> changed) =>
      Expanded(
        child: DropdownButtonFormField<int>(
          key: ValueKey('$label-$value'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: trMaybe(label)),
          items: List.generate(
            max,
            (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
          ),
          onChanged: (v) async {
            if (v == null || v == value) return;
            if (label == '한 각의 정간 수' && layout.lostRhythms(v) > 0) {
              final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                          title: Text(tr('정간 수 줄이기')),
                          content: Text(
                              tr('${v + 1}박부터 입력된 장단 기호가 삭제됩니다. 계속하시겠습니까?')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const UiLabel('취소')),
                            FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(tr('줄이기')))
                          ]));
              if (!mounted) return;
              if (ok != true) {
                setState(() => meterRevision++);
                return;
              }
            }
            change(() => changed(v));
          },
        ),
      );
  void _create() {
    if (!formKey.currentState!.validate()) return;
    final name = title.text.trim();
    final pages = List.generate(initialPages, (_) {
      final score = JeongganScore.empty(
          title: name, rows: rows, columns: cols, layout: layout.clone());
      score.arrangeVoices(voices, parts: primary, displayNames: voiceNames);
      if (primary > 1) {
        for (final row in score.cells) {
          for (final node in row) {
            node.setParts(primary, depth: 0);
          }
        }
      }

      return score;
    });
    Navigator.pop(
      context,
      ScoreDocument(
        id: ScoreCollection.newId(),
        folderId: widget.folderId,
        title: name,
        paper: paper,
        pages: pages,
        defaultParts: primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final score = JeongganScore.empty(
      title: title.text,
      rows: rows,
      columns: cols,
      layout: layout.clone(),
    )..arrangeVoices(voices, parts: primary, displayNames: voiceNames);
    if (primary > 1) {
      for (final row in score.cells) {
        for (final node in row) {
          node.setParts(primary, depth: 0);
        }
      }
    }

    final spec = paper;
    return Scaffold(
      appBar: AppBar(title: const UiLabel('새 악보 설정'), actions: const [
        HelpButton(),
        AppearanceButton(),
        SizedBox(width: 12)
      ]),
      body: Form(
        key: formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            Future<void> design() async {
              final result = await Navigator.push<PageStyle>(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          SheetDesigner(score: score, paper: spec)));
              if (result != null && mounted)
                change(() {
                  rows = result.designRows ?? rows;
                  cols = result.designAcross ?? cols;
                  layout = result
                    ..designRows = null
                    ..designAcross = null;
                  meterRevision++;
                });
            }

            final fields = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('저장 위치  ·  ${widget.folderName}'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: title,
                  decoration: InputDecoration(labelText: trMaybe('악보 제목')),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? tr('제목을 입력하세요.') : null,
                  onChanged: (v) => change(() {
                    if (layout.songBox?.text == lastTitle &&
                        v.trim().isNotEmpty) layout.songBox!.text = v;
                    lastTitle = v;
                  }),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                    key: const ValueKey('new-ensemble'),
                    onPressed: () async {
                      final next = await chooseEnsemble(context, voices, oldNames: voiceNames);
                      if (next != null && mounted)
                        change(() {
                          if (voices.isEmpty && next.voices.isNotEmpty) {
                            cols = next.voices.length > 3 ? 1 : 2;
                            meterRevision++;
                          }
                          voices = next.voices;
                          voiceNames = next.names;
                        });
                    },
                    icon: const Icon(Icons.library_music_outlined),
                    label: Text(tr(voices.isEmpty
                        ? '악보 형식 · 독주보 / 총보'
                        : '총보 · ${List.generate(voices.length, (i) => voiceNames[i] ?? tr(voices[i])).join(" · ")}'))),
                const SizedBox(height: 12),
                Text(tr('용지'), style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                KeyedSubtree(
                    key: const ValueKey('paper-kind'),
                    child: DropdownButtonFormField<PaperKind>(
                      key: ValueKey('paper-kind-$kind'),
                      initialValue: kind,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: trMaybe('용지 크기')),
                      items: PaperKind.values
                          .map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(
                                '${k.label} · ${k.widthMm.toStringAsFixed(k.widthMm % 1 == 0 ? 0 : 1)} × ${k.heightMm.toStringAsFixed(k.heightMm % 1 == 0 ? 0 : 1)} mm',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) change(() => kind = v);
                      },
                    )),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(tr('세로')),
                      icon: Icon(Icons.stay_current_portrait),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(tr('가로')),
                      icon: Icon(Icons.stay_current_landscape),
                    ),
                  ],
                  selected: {landscape},
                  onSelectionChanged: (v) => change(() => landscape = v.first),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(tr('여백')),
                    Expanded(
                      child: Slider(
                        min: 5,
                        max: 30,
                        divisions: 25,
                        value: margin,
                        label: '${margin.round()} mm',
                        onChangeStart: (_) => history.remember(snapshot()),
                        onChanged: (v) => setState(() => margin = v),
                      ),
                    ),
                    Text('${margin.round()} mm'),
                  ],
                ),
                const Divider(height: 28),
                Text(tr('정간 구조'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    KeyedSubtree(
                        key: ValueKey(meterRevision),
                        child: _number('한 각의 정간 수', rows, 32, (v) {
                          rows = v;
                          layout.groups.clear();
                          layout.followMeter(v);
                          layout.trimRhythms(v);
                        })),
                    const SizedBox(width: 12),
                    _number('한 줄의 각 수', cols, 32, (v) => cols = v),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _number('기본 소박', primary, 9, (v) => primary = v),
                    const SizedBox(width: 12),
                    _number(
                      '시작 페이지 수',
                      initialPages,
                      20,
                      (v) => initialPages = v,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final b in [20, 12, 10, 6, 4])
                    ChoiceChip(
                        key: ValueKey('new-meter-$b'),
                        selected: rows == b && layout.automaticLines,
                        showCheckmark: false,
                        label: Text(tr('${b}박 · ${suggestedLines(b)}줄')),
                        onSelected: (_) async {
                          if (layout.lostRhythms(b) > 0) {
                            final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                        title: Text(tr('장단 기호 확인')),
                                        content:
                                            Text(tr('$b박 이후의 장구 기호가 삭제됩니다.')),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const UiLabel('취소')),
                                          FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: Text(tr('변경')))
                                        ]));
                            if (ok != true || !mounted) return;
                          }
                          change(() {
                            if (rows != b) layout.groups.clear();
                            rows = b;
                            layout
                              ..manualLines = false
                              ..automaticLines = true
                              ..followMeter(b)
                              ..trimRhythms(b);
                            meterRevision++;
                          });
                        })
                ]),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                    key: const ValueKey('designer'),
                    onPressed: design,
                    icon: const Icon(Icons.dashboard_customize_outlined),
                    label: const UiLabel('악보 구성')),
                const SizedBox(height: 5),
                Text(
                    tr('$cols각 × ${layout.lines}줄  ·  한 쪽 ${cols * layout.lines}장단${layout.rhythms.isEmpty ? "" : "  ·  장단 기호 1각"}'),
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 20),
              ],
            );
            final start = FilledButton.icon(
              key: const ValueKey('create-document'),
              onPressed: _create,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const UiLabel('편집 시작'),
            );
            final preview = Column(
              children: [
                Expanded(
                  child: GestureDetector(
                      onTap: design,
                      child: PaperThumbnail(paper: spec, score: score)),
                ),
                const SizedBox(height: 12),
                Text(
                  '${tr(spec.label)} · ${spec.widthMm.toStringAsFixed(1)} × ${spec.heightMm.toStringAsFixed(1)} mm',
                ),
              ],
            );
            if (constraints.maxWidth >= 780)
              return Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: preview,
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  SizedBox(
                      width: 400,
                      child: Material(
                          color: context.studio.panel,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                    child: ListView(
                                        padding: const EdgeInsets.fromLTRB(
                                            24, 22, 24, 0),
                                        children: [fields])),
                                const Divider(height: 1),
                                Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 10, 24, 12),
                                    child: start)
                              ]))),
                ],
              );
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SizedBox(height: 240, child: preview),
                const SizedBox(height: 20),
                fields,
                start,
              ],
            );
          },
        ),
      ),
    );
  }
}
