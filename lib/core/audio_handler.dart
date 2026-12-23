import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:call_observer/call_observer.dart';
import 'package:flutter/animation.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'live_clock.dart';
import 'mix.dart';
import 'models.dart';
import 'plat.dart';

/// Co prave prehravac dela: zive radio, nebo audioknihu.
enum PlayMode { radio, book }

/// Prehravac radia a audioknih. Bezi i na pozadi a ovlada se i ze zamcene obrazovky.
///
/// Prepnuti stanice probiha jako ladeni skutecneho radia:
/// 1. puvodni stanice zeslabne a prelije se do sumu,
/// 2. chvili se "ladi" (nahodny druh sumu, nahodna delka),
/// 3. nova stanice pomalu vyplave a sum pod ni jeste chvili dozniva.
class RadioAudioHandler extends BaseAudioHandler {
  RadioAudioHandler() {
    _ready = _init();
  }

  /// Pocet souboru assets/audio/static_N.wav.
  static const _noiseVariants = 6;

  /// Nastaveni uzivatele: sum pri ladeni a jeho hlasitost (0 az 1).
  static const defaultNoise = 0.6;
  bool noiseOn = true;
  double noiseVolume = defaultNoise;

  /// Hlasitost sumu vuci stanici (stanice hraje na 1.0).
  double get _noiseLevel => noiseOn ? 0.5 * noiseVolume : 0;

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _noise = AudioPlayer();

  /// Hlas DJ, ktery u mixovanych radii mluvi pres pisnicku.
  final AudioPlayer _voice = AudioPlayer();

  /// Ztlumeni hudby, kdyz mluvi DJ (1 = bez ztlumeni).
  double _duck = 1.0;

  /// "Brum" starych reproduktoru, kdyz telefonu prichazi hovor.
  final AudioPlayer _gsm = AudioPlayer();
  bool _gsmReady = false;
  bool _gsmPlaying = false;
  late final Future<void> _ready;

  List<Station> _stations = const [];
  String? _loadedPath;
  int _lastVariant = 0;
  int _token = 0;
  final _rand = Random();

  /// Index prave naladene stanice v aktualni slozce.
  final ValueNotifier<int> currentIndex = ValueNotifier(-1);

  /// True behem "ladeni", kdy hraje jen sum.
  final ValueNotifier<bool> tuning = ValueNotifier(false);

  /// Profil prave probihajiciho ladeni (pro obrazovku).
  final ValueNotifier<TuneProfile> tuneProfile = ValueNotifier(TuneProfile.none);

  /// Sila zachyceneho signalu behem ladeni: 0 cisty sum, vic = prosvita stanice.
  final ValueNotifier<double> signal = ValueNotifier(0);

  /// Co chce posluchac: radio zapnute nebo vypnute.
  final ValueNotifier<bool> wantPlaying = ValueNotifier(false);

  bool _busy = false;

  // ---------- rezim audioknihy ----------
  PlayMode mode = PlayMode.radio;
  List<Station> _episodes = const [];
  String _bookTitle = '';
  double _bookSpeed = 1.0;

  /// Index prave prehravane kapitoly.
  final ValueNotifier<int> episodeIndex = ValueNotifier(-1);

  /// Zavola se, kdyz dohraje posledni kapitola knihy.
  VoidCallback? onBookFinished;

  /// Kapitola dohrala az do konce (pro fajfku v seznamu kapitol).
  void Function(Station episode)? onEpisodeDone;

  Stream<Duration> get positionStream => _player.positionStream;

  // ---- pro vizualizer ----

  /// Hraje prave radio (ne audiokniha)?
  bool get radioPlaying => mode == PlayMode.radio && _player.playing;

  /// Opravdu neco zni (stanice, kniha, nebo sum pri ladeni).
  bool get audible => _player.playing || _noise.playing;

  /// Jak nahlas je hudba v ramci prelinani (0 pri ladeni, 1 normalne).
  double get musicLevel => _player.playing ? _volOf(_player).clamp(0.0, 1.0) : 0.0;

  /// Jak silny je sum ladeni (0..1).
  double get noiseLevel => _noise.playing && _noiseLevel > 0 ? (_volOf(_noise) / _noiseLevel).clamp(0.0, 1.0) : 0.0;
  Duration get position => _player.position;
  Duration? get duration => _player.duration;
  double get bookSpeed => _bookSpeed;
  List<Station> get episodes => _episodes;

  /// Obrazek pro zamcenou obrazovku a CarPlay, kdyz soubor zadny nema:
  /// ikona aplikace (zkopirovana z assets do souboru, iOS potrebuje cestu).
  Uri? _defaultArt;

