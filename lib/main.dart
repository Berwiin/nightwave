import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_controller.dart';
import 'core/audio_handler.dart';
import 'core/library.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';
import 'ui/tilt.dart';
import 'ui/widgets/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Skin.load();
  await GlassBg.loadShader();
  // Snimac naklonu jen pro skiny s odlesky (chrom, sklo).
  void syncTilt() => Tilt.setActive(Skin.current.value.finish != Finish.flat);
  syncTilt();
  Skin.current.addListener(syncTilt);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final audio = await AudioService.init<RadioAudioHandler>(
    builder: RadioAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'cz.wave.nightwave.audio',
      androidNotificationChannelName: 'Rádio',
      rewindInterval: Duration(seconds: 10),
      fastForwardInterval: Duration(seconds: 30),
    ),
  );

  final app = AppController(library: LibraryService(), audio: audio);
  runApp(NightwaveApp(app: app));
  await app.init();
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

  @override
  Widget build(BuildContext context) {
    // Pri zmene skinu se cela aplikace postavi znovu s novymi barvami.
    return ValueListenableBuilder<RetroPalette>(
      valueListenable: Skin.current,
      builder: (context, palette, _) => MaterialApp(
        key: ValueKey(palette.id),
        title: 'Nightwave',
        debugShowCheckedModeBanner: false,
        theme: buildRetroTheme(),
        themeMode: palette.isLight ? ThemeMode.light : ThemeMode.dark,
        home: HomeScreen(app: widget.app),
      ),
    );
  }
}
