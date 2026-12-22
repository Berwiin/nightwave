import 'dart:async';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/l10n.dart';
import '../core/app_controller.dart';
import '../core/plat.dart';
import 'frame.dart';
import 'library_screen.dart';
import 'desktop.dart';
import 'sheets.dart';
import 'speed_sheet.dart';
import 'theme.dart';
import 'widgets/collection_bar.dart';
import 'widgets/controls.dart';
import 'widgets/now_playing.dart';
import 'widgets/retro_button.dart';
import 'widgets/screen_panel.dart';
import 'widgets/visualizer.dart';
import 'widgets/wmp_visual.dart';
import 'widgets/glass.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.app});
  final AppController app;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  AppController get app => widget.app;

  // Zvetseni Windows vizualizace: 0 normalne, 1 jen vizualizace s hlasitosti
  // a pauzou, 2 pres celou obrazovku (pod ni zustava predchozi rozlozeni).
  int _view = 0;
  int _viewBeforeFull = 0;
  late final AnimationController _fullCtl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
  Rect? _fromRect;
  bool _fullUi = true;
  Timer? _fullUiTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(_onApp);
    if (Plat.android) app.addListener(_offerStorage);
  }

  /// Android: jednou nabidne slozku Nightwave primo v ulozisti telefonu,
  /// aby se do ni daly soubory kopirovat ve velkem jako na iPhonu.
  Future<void> _offerStorage() async {
    if (app.loading || !app.askStorage || !mounted) return;
    app.removeListener(_offerStorage);
    app.storageAsked();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await askForStorage(context);
    });
  }

  /// Vizualizaci uz nejde zvetsit (vypnuta, audioknihy): zpet do normalu.
  void _onApp() {
    if (_view == 0 || _zoomable || !mounted) return;
    if (_view == 2) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (_view == 2 && Plat.desktop) AudioAnalyzer.setFullScreen(false);
    AppFrame.full.value = false;
    _fullUiTimer?.cancel();
    _fullCtl.value = 0;
    setState(() => _view = 0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(_onApp);
    app.removeListener(_offerStorage);
    _fullUiTimer?.cancel();
    _fullCtl.dispose();
    if (_view == 2) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  /// Vizualizace jde zvetsit jen u radia, kdyz je zapnuta a neco je naladeno.
  bool get _zoomable => !app.isBooks && app.wmpOn && app.station != null;

  /// Rozlozeni "jen vizualizace" (i pod celou obrazovkou, kdyz se z nej prislo).
  bool get _focusLayout => _zoomable && (_view == 1 || (_view == 2 && _viewBeforeFull == 1));

  void _setView(int v) {
    HapticFeedback.selectionClick();
    setState(() => _view = v);
  }

  /// [from]: tlacitko na displeji, podle nej se najde plocha obrazku,
  /// ze ktere vizualizace vyleti.
  void _enterFull(BuildContext from) {
    HapticFeedback.mediumImpact();
    final box = from.findAncestorRenderObjectOfType<RenderClipRRect>();
    _fromRect = box != null && box.hasSize ? box.localToGlobal(Offset.zero, ancestor: context.findRenderObject()) & box.size
        : null;
    _viewBeforeFull = _view == 2 ? _viewBeforeFull : _view;
    setState(() => _view = 2);
    AppFrame.full.value = true;
    if (Plat.desktop) AudioAnalyzer.setFullScreen(true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _fullCtl.forward(from: 0);
    _pokeFullUi();
  }

  Future<void> _exitFull() async {
    if (_view != 2 || _fullCtl.status == AnimationStatus.reverse) return;
    HapticFeedback.selectionClick();
    _fullUiTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (Plat.desktop) AudioAnalyzer.setFullScreen(false);
    await _fullCtl.reverse();
    AppFrame.full.value = false;
    if (!mounted) return;
    setState(() => _view = _viewBeforeFull);
  }

  /// Na cele obrazovce: kratce ukaze tlacitko zpet a napovedu.
  void _pokeFullUi() {
    _fullUiTimer?.cancel();
    if (!_fullUi) setState(() => _fullUi = true);
    _fullUiTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _fullUi = false);
    });
  }

  void _shiftPreset(int dir) {
    HapticFeedback.selectionClick();
    final n = WmpVisual.presetCount;
    app.setWmpPreset((app.wmpPreset + dir + n) % n);
  }

  /// Vizualizace z Windows Media Playeru (na displeji, nebo pres celou obrazovku).
  Widget _wmp({required bool full}) => WmpVisual(
        preset: app.wmpPreset,
        random: app.wmpRandom,
        interval: app.wmpInterval,
        style: app.wmpStyle,
        stack: app.wmpStack,
        showName: app.pop('wmp'),
        interactive: !full,
        onNext: (p) {
          HapticFeedback.selectionClick();
          app.setWmpPreset(p);
        },
      );

  /// Tlacitka vpravo dole na vizualizaci: vlevo vzdy zvetsit / zmensit,
  /// vpravo vzdy cela obrazovka.
  Widget _zoomButtons() {
    final focus = _focusLayout;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ZoomChip(
          icon: focus ? Icons.close_fullscreen_rounded : Icons.open_in_full_rounded,
          onTap: () => _setView(focus ? 0 : 1),
        ),
        const SizedBox(width: 6),
        Builder(builder: (c) => _ZoomChip(icon: Icons.fullscreen_rounded, onTap: () => _enterFull(c))),
      ],
    );
  }

  /// Vizualizace pres celou obrazovku: vyleti z displeje a roztahne se.
  Widget _fullOverlay() {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final visual = _wmp(full: true);
        return AnimatedBuilder(
          animation: _fullCtl,
          child: visual,
          builder: (context, child) {
            final t = Curves.easeInOutCubic.transform(_fullCtl.value);
            final mq = MediaQuery.of(context);
            final full = Offset.zero & mq.size;
            final from = _fromRect ?? Rect.fromCenter(center: full.center, width: full.width * 0.8, height: full.height * 0.4);
            final r = Rect.lerp(from, full, t)!;
            final ui = _fullUi ? t : 0.0;
            return Stack(
              children: [
                Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Colors.black.withValues(alpha: t)))),
                // Vyleti z displeje: zacina pruhledne nad vizualizaci na displeji.
                Positioned.fromRect(
                  rect: r,
                  child: Opacity(
                    opacity: (t * 2.5).clamp(0.0, 1.0),
                    child: ClipRRect(borderRadius: BorderRadius.circular(7 + 10 * (1 - t)), child: child),
                  ),
                ),
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pokeFullUi,
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v.abs() > 200) _shiftPreset(v < 0 ? 1 : -1);
                    },
                    onVerticalDragEnd: (d) {
                      if ((d.primaryVelocity ?? 0) > 300) _exitFull();
                    },
                  ),
                ),
                Positioned(
                  top: mq.padding.top + 12,
                  right: 16,
                  child: IgnorePointer(
                    ignoring: !_fullUi,
                    child: AnimatedOpacity(
                      opacity: ui,
                      duration: const Duration(milliseconds: 300),
                      child: _ZoomChip(icon: Icons.close_fullscreen_rounded, onTap: _exitFull, big: true),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: mq.padding.bottom + 18,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: ui,
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        Plat.desktop
                            ? tr('PŘETÁHNI DO STRANY: DALŠÍ EFEKT · ESC: ZPĚT')
                            : tr('PŘEJEĎ DO STRANY: DALŠÍ EFEKT · DOLŮ: ZPĚT'),
                        textAlign: TextAlign.center,
                        style: RetroText.mono(17, color: Colors.white.withValues(alpha: 0.75), spacing: 1),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Po navratu z aplikace Soubory muzou byt v knihovne nove soubory.
    if (state == AppLifecycleState.resumed) app.refresh();
    // Pri odchodu z aplikace ulozit misto v audioknize.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) app.saveBookProgress();
  }

  void _openLibrary() {
    if (AppFrame.isWide(context)) {
      showSettingsWindow(context, app);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LibraryScreen(app: app, books: app.isBooks)));
  }

  void _openLogoSheet() {
    if (app.isBooks) {
      if (app.books.isEmpty) return _openLibrary();
      showBookSheet(context, app, onManage: _openLibrary);
    } else {
      if (app.folders.isEmpty) return _openLibrary();
      showFolderSheet(context, app, onManage: _openLibrary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = AnnotatedRegion<SystemUiOverlayStyle>(
      value: Skin.overlay,
      child: Stack(
        children: [
          Positioned.fill(child: _scaffold()),
          if (_view == 2 && _zoomable) Positioned.fill(child: _fullOverlay()),
        ],
      ),
    );
    if (!Plat.desktop) return body;
    void volume(double d) => app.volumeIsApp ? app.setAppVolume(app.appVolume + d) : app.setVolume(app.volume + d);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () => app.hasContent ? app.togglePlay() : null,
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => app.isBooks ? app.skipForward() : app.next(),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => app.isBooks ? app.skipBack() : app.previous(),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => volume(0.05),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => volume(-0.05),
        const SingleActivator(LogicalKeyboardKey.escape): _exitFull,
        for (var i = 0; i < AppController.presetCount; i++)
          SingleActivator([
            LogicalKeyboardKey.digit1,
            LogicalKeyboardKey.digit2,
            LogicalKeyboardKey.digit3,
            LogicalKeyboardKey.digit4,
            LogicalKeyboardKey.digit5,
          ][i]): () => app.playPreset(i),
      },
      child: Focus(autofocus: true, child: body),
    );
  }

  Widget _scaffold() {
    return Scaffold(
        backgroundColor: Colors.transparent,
        body: ListenableBuilder(
          listenable: app,
          // U Liquid Glass je za vsim rozmazany obrazek prave hrajici stanice.
          builder: (context, child) => GlassBackground(
            artPath: app.isBooks ? (app.episode?.artPath ?? app.book?.artPath) : app.station?.artPath,
            child: child!,
          ),
          child: SafeArea(
          child: ListenableBuilder(
            listenable: app,
            builder: (context, _) {
              if (app.loading) {
                return Center(child: Text(tr('Zahřívám elektronky…'), style: RetroText.mono(22, color: RetroColors.textDim)));
              }
              final books = app.isBooks;
              final onAir = app.isOn;
              if (AppFrame.isWide(context)) return DeskDrop(app: app, child: _wideBody(books, onAir));
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                child: Column(
                  children: [
                    _Fold(
                      open: !_focusLayout,
                      child: Column(
                        children: [
                          _TopBar(
                      books: books,
                      onAir: onAir,
                      onSettings: _openLibrary,
                      onMode: _toggleMode,
                      onLogo: _openLogoSheet,
                      onLamp: app.hasContent ? app.powerToggle : null,
                    ),
                          const SizedBox(height: 8),
                          CollectionBar(
                            name: books ? app.book?.name : app.folder?.name,
                            placeholder: books ? tr('Přidat knihy') : tr('Přidat rádia'),
                            info: books ? app.book?.chapterLabel : app.folder?.countLabel,
                            books: books,
                            onTap: _openLogoSheet,
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                    // Plynuly prechod mezi radiem a audioknihami: stary obsah
                    // jemne zmizi a zmensi se, novy se vynori.
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 520),
                        reverseDuration: const Duration(milliseconds: 360),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.965, end: 1.0).animate(anim),
                            child: child,
                          ),
                        ),
                        layoutBuilder: (current, previous) => Stack(
                          fit: StackFit.expand,
                          children: [...previous, if (current != null) current],
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(books),
                          child: _modeBody(books),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          ),
        ),
    );
  }

  void _toggleMode() {
    app.toggleMode();
    // Po dobehnuti animace sklo prepocita, co je za nim.
    Future<void>.delayed(const Duration(milliseconds: 600), GlassBg.nudge);
  }

  /// Okno na sirku: vlevo slozky, vedle skladby, vpravo velky displej
  /// a pres celou sirku dole ovladaci pult.
  Widget _wideBody(bool books, bool onAir) {
    final focus = !books && _focusLayout;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SideFold(
                  open: !focus,
                  width: 266,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: DeskSidebar(app: app, onSettings: _openLibrary, onMode: _toggleMode),
                  ),
                ),
                SideFold(
                  open: !focus,
                  width: 344,
                  child: Padding(padding: const EdgeInsets.only(right: 14), child: DeskList(app: app)),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: [...previous, if (current != null) current],
                    ),
                    child: KeyedSubtree(key: ValueKey(books), child: books ? _bookScreen() : _radioScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 146,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 252, child: _wideTransport(books, onAir)),
                const SizedBox(width: 14),
                Expanded(child: books ? _bookPanel() : _radioPanel()),
                const SizedBox(width: 14),
                SizedBox(
                  width: 316,
                  child: books
                      ? DeskSpeed(app: app)
                      : Column(
                          children: [
                            _presets(),
                            const Expanded(child: Center(child: SpeakerGrille())),
                          ],
                        ),
                ),
                const SizedBox(width: 14),
                SizedBox(width: 62, child: _volumeBar()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideTransport(bool books, bool onAir) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(child: PlayPauseToggle(playing: onAir, onTap: app.hasContent ? app.togglePlay : null)),
              const SizedBox(width: 10),
              OnAirLamp(onAir: onAir, onTap: app.hasContent ? app.powerToggle : null),
            ],
          ),
          if (books)
            RetroSegment(children: [
              SegmentCell(icon: Icons.skip_previous_rounded, onTap: app.hasEpisodes ? app.previousEpisode : null),
              SegmentCell(icon: Icons.replay_10_rounded, size: 27, onTap: app.hasEpisodes ? app.skipBack : null),
              SegmentCell(icon: Icons.forward_30_rounded, size: 27, onTap: app.hasEpisodes ? app.skipForward : null),
              SegmentCell(
                icon: Icons.skip_next_rounded,
                onTap: app.episodeIndex < app.episodes.length - 1 ? app.nextEpisode : null,
              ),
            ])
          else
            RetroSegment(children: [
              SegmentCell(icon: Icons.skip_previous_rounded, onTap: app.stations.length > 1 ? app.previous : null),
              SegmentCell(icon: Icons.skip_next_rounded, onTap: app.stations.length > 1 ? app.next : null),
            ]),
        ],
      );

  Widget _volumeBar() => VolumeBar(
        phone: app.volume,
        app: app.appVolume,
        appSelected: app.volumeIsApp,
        onPhone: app.setVolume,
        onApp: app.setAppVolume,
        onSelect: app.setVolumeTarget,
      );

  /// Vse pod hornim panelem pro dany rezim. V rezimu "jen vizualizace" se
  /// ostatni plynule slozi a z panelu s informacemi zbyde prehrat/pauza.
  Widget _modeBody(bool books) {
    final focus = !books && _focusLayout;
    return Column(
      children: [
        Expanded(child: books ? _bookScreen() : _radioScreen()),
        _Fold(
          open: !focus,
          child: Column(
            children: [
              const SizedBox(height: 12),
              books ? _bookChannel() : _radioChannel(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 146,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Panel s vizualizerem zustava i v rezimu "jen vizualizace" (jen
              // neviditelny): z nej bere hudbu i Windows vizualizace.
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      ignoring: focus,
                      child: AnimatedOpacity(
                        opacity: focus ? 0 : 1,
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeInOut,
                        child: AnimatedScale(
                          scale: focus ? 0.92 : 1,
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeInOutCubic,
                          child: books ? _bookPanel() : _radioPanel(),
                        ),
                      ),
                    ),
                    if (!books)
                      IgnorePointer(
                        ignoring: !focus,
                        child: AnimatedOpacity(
                          opacity: focus ? 1 : 0,
                          duration: const Duration(milliseconds: 460),
                          curve: Curves.easeInOut,
                          child: AnimatedScale(
                            scale: focus ? 1 : 0.85,
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutBack,
                            child: _focusPlay(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 58,
                child: _volumeBar(),
              ),
            ],
          ),
        ),
        _Fold(
          open: !focus,
          child: Column(
            children: [
              const SizedBox(height: 14),
              books ? _bookControls() : _radioControls(),
              if (!books) ...[
                const SizedBox(height: 12),
                _presets(),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// V rezimu "jen vizualizace": velke prehrat/pauza vedle hlasitosti.
  Widget _focusPlay() => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: PlayPauseToggle(playing: app.isOn, onTap: app.hasStations ? app.togglePlay : null),
        ),
      );

  // ---------------- radio ----------------

  Widget _radioScreen() => ScreenPanel(
        station: app.station,
        tuning: app.isTuning,
        tuneProfile: app.audio.tuneProfile.value,
        signal: app.audio.signal,
        onAir: app.isOn,
        emptyAction: _openLibrary,
        showAlt: app.wmpOn,
        onToggleAlt: app.toggleWmp,
        altVisual: app.wmpOn ? _wmp(full: false) : null,
        cornerAction: _view == 2 ? null : _zoomButtons(),
        nonStop: app.nonStop,
        onNonStop: () {
          HapticFeedback.selectionClick();
          app.setNonStop(!app.nonStop);
          if (app.pop('nonstop')) {
            _toast(app.nonStop
              ? tr('Nonstop: rádio hraje dál, i když pustíš hudbu v jiné aplikaci')
              : tr('Normál: jiná hudební aplikace rádio zastaví'));
          }
        },
      );

  void _toast(String t) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 2)));
  }

  Widget _radioChannel() {
    final station = app.station;
    return ChannelSelector(
      prefix: tr('Kanál: '),
      label: station == null
          ? tr('Žádná stanice')
          : app.isTuning
              ? tr('FM {0} · ladím…', [station.frequency])
              : station.title,
      onTap: app.hasStations ? () => showStationSheet(context, app) : _openLibrary,
    );
  }

  Widget _radioPanel() => NowPlayingPanel(
        station: app.station,
        folderName: app.folder?.name,
        onAir: app.isOn,
        tuning: app.isTuning,
        detail: app.mixNowPlaying,
        visualizer: Visualizer(
          audio: app.audio,
          station: app.station,
          active: app.isOn,
          mode: app.visMode,
          colors: app.visColors,
          dynamics: app.visDyn,
          onLongPress: () {
            HapticFeedback.mediumImpact();
            app.cycleVisMode(Visualizer.modeCount);
            if (app.pop('vis')) _toast(tr('Vizualizér: {0}', [tr(Visualizer.modeNames[app.visMode])]));
          },
        ),
      );

  Widget _radioControls() => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: PlayPauseToggle(playing: app.isOn, onTap: app.hasStations ? app.togglePlay : null),
          ),
          const Expanded(flex: 4, child: SpeakerGrille()),
          Expanded(
            flex: 5,
            child: RetroSegment(children: [
              SegmentCell(icon: Icons.skip_previous_rounded, onTap: app.stations.length > 1 ? app.previous : null),
              SegmentCell(icon: Icons.skip_next_rounded, onTap: app.stations.length > 1 ? app.next : null),
            ]),
          ),
        ],
      );

  /// Pet predvoleb: klepnuti naladi, podrzeni ulozi aktualni stanici.
  Widget _presets() {
    void toast(String t) {
      if (!app.pop('presets')) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 2)));
    }

    return Row(
      children: [
        for (var i = 0; i < AppController.presetCount; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: PresetButton(
              number: i + 1,
              name: app.presetStation(i)?.title,
              active: app.isPresetActive(i),
              onTap: () {
                if (app.presetStation(i) == null) {
                  toast(tr('Podrž tlačítko a uloží se sem právě naladěná stanice'));
                } else {
                  app.playPreset(i);
                }
              },
              onLongPress: () {
                if (app.station == null) return toast(tr('Nejdřív nalaď stanici'));
                final saved = app.storePreset(i);
                toast(saved ? tr('Uloženo na předvolbu {0}', [i + 1]) : tr('Předvolba {0} vymazána', [i + 1]));
              },
            ),
          ),
        ],
      ],
    );
  }

  // ---------------- audioknihy ----------------

  String get _chapterTag {
    final n = app.episodes.length;
    final i = app.episodeIndex;
    return n == 0 || i < 0 ? tr('KAPITOLA') : tr('KAPITOLA {0}/{1}', [i + 1, n]);
  }

  Widget _bookScreen() => ScreenPanel(
        station: app.episode,
        tuning: false,
        onAir: app.isOn,
        emptyAction: _openLibrary,
        bookMode: true,
        chapterTag: _chapterTag,
        artOverride: app.book?.artPath,
        emptyTitle: app.books.isEmpty ? tr('ŽÁDNÁ KNIHA') : tr('PRÁZDNÁ KNIHA'),
        emptyHint: app.books.isEmpty ? tr('Klepni a přidej audioknihu') : tr('Klepni a přidej kapitoly'),
      );

  Widget _bookChannel() => ChannelSelector(
        prefix: tr('Kapitola: '),
        label: app.episode?.title ?? tr('Žádná kapitola'),
        onTap: app.hasEpisodes ? () => showEpisodeSheet(context, app) : _openLibrary,
      );

  Widget _bookPanel() => BookPanel(
        episode: app.episode,
        bookName: app.book?.name,
        chapterLabel: app.episodeIndex < 0 || app.episodes.isEmpty
            ? tr('bez kapitol')
            : tr('kapitola {0} z {1}', [app.episodeIndex + 1, app.episodes.length]),
        playing: app.isOn,
        positionStream: app.audio.positionStream,
        duration: app.audio.duration,
        speed: app.bookSpeed,
        onSeek: app.seek,
        onSpeed: AppFrame.isWide(context) ? null : () => showSpeedSheet(context, app),
      );

  Widget _bookControls() => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: PlayPauseToggle(playing: app.isOn, onTap: app.hasEpisodes ? app.togglePlay : null),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: RetroSegment(children: [
              SegmentCell(icon: Icons.replay_10_rounded, size: 28, onTap: app.hasEpisodes ? app.skipBack : null),
              SegmentCell(icon: Icons.forward_30_rounded, size: 28, onTap: app.hasEpisodes ? app.skipForward : null),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: RetroSegment(children: [
              SegmentCell(icon: Icons.skip_previous_rounded, onTap: app.hasEpisodes ? app.previousEpisode : null),
              SegmentCell(
                icon: Icons.skip_next_rounded,
                onTap: app.episodeIndex < app.episodes.length - 1 ? app.nextEpisode : null,
              ),
            ]),
          ),
        ],
      );
}

