import 'language.dart';
import 'custom_fonts.dart';
import 'appearance.dart';
import 'reports.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'collection_store.dart';
import 'documents_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prior = FlutterError.onError;
  FlutterError.onError = (details) {
    recordProblem('화면', details.exception);
    prior?.call(details);
  };
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'TteoiJeonggan',
    ], await rootBundle.loadString('assets/fonts/OFL-TteoiJeonggan.txt'));
  });
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['국립국악원 국악기 디지털 음원'],
        await rootBundle.loadString('assets/sounds/CREDITS.txt'));
  });
  await loadCustomFonts();
  final preferences = AppearanceStore();
  final initial = await preferences.read();
  Future<void> updateWindow(StudioLook look) async {
    if (defaultTargetPlatform != TargetPlatform.macOS) return;
    try {
      await const MethodChannel('jeongganbo/window')
          .invokeMethod<void>('appearance', look.name);
    } on PlatformException catch (e) {
      debugPrint('Window appearance: $e');
    } on MissingPluginException {
      // Older runners can still use the in-app theme.
    }
  }

  await updateWindow(initial);
  runApp(JeongganboApp(
      askLanguage: !await loadLanguage(),
      checkForUpdates: true,
      initialLook: initial,
      saveLook: (look) async {
        await Future.wait([preferences.write(look), updateWindow(look)]);
      }));
}

class JeongganboApp extends StatefulWidget {
  final CollectionStore? store;
  final StudioLook initialLook;
  final bool askLanguage;
  final bool checkForUpdates;
  final Future<void> Function(StudioLook)? saveLook;
  const JeongganboApp(
      {super.key,
      this.store,
      this.askLanguage = false,
      this.checkForUpdates = false,
      this.initialLook = StudioLook.somok,
      this.saveLook});
  @override
  State<JeongganboApp> createState() => _StudioState();
}

class _StudioState extends State<JeongganboApp> {
  late bool ask = widget.askLanguage;
  late final store = widget.store ?? LocalCollectionStore();
  late StudioLook look = widget.initialLook;
  final messenger = GlobalKey<ScaffoldMessengerState>();
  static final themes = {
    for (final l in [StudioLook.baek, StudioLook.somok, StudioLook.muk])
      l: StudioPalette.of(l).theme()
  };

  Future<void> choose(StudioLook next) async {
    setState(() => look = next);
    try {
      await widget.saveLook?.call(next);
    } catch (_) {
      if (mounted && look == next) {
        messenger.currentState?.showSnackBar(SnackBar(
            content: Text(tr('테마를 기기에 저장하지 못했습니다.')),
            action: SnackBarAction(
                label: tr('다시 저장'), onPressed: () => choose(next))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StudioAppearance(
        choice: look,
        choose: choose,
        child: MaterialApp(
          title: '모눈',
          scaffoldMessengerKey: messenger,
          debugShowCheckedModeBanner: false,
          theme: themes[
              look == StudioLook.somok ? StudioLook.somok : StudioLook.baek],
          darkTheme: themes[StudioLook.muk],
          themeMode: switch (look) {
            StudioLook.system => ThemeMode.system,
            StudioLook.muk => ThemeMode.dark,
            _ => ThemeMode.light
          },
          themeAnimationDuration: Duration.zero,
          home: ask
              ? LanguageStart(() => setState(() => ask = false))
              : DocumentsScreen(store: store, checkForUpdates: widget.checkForUpdates),
        ));
  }
}
