import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';

import 'core/l10n.dart';
import 'core/app_controller.dart';
import 'core/audio_handler.dart';
import 'core/library.dart';
import 'core/plat.dart';
import 'ui/app_icons.dart';
import 'ui/frame.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';
import 'ui/tilt.dart';
import 'ui/widgets/glass.dart';

Future<void> main() => start();

/// Spusteni aplikace. Vraci ovladani, pouzivaji ho i testy.
Future<AppController> start() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Windows nema vlastni prehravac just_audio, hraje se pres libmpv.
  if (Plat.windows) {
    JustAudioMediaKit.title = 'Nightwave';
    JustAudioMediaKit.ensureInitialized(linux: false);
  }
  await L.load();
  await Skin.load();
  await GlassBg.loadShader();
  // Snimac naklonu jen pro skiny s odlesky (chrom, sklo).
  void syncTilt() => Tilt.setActive(Skin.current.value.finish != Finish.flat);
  syncTilt();
  Skin.current.addListener(syncTilt);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final audio = await AudioService.init<RadioAudioHandler>(
    builder: RadioAudioHandler.new,
    config: AudioServiceConfig(
      androidNotificationChannelId: 'cz.wave.nightwave.audio',
      androidNotificationChannelName: tr('Rádio'),
      rewindInterval: const Duration(seconds: 10),
      fastForwardInterval: const Duration(seconds: 30),
      // Pozastavene radio jde z oznameni znovu pustit i po delsi dobe.
      androidStopForegroundOnPause: false,
      androidNotificationIcon: 'drawable/ic_stat_nightwave',
    ),
  );

  final app = AppController(library: LibraryService(), audio: audio);
  runApp(NightwaveApp(app: app));
  await app.init();
  if (Plat.desktop) await AppIcons.load();
  return app;
}

class NightwaveApp extends StatefulWidget {
  const NightwaveApp({super.key, required this.app});
  final AppController app;

  @override
  State<NightwaveApp> createState() => _NightwaveAppState();
}

class _NightwaveAppState extends State<NightwaveApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Telefon prepnul svetly / tmavy rezim: skin se prizpusobi (pokud ma).
  @override
  void didChangePlatformBrightness() => Skin.apply();

  /// Zmena jazyka systemu (pokud se jim aplikace ridi).
  @override
  void didChangeLocales(List<Locale>? locales) => L.apply();

  @override
  Widget build(BuildContext context) {
    // Pri zmene skinu nebo jazyka se cela aplikace postavi znovu s novymi barvami.
    return ListenableBuilder(
      listenable: Listenable.merge([Skin.current, L.lang]),
      builder: (context, _) {
        final palette = Skin.current.value;
        return MaterialApp(
        key: ValueKey('${palette.id} ${L.lang.value}'),
        title: 'Nightwave',
        debugShowCheckedModeBanner: false,
        theme: buildRetroTheme(),
        themeMode: palette.isLight ? ThemeMode.light : ThemeMode.dark,
        scrollBehavior: const AppScroll(),
        builder: (context, child) => AppFrame(child: child!),
        home: HomeScreen(app: widget.app),
      );
      },
    );
  }
}