/// Cast obrazovky, ktera se plynule slozi (zmensi a zmizi) a zase rozbali.
class _Fold extends StatelessWidget {
  const _Fold({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 480),
      reverseDuration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SizeTransition(sizeFactor: anim, axisAlignment: -1, child: child),
      ),
      child: open
          ? KeyedSubtree(key: const ValueKey(true), child: child)
          : const SizedBox(key: ValueKey(false), width: double.infinity),
    );
  }
}

/// Male tlacitko na displeji (zvetseni vizualizace), styl jako prepinac obrazku.
class _ZoomChip extends StatelessWidget {
  const _ZoomChip({required this.icon, required this.onTap, this.big = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final s = big ? 42.0 : 30.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: s,
        height: s * 0.82,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          border: Border.all(color: RetroColors.screenFaint, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          transitionBuilder: (child, anim) => RotationTransition(
            turns: Tween<double>(begin: -0.25, end: 0).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Icon(icon, key: ValueKey(icon), size: big ? 24 : 17, color: RetroColors.screenText),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.books,
    required this.onAir,
    required this.onSettings,
    required this.onMode,
    required this.onLogo,
    required this.onLamp,
  });

  final bool books;
  final bool onAir;
  final VoidCallback onSettings;
  final VoidCallback onMode;
  final VoidCallback onLogo;
  final VoidCallback? onLamp;

  /// Sirka leve skupiny tlacitek (nastaveni + prepinac) a mezera k logu.
  static const _sideClearance = 46.0 + 6 + 46 + 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) => _bar(context, c.maxWidth));
  }

  Widget _bar(BuildContext context, double width) {
    // Na uzsich telefonech (vetsina Androidu) se logo zmensi, aby melo
    // po stranach stejnou mezeru jako na iPhonu a nelepilo se na tlacitka.
    final logoWidth = (width - 2 * _sideClearance - 12).clamp(120.0, 178.0);
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RetroButton(
                  width: 46,
                  height: 52,
                  onTap: onSettings,
                  child: const Icon(Icons.settings_outlined, size: 23),
                ),
                const SizedBox(width: 6),
                ModeSwitch(books: books, onTap: onMode),
              ],
            ),
          ),
          // Vyber slozky nebo knihy je v poli pod listou, logo ho otevre taky.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onLogo();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NightwaveLogo(books: books, width: logoWidth),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: OnAirLamp(onAir: onAir, onTap: onLamp),
          ),
        ],
      ),
    );
  }
}

/// Logo: NIGHTWAVE v leskem chromu s cernym obrysem a pres jeho konec
/// zarici psane FM. Hotovy obrazek (presne podle schvaleneho navrhu),
/// ruzova verze pro radio, oranzova pro audioknihy, s plynulym prolnutim.
class NightwaveLogo extends StatelessWidget {
  const NightwaveLogo({super.key, required this.books, this.width = 178});
  final bool books;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 38 * width / 178,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: Image.asset(
          books ? 'assets/logo/logo_books.png' : 'assets/logo/logo_radio.png',
          key: ValueKey(books),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
