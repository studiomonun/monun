import 'language.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'storage_root.dart';

enum StudioLook {
  baek('백', '화이트'),
  muk('묵', '다크'),
  somok('소목', '미색과 브라운'),
  system('시스템 설정', '기기의 라이트·다크 모드에 맞춥니다.');

  const StudioLook(this.label, this.detail);
  final String label, detail;
}

/// Keep appearance out of the score collection and its undo/backup history.
class AppearanceStore {
  final Directory? directory;
  AppearanceStore({this.directory});
  Future<File> _file() async {
    final base = directory ?? await storageRoot();
    return File('${base.path}/JeongganboStudio/appearance-v1.txt');
  }

  Future<StudioLook> read() async {
    try {
      final file = await _file();
      if (await file.exists()) {
        final name = (await file.readAsString()).trim();
        return StudioLook.values
            .firstWhere((l) => l.name == name, orElse: () => StudioLook.somok);
      }
    } catch (_) {
      // A missing or inaccessible preference must never block opening a score.
    }
    return StudioLook.somok;
  }

  Future<void> _tail = Future.value();
  Future<void> write(StudioLook look) {
    final task = _tail.then((_) async {
      final file = await _file();
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(look.name, flush: true);
      await tmp.rename(file.path);
    });
    _tail = task.catchError((Object _) {});
    return task;
  }
}

const studioVersion = 'v0.11.1-beta.2';
const notationFallback = [
  'Apple SD Gothic Neo',
  'Apple Symbols',
  'Malgun Gothic',
  'Segoe UI Symbol',
  'Noto Sans CJK KR',
  'sans-serif'
];
const sheetInk = Color(0xff201e1c);
const sheetAccent = Color(0xff92542d);
const guideInk = Color(0x6875482e);
const snapInk = Color(0xffbd4630);
const handleInk = Color(0xff466752);