  Future<void> _prepareDefaultArt() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'now_playing_default.jpg'));
      // Pokazde znovu, at odpovida aktualni ikone aplikace.
      final data = await rootBundle.load('assets/icon/now_playing.jpg');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      _defaultArt = Uri.file(file.path);
    } catch (e) {
      debugPrint('Vychozi obrazek nelze pripravit: $e');
    }
  }

  /// Obal pro kapitolu: jeji obrazek, jinak obal knihy, jinak ikona aplikace.
  Uri? _episodeArt(Station e) {
    if (e.artPath != null) return Uri.file(e.artPath!);
    for (final x in _episodes) {
      if (x.artPath != null) return Uri.file(x.artPath!);
    }
    return _defaultArt;
  }

  Future<void> _init() async {
    await _prepareDefaultArt();
    await configureSession();
    final session = await AudioSession.instance;
    // Konec hovoru nebo jine preruseni: v rezimu nonstop radio samo pokracuje.
    session.interruptionEventStream.listen((event) {
      if (!event.begin) _resumeIfNonStop();
    });

    _player.playbackEventStream.listen((_) => _broadcast(), onError: (Object e, StackTrace st) {
      debugPrint('Chyba prehravace: $e');
    });
    _player.playingStream.listen((playing) {
      if (playing) {
        wantPlaying.value = true;
      } else if (!_busy) {
        // Napr. preruseni hovorem nebo odpojenim sluchatek.
        wantPlaying.value = false;
        _noise.pause();
      }
      _broadcast();
    });
    _player.currentIndexStream.listen(_onMixIndex);
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed && mode == PlayMode.book && !_busy) {
        _onEpisodeCompleted();
      }
    });
    await _player.setLoopMode(LoopMode.one);
    await _noise.setLoopMode(LoopMode.one);

    try {
      await _gsm.setAsset('assets/audio/call_buzz.mp3');
      _gsmReady = true;
    } catch (e) {
      debugPrint('Zvuk hovoru nelze nacist: $e');
    }
    // Hlidani hovoru zatim umi jen iOS.
    if (Platform.isIOS) {
      CallObserver.events.listen((state) {
        if (state == 'incoming') _playCallBuzz();
      });
    }
  }

  /// Prichozi hovor: pres radio se ozve brum jako ze starych PC repraku.
  /// Konec zvuku zustava vzdy cely, zacatek se nahodne zkrati (0 az 1,8 s).
  Future<void> _playCallBuzz() async {
    if (!_gsmReady || _gsmPlaying || !wantPlaying.value) return;
    _gsmPlaying = true;
    try {
      final skip = Duration(milliseconds: _rand.nextInt(1800));
      await _gsm.seek(skip);
      await _setVol(_gsm, 0);
      unawaited(_gsm.play());
      // Radio se ztlumi, brum rychle nabehne.
      final duck = _volOf(_player);
      unawaited(_rampRaw(_player, duck, duck * 0.35, const Duration(milliseconds: 150)));
      await _rampRaw(_gsm, 0, 0.9, const Duration(milliseconds: 90));
      final total = _gsm.duration ?? const Duration(seconds: 6);
      final left = total - skip - const Duration(milliseconds: 90);
      if (left > Duration.zero) await Future<void>.delayed(left);
      await _gsm.pause();
      if (wantPlaying.value && !_busy) {
        await _rampRaw(_player, _volOf(_player), 1, const Duration(milliseconds: 400));
      }
    } catch (e) {
      debugPrint('Brum hovoru: $e');
    } finally {
      _gsmPlaying = false;
    }
  }

  /// Zmena hlasitosti, kterou neprerusi ladeni (pro brum hovoru).
  Future<void> _rampRaw(AudioPlayer p, double from, double to, Duration d) async {
    const step = Duration(milliseconds: 30);
    final steps = max(1, d.inMilliseconds ~/ step.inMilliseconds);
    for (var s = 1; s <= steps; s++) {
      try {
        await _setVol(p, from + (to - from) * s / steps);
      } catch (_) {
        return;
      }
      await Future<void>.delayed(step);
    }
  }

  /// Prepnuti zpet do radia: smycka a normalni rychlost.
  Future<void> _enterRadio() async {
    if (mode == PlayMode.radio) return;
    mode = PlayMode.radio;
    _loadedPath = null;
    episodeIndex.value = -1;
    await _player.setLoopMode(LoopMode.one);
    await _player.setSpeed(1.0);
  }

  // ---------- audio session: neprerusovat jine aplikace, dokud nic nehraje ----------

  /// Klidovy rezim: aplikace se "mixuje" s ostatnimi, takze otevreni aplikace
  /// (nebo nastavovani radia) nezastavi hudbu v jinych aplikacich.
  static const _idleConfig = AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
    avAudioSessionMode: AVAudioSessionMode.defaultMode,
    androidAudioAttributes: AndroidAudioAttributes(
      contentType: AndroidAudioContentType.music,
      usage: AndroidAudioUsage.media,
    ),
    androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
  );

  bool _exclusive = false;

  /// Pred spustenim zvuku. Normalne: rezim hudby, ostatni aplikace se ztisi
  /// a jina hudebni aplikace muze radio zastavit. Nonstop: radio hraje
  /// "vedle" ostatnich, takze ho zadna jina aplikace nezastavi.
  Future<void> _goExclusive() async {
    if (_exclusive) return;
    _exclusive = true;
    final session = await AudioSession.instance;
    await session.configure(_playingConfig);
  }

  AudioSessionConfiguration get _playingConfig =>
      nonStop && mode == PlayMode.radio ? _idleConfig : const AudioSessionConfiguration.music();

  /// Po vypnuti radia: zpet do klidoveho rezimu a ostatni aplikace muzou hrat dal.
  Future<void> _goIdle() async {
    _exclusive = false;
    final session = await AudioSession.instance;
    await session.configure(_idleConfig);
    try {
      await session.setActive(false,
          avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.notifyOthersOnDeactivation);
    } catch (_) {}
  }

  /// Znovu nastavi session (napr. kdyz ji prenastavilo ovladani hlasitosti).
  Future<void> configureSession() async {
    final session = await AudioSession.instance;
    await session.configure(_exclusive ? _playingConfig : _idleConfig);
  }

  // ---------- rezim NONSTOP ----------

  /// Nonstop: radio hraje dal, i kdyz pustis hudbu v jine aplikaci (obe hraji
  /// zaroven). Pauza funguje normalne. Po telefonnim hovoru se radio samo pusti.
  bool _nonStop = false;
  bool _userOn = false;

  bool get nonStop => _nonStop;
  set nonStop(bool v) {
    _nonStop = v;
    // Kdyz radio prave hraje, prepne se rezim session hned.
    if (_exclusive) {
      AudioSession.instance.then((s) => s.configure(_playingConfig));
    }
  }

  /// Vypnuti radia tlacitkem ON AIR.
  Future<void> powerOff() => pause();

  /// Obnovi tlacitka na zamcene obrazovce (po zmene nonstop).
  void refreshControls() => _broadcast();

  void _resumeIfNonStop() {
    if (!nonStop || mode != PlayMode.radio || !_userOn) return;
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (nonStop && _userOn && mode == PlayMode.radio && !_player.playing) play();
    });
  }

  // ---------------- verejne API pro aplikaci ----------------

  List<Station> get stations => _stations;

  Station? get currentStation {
    final i = currentIndex.value;
    return (i >= 0 && i < _stations.length) ? _stations[i] : null;
  }

  /// Nastavi seznam stanic (obsah slozky).
  Future<void> setStations(List<Station> list, {int start = 0, bool autoplay = false}) async {
    await _ready;
    await _enterRadio();
    _stations = List.unmodifiable(list);
    queue.add(_stations.map(_toMediaItem).toList());

    if (_stations.isEmpty) {
      _token++;
      _busy = true;
      await _player.stop();
      await _noise.pause();
      _busy = false;
      _loadedPath = null;
      tuning.value = false;
      wantPlaying.value = false;
      currentIndex.value = -1;
      mediaItem.add(null);
      return;
    }
    final i = start.clamp(0, _stations.length - 1);
    // Stejna stanice uz je nactena (napr. po importu do slozky): nic neprerusovat.
    if (_loadedPath == _stations[i].path) {
      currentIndex.value = i;
      mediaItem.add(_toMediaItem(_stations[i]));
      return;
    }
    await tuneTo(i, autoplay: autoplay);
  }

  /// Naladi stanici. S autoplay probehne cely plynuly prechod pres sum.
  Future<void> tuneTo(int index, {bool autoplay = true}) async {
    await _ready;
    await _enterRadio();
    if (_stations.isEmpty) return;
    final n = _stations.length;
    final i = ((index % n) + n) % n;
    final token = ++_token;
    final station = _stations[i];

    // Nejdriv zakryt obrazovku sumem, teprve pak prepnout stanici,
    // at neni na okamzik videt, kam se ladi. Profil ladeni musi byt znamy
    // driv, nez se sum na obrazovce objevi (urcuje, jak dlouho bude mizet).
    final profile = _makeProfile(switching: _player.playing);
    if (autoplay) {
      tuneProfile.value = profile;
      signal.value = 0;
      tuning.value = true;
    }
    currentIndex.value = i;
    mediaItem.add(_toMediaItem(station));
    wantPlaying.value = autoplay;
    _busy = true;

    try {
      if (!autoplay) {
        // Jen pripravit (napr. pri startu aplikace), nic nehraje.
        if (_player.playing) await _player.pause();
        await _load(station);
        return;
      }

      final wasPlaying = _player.playing;
      final started = DateTime.now();
      _userOn = true;
      await _goExclusive();

      // 1) Stanice se prelije do sumu.
      await _startNoise();
      if (token != _token) return;
      if (wasPlaying) {
        await Future.wait([
          _ramp(_player, _volOf(_player), 0, _ms(320, 420), token, Curves.easeIn),
          _ramp(_noise, _volOf(_noise), _noiseLevel, _ms(220, 320), token, Curves.easeOut),
        ]);
      } else {
        await _ramp(_noise, _volOf(_noise), _noiseLevel, _ms(160, 260), token, Curves.easeOut);
      }
      if (token != _token) return;

      // 2) Ladeni: nacteni nove stanice, sum hraje nahodne dlouho. Pri delsim
      //    ladeni stanice obcas na okamzik "probleskne" (zvukem i obrazem).
      if (_player.playing) await _player.pause();
      final length = await _load(station);
      if (token != _token) return;
      final live = (length != null && length > Duration.zero) ? length : null;
      var stationRunning = false;
      if (profile.ghosts.isNotEmpty) {
        if (live != null) await _player.seek(livePosition(station, live));
        if (station.isMix) await _mixResync();
        await _setVol(_player, 0);
        unawaited(_player.play());
        stationRunning = true;
        for (final at in profile.ghosts) {
          await _hiss(started.add(at), token);
          if (token != _token) return;
          final peak = 0.12 + _rand.nextDouble() * 0.22;
          signal.value = 0.25 + _rand.nextDouble() * 0.35;
          await Future.wait([
            _ramp(_player, 0, peak, _ms(60, 110), token, Curves.easeOut),
            _ramp(_noise, _volOf(_noise), _noiseLevel * 0.7, _ms(60, 110), token, Curves.easeOut),
          ]);
          await Future<void>.delayed(_ms(90, 240));
          if (token != _token) return;
          signal.value = 0;
          await Future.wait([
            _ramp(_player, _volOf(_player), 0, _ms(90, 160), token, Curves.easeIn),
            _ramp(_noise, _volOf(_noise), _noiseLevel, _ms(90, 160), token, Curves.easeIn),
          ]);
          if (token != _token) return;
        }
      }
      await _hiss(started.add(profile.hold), token);
      if (token != _token) return;

      // 3) Nova stanice vyplave, sum pod ni jeste chvili dozniva
      //    (stejne dlouho, jako mizi ruseni na obrazovce).
      if (!stationRunning) {
        if (live != null) await _player.seek(livePosition(station, live));
        if (station.isMix) await _mixResync();
        await _setVol(_player, 0);
        unawaited(_player.play());
      }
      signal.value = 0;
      tuning.value = false;
      await Future.wait([
        _ramp(_player, _volOf(_player), 1, profile.stationIn, token, Curves.easeOutCubic),
        _ramp(_noise, _volOf(_noise), 0, profile.noiseOut, token, Curves.easeInQuad),
      ]);
      if (token == _token) await _noise.pause();
    } catch (e) {
      debugPrint('Stanici nelze naladit: $e');
      if (token == _token) {
        wantPlaying.value = false;
        await _noise.pause();
      }
    } finally {
      if (token == _token) {
        signal.value = 0;
        tuning.value = false;
        _busy = false;
      }
    }
  }

  // ---------------- BaseAudioHandler (i zamcena obrazovka) ----------------

  /// Zapnuti radia: kratke naladeni a stanice naskoci do aktualniho "ziveho" casu.
  @override
  Future<void> play() async {
    await _ready;
    if (mode == PlayMode.book) return _resumeBook();
    if (_stations.isEmpty) return;
    await tuneTo(currentIndex.value < 0 ? 0 : currentIndex.value);
  }

  /// Vypnuti radia s kratkym zeslabenim, at to neusekne.
  @override
  Future<void> pause() async {
    _userOn = false;
    final token = ++_token;
    _busy = true;
    signal.value = 0;
    tuning.value = false;
    wantPlaying.value = false;
    await Future.wait([
      _ramp(_player, _volOf(_player), 0, const Duration(milliseconds: 260), token, Curves.easeIn),
      if (_noise.playing) _ramp(_noise, _volOf(_noise), 0, const Duration(milliseconds: 200), token, Curves.easeIn),
    ]);
    if (token != _token) return;
    await _player.pause();
    await _noise.pause();
    await _voice.pause();
    _busy = false;
    // U radia se session uvolni, at muzou hrat jine aplikace. U knihy zustava,
    // aby slo pokracovat ze zamcene obrazovky.
    if (mode == PlayMode.radio) await _goIdle();
  }

  @override
  Future<void> stop() async {
    await powerOff();
    await super.stop();
  }

  @override
  Future<void> skipToNext() =>
      mode == PlayMode.book ? playEpisode(episodeIndex.value + 1) : tuneTo(currentIndex.value + 1);

  @override
  Future<void> skipToPrevious() async {
    if (mode != PlayMode.book) return tuneTo(currentIndex.value - 1);
    // Jako u prehravacu: kdyz kapitola uz chvili hraje, skoci na jeji zacatek.
    if (_player.position > const Duration(seconds: 5) || episodeIndex.value <= 0) {
      await seek(Duration.zero);
    } else {
      await playEpisode(episodeIndex.value - 1);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) => mode == PlayMode.book ? playEpisode(index) : tuneTo(index);

  @override
  Future<void> seek(Duration position) async {
    if (mode != PlayMode.book) return;
    final d = _player.duration;
    var p = position < Duration.zero ? Duration.zero : position;
    if (d != null && p > d) p = d - const Duration(milliseconds: 500);
    await _player.seek(p);
    _broadcast();
  }

  @override
  Future<void> fastForward() => seek(_player.position + const Duration(seconds: 30));

  @override
  Future<void> rewind() => seek(_player.position - const Duration(seconds: 10));

  // ---------------- audiokniha ----------------

  /// Nacte knihu (seznam kapitol) a pripravi kapitolu na dane pozici.
  Future<void> loadBook(
    List<Station> episodes,
    String title, {
    int index = 0,
    Duration position = Duration.zero,
    bool autoplay = false,
    double speed = 1.0,
  }) async {
    await _ready;
    final token = ++_token;
    _busy = true;
    try {
      tuning.value = false;
      if (_player.playing) {
        await _ramp(_player, _volOf(_player), 0, const Duration(milliseconds: 220), token, Curves.easeIn);
        await _player.pause();
      }
      await _noise.pause();
      if (token != _token) return;
      mode = PlayMode.book;
      _episodes = List.unmodifiable(episodes);
      _bookTitle = title;
      _bookSpeed = speed;
      queue.add(_episodes.map(_episodeItem).toList());
      _mixStop();
      await _player.setLoopMode(LoopMode.off);
      await _player.setSpeed(speed);
      if (_episodes.isEmpty) {
        _loadedPath = null;
        episodeIndex.value = -1;
        wantPlaying.value = false;
        mediaItem.add(null);
        await _player.stop();
        return;
      }
      await _loadEpisode(index.clamp(0, _episodes.length - 1), position);
      if (token != _token) return;
      wantPlaying.value = autoplay;
      if (autoplay) await _fadeInPlay(token);
    } catch (e) {
      debugPrint('Knihu nelze nacist: $e');
      if (token == _token) wantPlaying.value = false;
    } finally {
      if (token == _token) _busy = false;
    }
  }

  /// Aktualizuje seznam kapitol (napr. po importu) bez preruseni poslechu.
  void updateEpisodes(List<Station> episodes) {
    if (mode != PlayMode.book) return;
    _episodes = List.unmodifiable(episodes);
    queue.add(_episodes.map(_episodeItem).toList());
    final i = _episodes.indexWhere((e) => e.path == _loadedPath);
    if (i >= 0) episodeIndex.value = i;
  }

  /// Spusti kapitolu od zacatku (nebo od dane pozice).
  Future<void> playEpisode(int index, {Duration position = Duration.zero}) async {
    await _ready;
    if (mode != PlayMode.book || _episodes.isEmpty) return;
    if (index < 0 || index >= _episodes.length) return;
    final token = ++_token;
    _busy = true;
    try {
      if (_player.playing) {
        await _ramp(_player, _volOf(_player), 0, const Duration(milliseconds: 180), token, Curves.easeIn);
        if (token != _token) return;
        await _player.pause();
      }
      await _loadEpisode(index, position);
      if (token != _token) return;
      wantPlaying.value = true;
      await _fadeInPlay(token);
    } catch (e) {
      debugPrint('Kapitolu nelze spustit: $e');
    } finally {
      if (token == _token) _busy = false;
    }
  }

  Future<void> setBookSpeed(double speed) async {
    _bookSpeed = speed;
    if (mode == PlayMode.book) await _player.setSpeed(speed);
  }

  Future<void> _loadEpisode(int index, Duration position) async {
    final ep = _episodes[index];
    _loadedPath = null;
    final length = await _player.setFilePath(ep.path, initialPosition: position);
    _loadedPath = ep.path;
    // Index az po nacteni, at se ulozi pozice nove kapitoly, ne te stare.
    episodeIndex.value = index;
    mediaItem.add(_episodeItem(ep).copyWith(duration: length ?? _player.duration));
  }

  Future<void> _resumeBook() async {
    if (_episodes.isEmpty) return;
    final token = ++_token;
    _busy = true;
    try {
      if (_loadedPath == null) {
        await _loadEpisode(episodeIndex.value.clamp(0, _episodes.length - 1), Duration.zero);
      }
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      // Po pauze vrati par vterin zpatky, at se chyti souvislost.
      final back = _player.position - const Duration(seconds: 2);
      await _player.seek(back < Duration.zero ? Duration.zero : back);
      wantPlaying.value = true;
      await _fadeInPlay(token);
    } finally {
      if (token == _token) _busy = false;
    }
  }

  Future<void> _fadeInPlay(int token) async {
    await _goExclusive();
    await _setVol(_player, 0);
    unawaited(_player.play());
    await _ramp(_player, 0, 1, const Duration(milliseconds: 300), token, Curves.easeOut);
  }

  Future<void> _onEpisodeCompleted() async {
    final cur = episodeIndex.value;
    if (cur >= 0 && cur < _episodes.length) onEpisodeDone?.call(_episodes[cur]);
    final next = cur + 1;
    if (next < _episodes.length) {
      final token = ++_token;
      _busy = true;
      try {
        await _loadEpisode(next, Duration.zero);
        if (token != _token) return;
        wantPlaying.value = true;
        await _setVol(_player, 1);
        unawaited(_player.play());
      } finally {
        if (token == _token) _busy = false;
      }
    } else {
      wantPlaying.value = false;
      await _player.pause();
      await _player.seek(Duration.zero);
      onBookFinished?.call();
    }
  }

  MediaItem _episodeItem(Station e) => MediaItem(
        id: e.path,
        title: e.title,
        artist: _bookTitle,
        album: _bookTitle,
        artUri: _episodeArt(e),
      );

  // ---------------- interni ----------------

  /// Nacte soubor stanice (pokud uz neni nacteny) a vrati jeho delku.
  Future<Duration?> _load(Station station) async {
    if (station.isMix) {
      await _mixLoad(station);
      return null;
    }
    if (_mixStation != null) {
      _mixStop();
      _loadedPath = null;
      await _player.setLoopMode(LoopMode.one);
    }
    if (_loadedPath == station.path && _player.duration != null) return _player.duration;
    _loadedPath = null;
    final length = await _player.setFilePath(station.path);
    _loadedPath = station.path;
    final d = length ?? _player.duration;
    if (d != null && d > Duration.zero) await _player.seek(livePosition(station, d));
    return d;
  }

  /// Vybere nahodny druh sumu (pokazde jiny nez minule) a nahodne misto v nem.
  Future<void> _startNoise() async {
    if (_noiseLevel <= 0) return;
    try {
      // Kdyz sum jeste dozniva z minuleho ladeni, plynule pokracuje.
      if (_noise.playing) return;
      var v = 1 + _rand.nextInt(_noiseVariants);
      if (v == _lastVariant) v = 1 + (v % _noiseVariants);
      await _setVol(_noise, 0);
      await _noise.setAsset('assets/audio/static_$v.wav');
      await _noise.seek(Duration(milliseconds: _rand.nextInt(2500)));
      _lastVariant = v;
      unawaited(_noise.play());
    } catch (e) {
      debugPrint('Sum nelze spustit: $e');
    }
  }

  /// Kratka ukazka sumu po zmene jeho hlasitosti v nastaveni (kdyz hraje radio).
  Future<void> previewNoise() async {
    if (_busy || mode != PlayMode.radio || !_player.playing || _noiseLevel <= 0) return;
    final token = _token;
    await _startNoise();
    await _ramp(_noise, _volOf(_noise), _noiseLevel, const Duration(milliseconds: 150), token, Curves.easeOut);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await _ramp(_noise, _volOf(_noise), 0, const Duration(milliseconds: 350), token, Curves.easeIn);
    if (token == _token) await _noise.pause();
  }

  /// Sum do daneho okamziku jen tak nestoji: mirne se vlni, jako kdyz
  /// nekdo pomalu otaci knoflikem ladeni. Nikdy neni hlasitejsi nez obvykle.
  Future<void> _hiss(DateTime until, int token) async {
    while (token == _token) {
      final left = until.difference(DateTime.now()).inMilliseconds;
      if (left <= 0) return;
      if (left < 140) {
        await Future<void>.delayed(Duration(milliseconds: left));
        return;
      }
      final target = _noiseLevel * (0.7 + _rand.nextDouble() * 0.3);
      final d = Duration(milliseconds: min(left, 180 + _rand.nextInt(320)));
      await _ramp(_noise, _volOf(_noise), target, d, token, Curves.easeInOut);
    }
  }

  /// Plynula zmena hlasitosti. Kdyz mezitim zacne jine ladeni, prestane.
  Future<void> _ramp(AudioPlayer p, double from, double to, Duration d, int token, Curve curve) async {
    const step = Duration(milliseconds: 30);
    final steps = max(1, d.inMilliseconds ~/ step.inMilliseconds);
    for (var s = 1; s <= steps; s++) {
      if (token != _token) return;
      final t = curve.transform(s / steps);
      try {
        await _setVol(p, from + (to - from) * t);
      } catch (_) {
        return;
      }
      await Future<void>.delayed(step);
    }
  }

  // ---------------- mixovana radia ----------------

  Station? _mixStation;
  MixSchedule? _mixSched;
  int _mixBase = 0; // absolutni index polozky programu, ktera je v playlistu na pozici 0
  int _mixCount = 0;
  Timer? _mixTimer;
  final _overlayDone = <int>{};
  Timer? _voiceEnd;

  /// Prave hrajici soubor mixovaneho radia (pisnicka, znelka, DJ).
  final ValueNotifier<MixClip?> mixClip = ValueNotifier(null);

  /// Pro vizualizer: soubor, ktery prave hraje v hlavni stope.
  Station? get visualStation {
    final c = mixClip.value;
    if (_mixStation == null || c == null) return null;
    return _clipStations[c.path] ??= Station(path: c.path, relPath: c.rel, title: c.title ?? '', format: '');
  }

  final _clipStations = <String, Station>{};

  double _absStart(MixSchedule sch, int k) {
    final n = sch.events.length;
    return (k ~/ n) * sch.length + sch.events[k % n].start;
  }

  /// "Zivy" cas stanice v sekundach (stejne jako u obycejnych radii).
  double _mixNow(Station st) => DateTime.now().millisecondsSinceEpoch / 1000.0 + st.seed;

  AudioSource _clipSource(MixSchedule sch, int k) => AudioSource.file(sch.events[k % sch.events.length].clip.path);

  /// Nacte program stanice od toho, co by prave hralo.
  Future<void> _mixLoad(Station st) async {
    final sch = st.schedule!;
    _voiceEnd?.cancel();
    await _voice.pause();
    if (_duck != 1.0) _duck = 1.0;
    final n = sch.events.length;
    final t = _mixNow(st);
    final c = (t / sch.length).floor();
    final k = c * n + sch.indexAt(t - c * sch.length);
    final offset = (t - _absStart(sch, k)).clamp(0.0, sch.events[k % n].clip.dur);
    _mixStation = st;
    _mixSched = sch;
    _mixBase = k;
    _mixCount = 6;
    _overlayDone.clear();
    await _player.setLoopMode(LoopMode.off);
    await _player.setAudioSources(
      [for (var j = 0; j < _mixCount; j++) _clipSource(sch, k + j)],
      initialIndex: 0,
      initialPosition: Duration(milliseconds: (offset * 1000).round()),
    );
    _loadedPath = st.path;
    _setMixClip(sch.events[k % n].clip);
    _mixTimer?.cancel();
    _mixTimer = Timer.periodic(const Duration(milliseconds: 150), (_) => _mixTick());
  }

  /// Po ladeni srovnat pozici s "zivym" casem (ladeni nejakou dobu trvalo).
  Future<void> _mixResync() async {
    final st = _mixStation;
    final sch = _mixSched;
    if (st == null || sch == null) return;
    final n = sch.events.length;
    final t = _mixNow(st);
    final c = (t / sch.length).floor();
    final k = c * n + sch.indexAt(t - c * sch.length);
    final idx = k - _mixBase;
    if (idx >= 0 && idx < _mixCount - 2) {
      final offset = (t - _absStart(sch, k)).clamp(0.0, sch.events[k % n].clip.dur);
      await _player.seek(Duration(milliseconds: (offset * 1000).round()), index: idx);
    } else {
      await _mixLoad(st);
    }
  }

  void _mixStop() {
    _mixTimer?.cancel();
    _mixTimer = null;
    _voiceEnd?.cancel();
    _mixStation = null;
    _mixSched = null;
    _overlayDone.clear();
    mixClip.value = null;
    _voice.pause();
    if (_duck != 1.0) {
      _duck = 1.0;
      _player.setVolume(_out(_volOf(_player) * _gain));
    }
  }

  /// Dalsi polozka playlistu: doplnit program dopredu a ukazat, co hraje.
  void _onMixIndex(int? i) {
    final sch = _mixSched;
    final st = _mixStation;
    if (sch == null || st == null || i == null || mode != PlayMode.radio) return;
    final k = _mixBase + i;
    _setMixClip(sch.events[k % sch.events.length].clip);
    if (i >= _mixCount - 3) {
      final more = [for (var j = 0; j < 4; j++) _clipSource(sch, _mixBase + _mixCount + j)];
      _mixCount += more.length;
      _player.addAudioSources(more);
    }
  }

  void _setMixClip(MixClip clip) {
    mixClip.value = clip;
    final st = _mixStation;
    if (st == null) return;
    final song = clip.kind == MixKind.song;
    mediaItem.add(_toMediaItem(st).copyWith(
      title: song ? (clip.title ?? st.title) : st.title,
      artist: song ? (clip.artist ?? st.title) : 'FM ${st.frequency} MHz',
      album: st.title,
    ));
  }

  /// Hlidani DJ, ktery mluvi pres pisnicku (uvadeni a louceni).
  void _mixTick() {
    final sch = _mixSched;
    if (sch == null || !_player.playing || mode != PlayMode.radio || sch.overlays.isEmpty) return;
    final idx = _player.currentIndex ?? 0;
    final t = _absStart(sch, _mixBase + idx) + _player.position.inMicroseconds / 1e6;
    final c = (t / sch.length).floor();
    for (var cc = c; cc <= c + 1; cc++) {
      for (var j = 0; j < sch.overlays.length; j++) {
        final ov = sch.overlays[j];
        final start = cc * sch.length + ov.start;
        if (start > t + 0.15 || start + ov.clip.dur < t + 0.5) continue;
        final id = cc * sch.overlays.length + j;
        if (_overlayDone.contains(id)) continue;
        _overlayDone.add(id);
        _playOverlay(ov.clip, max(0.0, t - start));
      }
    }
  }

  Future<void> _playOverlay(MixClip clip, double offset) async {
    final token = _token;
    _voiceEnd?.cancel();
    try {
      await _voice.setFilePath(clip.path, initialPosition: Duration(milliseconds: (offset * 1000).round()));
      if (token != _token || !_player.playing) return;
      await _setVol(_voice, 1);
      unawaited(_duckTo(0.32, 350));
      unawaited(_voice.play());
      final left = clip.dur - offset;
      _voiceEnd = Timer(Duration(milliseconds: (left * 1000).round() + 150), () {
        _voice.pause();
        _duckTo(1.0, 700);
      });
    } catch (e) {
      debugPrint('DJ nelze prehrat: $e');
      unawaited(_duckTo(1.0, 400));
    }
  }

  /// Plynule ztlumeni / zesileni hudby pod hlasem DJ.
  Future<void> _duckTo(double target, int ms) async {
    final from = _duck;
    final steps = max(1, ms ~/ 30);
    for (var s = 1; s <= steps; s++) {
      _duck = from + (target - from) * Curves.easeInOut.transform(s / steps);
      try {
        await _player.setVolume(_out(_volOf(_player) * _gain * _duck));
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
  }

  // ---------------- vlastni hlasitost aplikace ----------------

  /// Hlasitost aplikace nezavisla na telefonu (poloha stupnice 0..1).
  double get appVolume => _appLevel;
  double _appLevel = 1.0;
  double _gain = 1.0;

  /// "Logicka" hlasitost kazdeho prehravace pred ztlumenim aplikace.
  /// Vsechna prelinani pracuji s ni, ztlumeni se nasobi az pri zapisu.
  final _logical = <AudioPlayer, double>{};

  /// Prehravac na Windows (mpv) pocita hlasitost na treti mocninu.
  static double _out(double v) => Plat.windows ? pow(v.clamp(0.0, 1.0), 1 / 3).toDouble() : v;
  double _volOf(AudioPlayer p) => _logical[p] ?? 1.0;
  Future<void> _setVol(AudioPlayer p, double v) {
    _logical[p] = v;
    return p.setVolume(_out(v * _gain * (identical(p, _player) ? _duck : 1.0)));
  }

  /// Nastavi hlasitost aplikace. Kvadraticka krivka, aby stupnice
  /// zeslabovala rovnomerne podle sluchu.
  Future<void> setAppVolume(double level) async {
    _appLevel = level.clamp(0.0, 1.0);
    _gain = _appLevel * _appLevel;
    for (final p in [_player, _noise, _gsm, _voice]) {
      try {
        await p.setVolume(_out(_volOf(p) * _gain * (identical(p, _player) ? _duck : 1.0)));
      } catch (_) {}
    }
  }

  Duration _ms(int lo, int hi) => Duration(milliseconds: lo + _rand.nextInt(hi - lo + 1));

  /// Nahodny prubeh ladeni. Prepnuti stanice: vetsinou kratke, obcas delsi
  /// hledani a vyjimecne dlouhe. Zapnuti z pauzy je spis kratke.
  TuneProfile _makeProfile({required bool switching}) {
    // Bez sumu neni na co cekat, stanice se jen rychle prolnou.
    if (_noiseLevel <= 0) {
      return TuneProfile(
        hold: const Duration(milliseconds: 120),
        noiseOut: const Duration(milliseconds: 250),
        stationIn: const Duration(milliseconds: 450),
        ghosts: const [],
        variant: _rand.nextInt(3),
      );
    }
    final Duration hold;
    if (!switching) {
      hold = _ms(250, 1100);
    } else {
      final x = _rand.nextDouble();
      if (x < 0.5) {
        hold = _ms(350, 900);
      } else if (x < 0.82) {
        hold = _ms(900, 1800);
      } else {
        hold = _ms(1800, 3400);
      }
    }
    // Zablesky signalu jen u delsiho ladeni, rozlozene v jeho druhe polovine.
    final ghosts = <Duration>[];
    final ms = hold.inMilliseconds;
    if (ms > 1100) {
      final count = 1 + _rand.nextInt(ms > 2000 ? 3 : 2);
      var t = (ms * 0.3).round();
      for (var k = 0; k < count; k++) {
        final room = (ms * 0.85).round() - t;
        if (room < 350) break;
        t += 300 + _rand.nextInt(room - 300 + 1) ~/ (count - k);
        ghosts.add(Duration(milliseconds: t));
        t += 350;
      }
    }
    return TuneProfile(
      hold: hold,
      noiseOut: _ms(900, 2600),
      stationIn: _ms(700, 1600),
      ghosts: ghosts,
      variant: _rand.nextInt(3),
    );
  }

  MediaItem _toMediaItem(Station s) => MediaItem(
        id: s.path,
        title: s.title,
        artist: s.artist?.isNotEmpty == true ? s.artist : 'FM ${s.frequency} MHz',
        album: s.relPath.split('/').reversed.skip(1).first,
        artUri: s.artPath != null ? Uri.file(s.artPath!) : _defaultArt,
        // Bez delky: zamcena obrazovka ukaze zive vysilani bez posuvniku.
      );

  void _broadcast() {
    final playing = _player.playing;
    final book = mode == PlayMode.book;
    playbackState.add(PlaybackState(
      controls: [
        if (book) MediaControl.rewind else MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        if (book) MediaControl.fastForward else MediaControl.skipToNext,
      ],
      systemActions: book
          ? const {MediaAction.seek, MediaAction.skipToNext, MediaAction.skipToPrevious}
          : const {},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }
}