class StudioPalette {
  final Color canvas,
      panel,
      keyCap,
      ink,
      muted,
      divider,
      accent,
      contrast,
      tint,
      paper,
      selection;
  final bool dark;
  const StudioPalette(
      this.canvas,
      this.panel,
      this.keyCap,
      this.ink,
      this.muted,
      this.divider,
      this.accent,
      this.contrast,
      this.tint,
      this.paper,
      this.selection,
      {this.dark = false});
  static const baek = StudioPalette(
      Color(0xffefeff0),
      Color(0xffffffff),
      Color(0xfff3f3f4),
      Color(0xff1e1e20),
      Color(0xff666569),
      Color(0xffe2e1e1),
      Color(0xff714f40),
      Colors.white,
      Color(0xfff1e8e1),
      Colors.white,
      Color(0xfff4e6d7));
  static const muk = StudioPalette(
      Color(0xff191816),
      Color(0xff252421),
      Color(0xff373531),
      Color(0xfff7f5f0),
      Color(0xffc0bcb5),
      Color(0xff45413c),
      Color(0xffe6c299),
      Color(0xff261a11),
      Color(0xff4d3b2c),
      Color(0xfff8f7f2),
      Color(0xfff2d5b4),
      dark: true);
  static const somok = StudioPalette(
      Color(0xffeae3d9),
      Color(0xfffaf6ee),
      Color(0xfff3ebdd),
      Color(0xff37261c),
      Color(0xff776150),
      Color(0xffe1d6c6),
      Color(0xff72472f),
      Color(0xfffffcf5),
      Color(0xffefdeca),
      Color(0xfffffcf6),
      Color(0xfff9e1c2));
  static StudioPalette of(StudioLook look) => switch (look) {
        StudioLook.somok => somok,
        StudioLook.muk => muk,
        _ => baek
      };
  ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
            seedColor: accent,
            brightness: dark ? Brightness.dark : Brightness.light)
        .copyWith(
            primary: accent,
            onPrimary: contrast,
            primaryContainer: tint,
            onPrimaryContainer: ink,
            secondary: accent,
            onSecondary: contrast,
            secondaryContainer: tint,
            onSecondaryContainer: ink,
            tertiary: accent,
            onTertiary: contrast,
            surface: panel,
            onSurface: ink,
            onSurfaceVariant: muted,
            outline: muted,
            outlineVariant: divider,
            surfaceContainerLowest: panel,
            surfaceContainerLow: panel,
            surfaceContainer: panel,
            surfaceContainerHigh: keyCap,
            surfaceContainerHighest: keyCap,
            surfaceTint: Colors.transparent,
            inverseSurface: ink,
            onInverseSurface: panel);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final rounded =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final input = OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: divider));
    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      canvasColor: panel,
      cardColor: panel,
      dividerColor: divider,
      disabledColor: muted.withAlpha(120),
      textTheme: text.copyWith(
          headlineMedium: text.headlineMedium?.copyWith(
              fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.7),
          titleLarge: text.titleLarge?.copyWith(
              fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -.5),
          titleMedium: text.titleMedium?.copyWith(
              fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -.24),
          bodySmall: text.bodySmall
              ?.copyWith(color: muted, height: 1.5, letterSpacing: 0),
          bodyMedium:
              text.bodyMedium?.copyWith(height: 1.42, letterSpacing: 0)),
      appBarTheme: AppBarTheme(
          backgroundColor: panel,
          foregroundColor: ink,
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 56,
          titleTextStyle: base.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ink,
              letterSpacing: -.45),
          iconTheme: IconThemeData(color: ink, size: 21),
          actionsIconTheme: IconThemeData(color: ink, size: 21),
          shape: Border(bottom: BorderSide(color: divider, width: .8))),
      iconTheme: IconThemeData(size: 21, color: ink),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              iconSize: 20,
              minimumSize: const Size(36, 36),
              padding: const EdgeInsets.all(7),
              shape: rounded,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap)),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              shape: rounded,
              minimumSize: const Size(60, 39),
              padding: const EdgeInsets.symmetric(horizontal: 15))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              shape: rounded,
              side: BorderSide(color: divider),
              minimumSize: const Size(55, 39),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: ink)),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              shape: rounded,
              padding: const EdgeInsets.symmetric(horizontal: 10))),
      chipTheme: ChipThemeData(
          backgroundColor: keyCap,
          selectedColor: tint,
          secondarySelectedColor: tint,
          checkmarkColor: accent,
          side: BorderSide.none,
          shape: rounded,
          labelStyle: text.labelMedium?.copyWith(fontSize: 13, color: ink),
          secondaryLabelStyle: text.labelMedium?.copyWith(
              fontSize: 13, color: ink, fontWeight: FontWeight.w600)),
      textSelectionTheme: TextSelectionThemeData(
          cursorColor: accent, selectionColor: accent.withAlpha(55)),
      sliderTheme: SliderThemeData(
          trackHeight: 3,
          tickMarkShape: SliderTickMarkShape.noTickMark,
          activeTrackColor: accent,
          inactiveTrackColor: divider,
          thumbColor: accent,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 15)),
      dividerTheme: DividerThemeData(color: divider, thickness: .8),
      dialogTheme: DialogThemeData(
          backgroundColor: panel,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      popupMenuTheme: PopupMenuThemeData(
          color: panel, shape: rounded, surfaceTintColor: Colors.transparent),
      inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          filled: true,
          fillColor: keyCap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          border: input,
          enabledBorder: input,
          focusedBorder: input.copyWith(
              borderSide: BorderSide(color: accent, width: 1.5))),
    );
  }
}

class StudioAppearance extends InheritedWidget {
  final StudioLook choice;
  final ValueChanged<StudioLook> choose;
  const StudioAppearance(
      {super.key,
      required this.choice,
      required this.choose,
      required super.child});
  static StudioAppearance? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudioAppearance>();
  @override
  bool updateShouldNotify(StudioAppearance oldWidget) =>
      choice != oldWidget.choice;
}

extension StudioContext on BuildContext {
  StudioPalette get studio {
    if (Theme.of(this).brightness == Brightness.dark) return StudioPalette.muk;
    return StudioPalette.of(
        StudioAppearance.maybeOf(this)?.choice ?? StudioLook.baek);
  }
}

class StudioMark extends StatelessWidget {
  final double size;
  const StudioMark({super.key, this.size = 32});
  @override
  Widget build(BuildContext context) => Image.asset('assets/studio.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true);
}

class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key, this.withLabel = false});
  final bool withLabel;
  @override
  Widget build(BuildContext context) {
    final a = StudioAppearance.maybeOf(context);
    if (a == null) return const SizedBox.shrink();
    void open() => showAppearance(context);
    const icon = Icon(Icons.settings_outlined, size: 20);
    return withLabel
        ? TextButton.icon(
            key: const ValueKey('appearance'),
            onPressed: open,
            icon: icon,
            label: const UiLabel('모눈 설정'),
            style: TextButton.styleFrom(foregroundColor: context.studio.ink))
        : IconButton(
            key: const ValueKey('appearance'),
            tooltip: trMaybe('모눈 설정'),
            onPressed: open,
            icon: icon);
  }
}

Future<void> showAppearance(BuildContext context) async {
  final current = StudioAppearance.maybeOf(context);
  if (current == null) return;
  final choice = await showDialog<StudioLook>(
      context: context,
      builder: (context) => ValueListenableBuilder<int>(
          valueListenable: language,
          builder: (ctx, _, child) {
            final p = ctx.studio;
            return AlertDialog(
                scrollable: true,
                insetPadding: const EdgeInsets.all(16),
                title: const Row(children: [
                  Expanded(child: Text('MONUN')),
                  LanguageButton()
                ]),
                content: SizedBox(
                    width: 440,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('@studiomonun',
                              style: TextStyle(
                                  fontFamily: 'MONUN Sans', fontSize: 24)),
                          const SizedBox(height: 6),
                          Text(tr('정간보 편집기  ·  $studioVersion'),
                              style: TextStyle(color: p.muted)),
                          const SizedBox(height: 18),
                          Text(tr('화면 테마')),
                          const SizedBox(height: 6),
                          for (final look in StudioLook.values)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: Material(
                                    color: look == current.choice
                                        ? p.tint
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    clipBehavior: Clip.antiAlias,
                                    child: ListTile(
                                        key: ValueKey('look-${look.name}'),
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        selected: current.choice == look,
                                        selectedColor: p.ink,
                                        leading: look == StudioLook.system
                                            ? SizedBox(
                                                width: 66,
                                                child: Icon(Icons.brightness_auto_outlined,
                                                    color: p.muted))
                                            : _MiniTheme(
                                                StudioPalette.of(look)),
                                        title: Text(tr(look.label),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600)),
                                        subtitle: Text(tr(look.detail),
                                            style: Theme.of(ctx)
                                                .textTheme
                                                .bodySmall),
                                        trailing:
                                            look == current.choice ? Icon(Icons.check_circle_rounded, color: p.accent) : null,
                                        onTap: () => Navigator.pop(ctx, look))))
                        ])),
                actions: [
                  TextButton(
                      onPressed: () => showLicensePage(
                          context: ctx,
                          applicationName: '모눈',
                          applicationVersion: studioVersion),
                      child: const UiLabel('라이선스')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const UiLabel('닫기'))
                ]);
          }));
  if (choice != null && context.mounted) current.choose(choice);
}

class _MiniTheme extends StatelessWidget {
  final StudioPalette p;
  const _MiniTheme(this.p);
  @override
  Widget build(BuildContext context) => Container(
      width: 66,
      height: 46,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: p.canvas,
          border: Border.all(color: context.studio.divider),
          borderRadius: BorderRadius.circular(7)),
      child: Row(children: [
        Container(
            width: 21,
            color: p.panel,
            alignment: Alignment.center,
            child: Container(
                width: 13,
                height: 13,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: p.accent, borderRadius: BorderRadius.circular(3)),
                child: Text('井',
                    style:
                        TextStyle(color: p.contrast, fontSize: 9, height: 1)))),
        Expanded(
            child: Center(
                child: Container(
                    width: 27,
                    height: 34,
                    color: p.paper,
                    child: Icon(Icons.view_column_outlined,
                        color: sheetInk, size: 19))))
      ]));
}
