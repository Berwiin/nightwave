import 'dart:async';
import 'dart:io';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'audio_handler.dart';
import 'library.dart';
import 'mix.dart';
import 'models.dart';
import 'plat.dart';
import 'shrink.dart';
import 'visual_data.dart';

/// Rezim aplikace: zive radio, nebo audioknihy.
enum AppMode { radio, books }

/// Spojuje knihovnu, prehravac a UI. Pamatuje si rezim, posledni slozku,
/// posledni stanici v kazde slozce a u kazde knihy kapitolu a pozici.
class AppController extends ChangeNotifier {
  AppController({required this.library, required this.audio});

  final LibraryService library;
  final RadioAudioHandler audio;
  late SharedPreferences _prefs;

  AppMode mode = AppMode.radio;
  bool loading = true;
  bool _refreshing = false;
  Timer? _progressTimer;

  /// Hlasitost celeho telefonu (0 az 1), stejna jako hardwarova tlacitka.
  double volume = 0.5;

  /// Vybrany vizualizer (index, nazvy jsou v UI).
  int visMode = 0;

  // ---------- zmenseni hudby ----------

  final shrink = ShrinkService();
  final _renames = <String, String>{};

  /// Soubory, ktere jde zmensit: bud vsechna radia (u mixovanych radii
  /// kazda pisnicka, znelka a DJ zvlast), nebo vsechny audioknihy.
  List<Station> shrinkFiles(bool ofBooks) => ofBooks
      ? [for (final b in books) ...b.stations]
      : [
          for (final s in allStations)
            if (s.isMix)
              for (final c in s.mix!.allClips) _clipStation(c)
            else
              s,
        ];

  /// Kolik mista zabiraji radia, nebo audioknihy.
  int bytesOf(bool ofBooks) {
    var sum = 0;
    for (final s in shrinkFiles(ofBooks)) {
      try {
        sum += File(s.path).lengthSync();
      } catch (_) {}
    }
    return sum;
  }

  /// Vybrana kvalita zmenseni, zvlast pro radia (vychozi Vysoka)
  /// a pro audioknihy (vychozi Mala, na mluvene slovo staci).
  int shrinkQualityIndex(bool ofBooks) {
    final fallback = ofBooks ? 3 : 1;
    final v = _prefs.getInt(ofBooks ? 'shrinkQ:books' : 'shrinkQ:radio') ?? fallback;
    return v < 0 || v >= ShrinkQuality.all.length ? fallback : v;
  }

  void setShrinkQuality(bool ofBooks, int index) {
    _prefs.setInt(ofBooks ? 'shrinkQ:books' : 'shrinkQ:radio', index);
    notifyListeners();
  }

  /// Prubeh zmenseni i na zamcene obrazovce a v Dynamic Islandu.
  bool liveActivity = true;

  void setLiveActivity(bool v) {
    liveActivity = v;
    shrink.live = v;
    _prefs.setBool('liveActivity', v);
    notifyListeners();
  }

  /// Prevede do usporneho AAC bud radia, nebo audioknihy (nikdy oboji naraz).
  Future<void> startShrink(ShrinkQuality q, {required bool ofBooks}) async {
    await shrink.run(shrinkFiles(ofBooks), q, books: ofBooks, onRenamed: (old, newPath) async {
      final newRel = p.relative(newPath, from: library.root.path).replaceAll(r'\', '/');
      final oldRel = old.relPath;
      _renames[oldRel] = newRel;
      await library.addAlias(newRel, oldRel);
      for (var i = 0; i < presets.length; i++) {
        if (presets[i] == oldRel) presets[i] = newRel;
      }
      // Stav kapitoly (fajfka, hodinky) se presune na novy soubor.
      final chap = _prefs.getInt('chap:$oldRel');
      if (chap != null) {
        await _prefs.setInt('chap:$newRel', chap);
        await _prefs.remove('chap:$oldRel');
      }
      // Ulozene predvolby, vybrane stanice a zalozky v knihach.
      for (final key in _prefs.getKeys().toList()) {
        final v = _prefs.get(key);
        if (v is! String) continue;
        if (v == oldRel) {
          await _prefs.setString(key, newRel);
        } else if (v.startsWith('$oldRel|')) {
          await _prefs.setString(key, newRel + v.substring(oldRel.length));
        }
      }
    });
    await refresh();
  }

  /// Vsechny stanice ze vsech slozek.
  List<Station> get allStations => [for (final f in folders) ...f.stations];

  /// Soubory pro vizualizer: u mixovanych radii jednotlive pisnicky, znelky a DJ.
  List<Station> get visualTargets => [
        for (final s in allStations)
          if (s.isMix)
            for (final c in s.mix!.mainClips) _clipStation(c)
          else
            s,
      ];

  Station _clipStation(MixClip c) =>
      Station(path: c.path, relPath: c.rel, title: c.title ?? '', format: '');

  /// Co prave hraje na mixovanem radiu (interpret · pisnicka), jinak null.
  String? get mixNowPlaying {
    final c = audio.mixClip.value;
    if (c == null || c.kind != MixKind.song) return null;
    return [if (c.artist != null) c.artist!, if (c.title != null) c.title!].join(' · ');
  }

  /// Rozbor pro vizualizer: smazat stare, rozebrat chybejici (jen jednou).
  void _syncVisuals() {
    final all = visualTargets;
    final va = VisualAnalyzer.instance;
    // Prazdny seznam muze znamenat i chybu cteni, pak radsi nic nemazat.
    if (all.isNotEmpty) va.cleanup(all);
    final s = station;
    if (!isBooks && s != null) va.want(s);
    va.prefetch(all);
  }

  /// Ulozena nastaveni k vecem, ktere uz neexistuji (smazane stanice, slozky,
  /// knihy), se smazou. Predvolba na smazanou stanici se uvolni.
  void _cleanupPrefs() {
    if (folders.isEmpty && books.isEmpty) return;
    final rels = <String>{
      for (final f in folders)
        for (final s in f.stations) s.relPath,
    };
    var presetsChanged = false;
    for (var i = 0; i < presets.length; i++) {
      final r = presets[i];
      if (r != null && !rels.contains(r)) {
        presets[i] = null;
        _prefs.remove('preset:$i');
        presetsChanged = true;
      }
    }
    final folderNames = {for (final f in folders) f.name};
    final bookNames = {for (final b in books) b.name};
    final chapters = <String>{
      for (final b in books)
        for (final e in b.stations) e.relPath,
    };
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('station:') && !folderNames.contains(key.substring(8))) {
        _prefs.remove(key);
      } else if (key.startsWith('bookpos:') && !bookNames.contains(key.substring(8))) {
        _prefs.remove(key);
      } else if (key.startsWith('chap:') && !chapters.contains(key.substring(5))) {
        _prefs.remove(key);
      }
    }
    if (presetsChanged) notifyListeners();
  }

  /// Rozebrat znovu vse, co se nepovedlo (tlacitko v nastaveni).
  void analyzeAllVisuals() => VisualAnalyzer.instance.retryFailed(visualTargets);

  /// Na displeji misto obrazku alba vizualizace jako ve Windows Media Playeru.
  bool wmpOn = false;
  int wmpPreset = 0;

  void toggleWmp() {
    wmpOn = !wmpOn;
    _prefs.setBool('wmpOn', wmpOn);
    notifyListeners();
  }

  void setWmpPreset(int p) {
    wmpPreset = p;
    _prefs.setInt('wmpPreset', wmpPreset);
    notifyListeners();
  }

  /// Efekty se samy nahodne stridaji a michaji (jako v originale).
  bool wmpRandom = true;

  /// Prumerna delka jednoho efektu v sekundach.
  double wmpInterval = 25;

  void setWmpRandom(bool v) {
    wmpRandom = v;
    _prefs.setBool('wmpRandom', v);
    notifyListeners();
  }

  void setWmpInterval(double v) {
    wmpInterval = v;
    _prefs.setDouble('wmpInterval', v);
    notifyListeners();
  }

  /// Ze kterych efektu se nahodne vybira: 0 vsechny, 1 jen Windows, 2 jen Geiss.
  int wmpStyle = 0;

  /// Skladani efektu na sebe: 0 ne, 1 obcas, 2 casto.
  int wmpStack = 2;

  void setWmpStack(int v) {
    wmpStack = v;
    _prefs.setInt('wmpStack', v);
    notifyListeners();
  }

  void setWmpStyle(int v) {
    wmpStyle = v;
    _prefs.setInt('wmpStyle', v);
    notifyListeners();
  }

  // ---------- vyskakovaci oznameni ----------

  /// Druhy oznameni, ktera jdou vypnout (chyby se ukazuji vzdy).
  static const popupKinds = {
    'wmp': 'Název video vizualizace',
    'vis': 'Název vizualizéru při přepnutí',
    'nonstop': 'Vysvětlení NORMÁL / NONSTOP',
    'presets': 'Předvolby (uložení, smazání, nápověda)',
    'import': 'Přidání souborů do knihovny',
  };

  /// Ma se oznameni daneho druhu ukazat?
  bool pop(String kind) => _prefs.getBool('pop:$kind') ?? true;

  void setPop(String kind, bool v) {
    _prefs.setBool('pop:$kind', v);
    notifyListeners();
  }

  int get popsOn => popupKinds.keys.where(pop).length;

  /// Barevne schema vizualizeru a jak moc reaguje (0 klidne, 1 divoce).
  int visColors = 0;
  double visDyn = 0.5;

  void setVisColors(int i) {
    visColors = i;
    _prefs.setInt('visColors', i);
    notifyListeners();
  }

  void setVisDyn(double v) {
    visDyn = v.clamp(0.0, 1.0);
    _prefs.setDouble('visDyn', visDyn);
    notifyListeners();
  }

  /// Vyber vizualizeru v nastaveni.
  void setVisMode(int i) {
    visMode = i;
    _prefs.setInt('visMode', visMode);
    notifyListeners();
  }

  /// Dalsi druh vizualizeru (klepnuti na vizualizer).
  void cycleVisMode(int count) {
    visMode = (visMode + 1) % count;
    _prefs.setInt('visMode', visMode);
    notifyListeners();
  }

  /// Stupnice hlasitosti ovlada hlasitost aplikace (true) nebo telefonu.
  bool volumeIsApp = false;

  /// Vlastni hlasitost aplikace (0..1), telefon ji neovlivni.
  double appVolume = 1.0;

  // ---------- radio ----------
  List<RadioFolder> folders = [];
  int folderIndex = 0;

  RadioFolder? get folder => folders.isEmpty ? null : folders[folderIndex];
  List<Station> get stations => folder?.stations ?? const [];
  int get stationIndex => audio.currentIndex.value;
  Station? get station {
    final i = stationIndex;
    final list = stations;
    return (i >= 0 && i < list.length) ? list[i] : null;
  }

  bool get hasStations => stations.isNotEmpty;

  // ---------- predvolby (5 oblibenych radii) ----------
  static const presetCount = 5;
  final List<String?> presets = List.filled(presetCount, null);

  /// Stanice ulozena na predvolbe (hleda se ve vsech slozkach).
  Station? presetStation(int i) {
    final rel = presets[i];
    if (rel == null) return null;
    for (final f in folders) {
      for (final s in f.stations) {
        if (s.relPath == rel) return s;
      }
    }
    return null;
  }

  bool isPresetActive(int i) {
    final s = station;
    return s != null && presets[i] == s.relPath;
  }

  /// Klepnuti na predvolbu: naladi ulozenou stanici (i z jine slozky).
  Future<void> playPreset(int i) async {
    final rel = presets[i];
    if (rel == null) return;
    final fi = folders.indexWhere((f) => f.stations.any((s) => s.relPath == rel));
    if (fi < 0) return;
    final si = folders[fi].stations.indexWhere((s) => s.relPath == rel);
    if (fi == folderIndex && si == stationIndex && isOn) return;
    if (fi != folderIndex) {
      folderIndex = fi;
      unawaited(_prefs.setString('folder', folders[fi].name));
      notifyListeners();
      await audio.setStations(stations, start: si, autoplay: true);
      if (!isOn) await audio.play();
    } else {
      await audio.tuneTo(si);
    }
  }

  /// Podrzeni predvolby: ulozi na ni prave naladenou stanici.
  /// Kdyz uz tam ta sama stanice je, predvolbu vymaze. Vraci true pri ulozeni.
  bool storePreset(int i) {
    final s = station;
    if (s == null) return false;
    if (presets[i] == s.relPath) {
      presets[i] = null;
      _prefs.remove('preset:$i');
      notifyListeners();
      return false;
    }
    presets[i] = s.relPath;
    _prefs.setString('preset:$i', s.relPath);
    notifyListeners();
    return true;
  }

  // ---------- audioknihy ----------
  List<RadioFolder> books = [];
  int bookIndex = 0;
  static const minSpeed = 0.5;
  static const maxSpeed = 3.0;
  static const speedStep = 0.05;
  double bookSpeed = 1.0;

  /// Sum pri prepinani stanic: zapnuty a jak hlasity (0 az 1).
  bool get noiseOn => audio.noiseOn;
  double get noiseVolume => audio.noiseVolume;

  void setNoiseOn(bool v) {
    audio.noiseOn = v;
    _prefs.setBool('noiseOn', v);
    notifyListeners();
  }

  void setNoiseVolume(double v) {
    audio.noiseVolume = v.clamp(0.0, 1.0);
    _prefs.setDouble('noiseVolume', audio.noiseVolume);
    notifyListeners();
  }

  RadioFolder? get book => books.isEmpty ? null : books[bookIndex];
  List<Station> get episodes => book?.stations ?? const [];
  int get episodeIndex => audio.episodeIndex.value;
  Station? get episode {
    final i = episodeIndex;
    final list = episodes;
    return (i >= 0 && i < list.length) ? list[i] : null;
  }

  bool get hasEpisodes => episodes.isNotEmpty;

  // ---------- spolecne ----------
  bool get isBooks => mode == AppMode.books;
  bool get isOn => audio.wantPlaying.value;
  bool get isTuning => audio.tuning.value;
  bool get hasContent => isBooks ? hasEpisodes : hasStations;

  /// Rezim NONSTOP: zadna jina aplikace radio nezastavi (hraje soucasne s ni).
  bool nonStop = false;

  void setNonStop(bool v) {
    nonStop = v;
    audio.nonStop = v;
    _prefs.setBool('nonStop', v);
    audio.refreshControls();
    notifyListeners();
  }

  /// Tlacitko ON AIR vpravo nahore: vypinac radia.
  /// Android: ukazat (jednou) zadost o slozku Nightwave v ulozisti telefonu?
  bool get askStorage => library.needsStorageAccess && !(_prefs.getBool('storageAsked') ?? false);

  void storageAsked() => _prefs.setBool('storageAsked', true);

  Future<void> powerToggle() => isOn ? audio.powerOff() : audio.play();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    mode = _prefs.getString('mode') == 'books' ? AppMode.books : AppMode.radio;
    bookSpeed = _prefs.getDouble('bookSpeed') ?? 1.0;
    audio.noiseOn = _prefs.getBool('noiseOn') ?? true;
    audio.noiseVolume = _prefs.getDouble('noiseVolume') ?? RadioAudioHandler.defaultNoise;
    nonStop = _prefs.getBool('nonStop') ?? false;
    visMode = _prefs.getInt('visMode') ?? 0;
    visColors = _prefs.getInt('visColors') ?? 0;
    wmpOn = _prefs.getBool('wmpOn') ?? false;
    wmpPreset = _prefs.getInt('wmpPreset') ?? 0;
    wmpRandom = _prefs.getBool('wmpRandom') ?? true;
    wmpInterval = _prefs.getDouble('wmpInterval') ?? 25;
    wmpStyle = _prefs.getInt('wmpStyle') ?? 0;
    wmpStack = _prefs.getInt('wmpStack') ?? 2;
    liveActivity = _prefs.getBool('liveActivity') ?? true;
    shrink.live = liveActivity && Plat.liveActivities;
    livePlayer = _prefs.getBool('livePlayer') ?? true;
    // Zbytky zivych aktivit z minula (aplikace byla mezitim ukoncena).
    unawaited(AudioAnalyzer.liveEnd());
    unawaited(AudioAnalyzer.livePlayerEnd());
    visDyn = _prefs.getDouble('visDyn') ?? 0.5;
    audio.nonStop = nonStop;
    appVolume = _prefs.getDouble('appVolume') ?? 1.0;
    volumeIsApp = _prefs.getBool('volumeIsApp') ?? false;
    await audio.setAppVolume(appVolume);
    // Na iPhonu cteni systemove hlasitosti aktivuje audio session, coz by
    // pri pouhem otevreni aplikace zastavilo hudbu z jinych aplikaci.
    // Proto se hlasitost telefonu napoji az pri prvnim prehravani.
    volume = _prefs.getDouble('sysVolume') ?? volume;
    if (!Plat.ios) await _initSystemVolume();
    audio.currentIndex.addListener(_onStationChanged);
    audio.episodeIndex.addListener(_onEpisodeChanged);
    audio.wantPlaying.addListener(_onPlayingChanged);
    audio.tuning.addListener(notifyListeners);
    audio.mixClip.addListener(notifyListeners);
    audio.tuneProfile.addListener(notifyListeners);
    audio.onBookFinished = _onBookFinished;
    audio.onEpisodeDone = _markChapterDone;
    if (Plat.ios) AudioAnalyzer.onLiveCommand = _onLiveCommand;
    _initMediaKeys();
    _progressTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (isBooks && isOn) saveBookProgress();
    });
    await library.init();
    await VisualAnalyzer.instance.configure(library.root);
    if (await library.migrateLegacyLayout()) await _migrateSavedPaths();
    for (var i = 0; i < presetCount; i++) {
      presets[i] = _prefs.getString('preset:$i');
    }
    await refresh(initial: true);
  }

  /// Windows: multimedialni klavesy a karta s prehravanim v systemu.
  void _initMediaKeys() {
    if (!Plat.windows) return;
    final ok = AudioAnalyzer.mediaKeysInit((c) {
      switch (c) {
        case 'play':
          if (hasContent && !isOn) togglePlay();
        case 'pause':
          if (isOn) togglePlay();
        case 'next':
          isBooks ? nextEpisode() : next();
        case 'prev':
          isBooks ? previousEpisode() : previous();
      }
    });
    if (!ok) return;
    var last = '';
    void sync() {
      final m = audio.mediaItem.value;
      if (m == null) return;
      final sig = '${m.title}|${m.artist}|$isOn';
      if (sig == last) return;
      last = sig;
      AudioAnalyzer.mediaKeysUpdate(title: m.title, artist: m.artist ?? '', playing: isOn);
    }

    audio.mediaItem.listen((_) => sync());
    audio.wantPlaying.addListener(sync);
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  /// Znovu nacte knihovnu (po importu nebo po navratu z aplikace Soubory).
  Future<void> refresh({bool initial = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final prevFolder = folder?.name;
      final prevStation = _renames[station?.relPath] ?? station?.relPath;
      _renames.clear();
      final prevBook = book?.name;
      if (await library.adoptSharedStorage()) await VisualAnalyzer.instance.configure(library.root);
      final scanned = await library.scanAll();
      folders = scanned.radio;
      books = scanned.books;

      final wantFolder = initial ? _prefs.getString('folder') : prevFolder;
      final fi = folders.indexWhere((f) => f.name == wantFolder);
      folderIndex = fi >= 0 ? fi : 0;

      final wantBook = initial ? _prefs.getString('book') : prevBook;
      final bi = books.indexWhere((b) => b.name == wantBook);
      bookIndex = bi >= 0 ? bi : 0;

      loading = false;
      notifyListeners();

      if (isBooks) {
        if (!initial && book?.name == prevBook && audio.mode == PlayMode.book) {
          audio.updateEpisodes(episodes);
        } else {
          await _loadBook(autoplay: false);
        }
      } else {
        final wantStation = (initial || folder?.name != prevFolder)
            ? _prefs.getString('station:${folder?.name}')
            : prevStation;
        final si = stations.indexWhere((s) => s.relPath == wantStation);
        final keepPlaying = !initial && isOn;
        await audio.setStations(stations, start: si >= 0 ? si : 0, autoplay: keepPlaying);
      }
      _syncVisuals();
      _cleanupPrefs();
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  /// Prepnuti mezi radiem a audioknihami.
  Future<void> setMode(AppMode m) async {
    if (m == mode) return;
    if (isBooks) saveBookProgress();
    await audio.powerOff();
    mode = m;
    unawaited(_prefs.setString('mode', m == AppMode.books ? 'books' : 'radio'));
    notifyListeners();
    if (isBooks) {
      await _loadBook(autoplay: false);
    } else {
      final remembered = _prefs.getString('station:${folder?.name}');
      final si = stations.indexWhere((s) => s.relPath == remembered);
      await audio.setStations(stations, start: si >= 0 ? si : 0, autoplay: false);
    }
    notifyListeners();
  }

  void toggleMode() => setMode(isBooks ? AppMode.radio : AppMode.books);

  // ---------- ovladani radia ----------

  Future<void> selectFolder(int index) async {
    if (index < 0 || index >= folders.length) return;
    final keepPlaying = isOn;
    folderIndex = index;
    unawaited(_prefs.setString('folder', folders[index].name));
    notifyListeners();
    final remembered = _prefs.getString('station:${folders[index].name}');
    final si = stations.indexWhere((s) => s.relPath == remembered);
    await audio.setStations(stations, start: si >= 0 ? si : 0, autoplay: keepPlaying);
  }

  Future<void> selectStation(int index) => audio.tuneTo(index);
  Future<void> next() => audio.skipToNext();
  Future<void> previous() => audio.skipToPrevious();
  Future<void> togglePlay() => isOn ? audio.pause() : audio.play();

  // ---------- ovladani audioknih ----------

  Future<void> selectBook(int index) async {
    if (index < 0 || index >= books.length) return;
    saveBookProgress();
    final keepPlaying = isOn;
    bookIndex = index;
    unawaited(_prefs.setString('book', books[index].name));
    notifyListeners();
    await _loadBook(autoplay: keepPlaying);
  }

  /// Klepnuti na kapitolu: aktualni pokracuje, jina hraje od zacatku.
  Future<void> selectEpisode(int index) async {
    if (index == episodeIndex) {
      if (!isOn) await audio.play();
      return;
    }
    saveBookProgress();
    await audio.playEpisode(index);
  }

  Future<void> seek(Duration d) => audio.seek(d);
  Future<void> skipBack() => audio.rewind();
  Future<void> skipForward() => audio.fastForward();
  Future<void> nextEpisode() => audio.playEpisode(episodeIndex + 1);
  Future<void> previousEpisode() => audio.skipToPrevious();

  void setBookSpeed(double v) {
    // Na cele petisetiny, at se neukladaji cisla jako 1.2500000001.
    final s = ((v.clamp(minSpeed, maxSpeed) / speedStep).round() * 5) / 100;
    if (s == bookSpeed) return;
    bookSpeed = s;
    audio.setBookSpeed(bookSpeed);
    _prefs.setDouble('bookSpeed', bookSpeed);
    notifyListeners();
  }

  /// Ulozi kapitolu a pozici aktualni knihy.
  void saveBookProgress() {
    final b = book;
    final e = episode;
    if (b == null || e == null || audio.mode != PlayMode.book) return;
    final pos = audio.position.inMilliseconds;
    _prefs.setString('bookpos:${b.name}', '${e.relPath}|$pos');
    // Stav kapitoly: dohrana (skoro do konce), nebo kam az se doposlouchalo.
    final prev = chapterState(e);
    if (prev == -1) return;
    final dur = audio.duration?.inMilliseconds ?? 0;
    if (dur > 60000 && pos >= dur - 15000) {
      _markChapterDone(e);
    } else if (pos > 15000 && pos > prev) {
      _prefs.setInt('chap:${e.relPath}', pos);
    }
  }

  /// Stav kapitoly: -1 dohrana, 0 nezacata, jinak kolik ms je uz poslechnuto.
  int chapterState(Station e) => _prefs.getInt('chap:${e.relPath}') ?? 0;

  void _markChapterDone(Station e) {
    if (chapterState(e) == -1) return;
    _prefs.setInt('chap:${e.relPath}', -1);
    notifyListeners();
  }

  /// Pro seznam knih: "Kapitola 3 z 12".
  String bookProgressLabel(RadioFolder b) {
    final saved = _prefs.getString('bookpos:${b.name}');
    if (saved == null) return tr('{0} · nezačato', [b.chapterLabel]);
    if (saved == 'done') return tr('{0} · dočteno', [b.chapterLabel]);
    final rel = saved.split('|').first;
    final i = b.stations.indexWhere((s) => s.relPath == rel);
    if (i < 0) return b.chapterLabel;
    return tr('Kapitola {0} z {1}', [i + 1, b.stations.length]);
  }

  Future<void> _loadBook({required bool autoplay}) async {
    final b = book;
    if (b == null) {
      await audio.loadBook(const [], '', autoplay: false);
      return;
    }
    var index = 0;
    var position = Duration.zero;
    final saved = _prefs.getString('bookpos:${b.name}');
    if (saved != null && saved != 'done') {
      final parts = saved.split('|');
      final i = b.stations.indexWhere((s) => s.relPath == parts.first);
      if (i >= 0) {
        index = i;
        position = Duration(milliseconds: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0);
      }
    }
    await audio.loadBook(b.stations, b.name,
        index: index, position: position, autoplay: autoplay, speed: bookSpeed);
  }

  void _onBookFinished() {
    final b = book;
    if (b != null) _prefs.setString('bookpos:${b.name}', 'done');
    if (b != null && b.stations.isNotEmpty) _prefs.setInt('chap:${b.stations.last.relPath}', -1);
    notifyListeners();
  }

  /// Po presunu radii do slozky Radia doplni predponu k ulozenym cestam
  /// (predvolby a posledni stanice v kazde skupine).
  Future<void> _migrateSavedPaths() async {
    final radio = LibraryService.radioFolderName;
    final books = LibraryService.booksFolderName;
    for (final key in _prefs.getKeys().toList()) {
      if (!key.startsWith('preset:') && !key.startsWith('station:')) continue;
      final v = _prefs.getString(key);
      if (v == null || v.startsWith('$radio/') || v.startsWith('$books/')) continue;
      await _prefs.setString(key, '$radio/$v');
    }
  }

  // ---------- hlasitost ----------

  /// Vybere, kterou stupnici prave ovladam (true = aplikace).
  void setVolumeTarget(bool app) {
    if (volumeIsApp == app) return;
    volumeIsApp = app;
    _prefs.setBool('volumeIsApp', volumeIsApp);
    notifyListeners();
  }

  /// Prepne, co stupnice ovlada: telefon, nebo jen aplikaci.
  void toggleVolumeTarget() {
    volumeIsApp = !volumeIsApp;
    _prefs.setBool('volumeIsApp', volumeIsApp);
    notifyListeners();
  }

  /// Hodnota, kterou stupnice prave ukazuje.
  double get volumeShown => volumeIsApp ? appVolume : volume;

  /// Posun stupnice: podle prepinace hlasitost aplikace, nebo telefonu.
  void setVolumeShown(double v) {
    if (volumeIsApp) {
      setAppVolume(v);
    } else {
      setVolume(v);
    }
  }

  /// Hlasitost jen teto aplikace. Telefon a jine aplikace zustanou, jak jsou.
  void setAppVolume(double v) {
    appVolume = v.clamp(0.0, 1.0);
    notifyListeners();
    _prefs.setDouble('appVolume', appVolume);
    audio.setAppVolume(appVolume);
  }

  /// Nastavi hlasitost celeho telefonu.
  void setVolume(double v) {
    volume = v.clamp(0.0, 1.0);
    notifyListeners();
    _prefs.setDouble('sysVolume', volume);
    FlutterVolumeController.setVolume(volume);
  }

  bool _sysVolumeReady = false;

  Future<void> _initSystemVolume() async {
    if (_sysVolumeReady) return;
    _sysVolumeReady = true;
    try {
      // Systemova bublina hlasitosti se neukazuje, stupnice v aplikaci staci.
      await FlutterVolumeController.updateShowSystemUI(false);
      volume = await FlutterVolumeController.getVolume() ?? volume;
      // Hardwarova tlacitka a Ovladaci centrum hybou i stupnici v aplikaci.
      FlutterVolumeController.addListener((v) {
        volume = v;
        _prefs.setDouble('sysVolume', v);
        notifyListeners();
      }, emitOnStart: false);
      // Pojistka: posluchac hlasitosti muze prenastavit audio session.
      await audio.configureSession();
    } catch (e) {
      debugPrint('Systemova hlasitost neni dostupna: $e');
    }
  }

  // ---------- posluchaci prehravace ----------

  void _onStationChanged() {
    final f = folder;
    final s = station;
    if (!isBooks && f != null && s != null) {
      _prefs.setString('folder', f.name);
      _prefs.setString('station:${f.name}', s.relPath);
      // Vizualizer: aktualni stanici rozebrat hned, ostatni postupne.
      VisualAnalyzer.instance.want(s);
    }
    notifyListeners();
    _syncLivePlayer();
  }

  void _onEpisodeChanged() {
    if (isBooks) saveBookProgress();
    notifyListeners();
    _syncLivePlayer();
  }

  void _onPlayingChanged() {
    if (audio.wantPlaying.value && !_sysVolumeReady) _initSystemVolume();
    if (isBooks && !isOn) saveBookProgress();
    // Nove spusteni prehravani: ziva aktivita se ukaze znovu, i kdyz ji
    // predtim nekdo zavrel.
    if (isOn) _liveDismissed = false;
    notifyListeners();
    _syncLivePlayer();
  }

  // ---------- ziva aktivita prehravani ----------

  /// Ovladani hudby a vizualizer na zamcene obrazovce a v Dynamic Islandu.
  bool livePlayer = true;
  Timer? _liveTimer;
  bool _liveDismissed = false;
  bool _liveBusy = false;
  bool _liveShown = false;
  String _liveLast = '';
  double _liveMax = 0.3;
  final _liveBand = List<double>.filled(18, 0);

  void setLivePlayer(bool v) {
    livePlayer = v;
    _prefs.setBool('livePlayer', v);
    if (v) {
      _liveDismissed = false;
      _syncLivePlayer();
    } else {
      _stopLivePlayer();
    }
    notifyListeners();
  }

  void _stopLivePlayer() {
    _liveTimer?.cancel();
    _liveTimer = null;
    _liveLast = '';
    if (_liveShown) {
      _liveShown = false;
      unawaited(AudioAnalyzer.livePlayerEnd());
    }
  }

  /// Zapne/vypne pravidelnou aktualizaci podle toho, jestli neco hraje.
  void _syncLivePlayer() {
    if (!Plat.liveActivities) return;
    if (!livePlayer || !hasContent) return _stopLivePlayer();
    if (isOn) {
      _liveTimer ??= Timer.periodic(const Duration(seconds: 1), (_) => _pushLivePlayer());
    } else {
      _liveTimer?.cancel();
      _liveTimer = null;
    }
    // Pozastaveno: aktivita zustane s tlacitkem prehrat, ale jen kdyz uz byla.
    if (isOn || _liveShown) _pushLivePlayer();
  }

  Future<void> _pushLivePlayer() async {
    if (!livePlayer || _liveDismissed || _liveBusy) return;
    final st = _livePlayerState();
    if (st == null) return;
    final sig = st.toString();
    if (sig == _liveLast && _liveShown) return;
    _liveBusy = true;
    final r = await AudioAnalyzer.livePlayerUpdate(st);
    _liveBusy = false;
    if (r > 0) {
      _liveShown = true;
      _liveLast = sig;
    } else if (r < 0) {
      // Uzivatel aktivitu odsunul: do dalsiho spusteni prehravani ji neukazovat.
      _liveDismissed = true;
      _liveShown = false;
    }
  }

  Map<String, Object>? _livePlayerState() {
    if (isBooks) {
      final e = episode;
      if (e == null) return null;
      final d = audio.duration?.inMilliseconds ?? 0;
      final pos = audio.position.inMilliseconds;
      var progress = d > 0 ? pos / d : 0.0;
      if (progress < 0) progress = 0;
      if (progress > 1) progress = 1;
      return {
        'title': e.title,
        't': {'book': tr('NIGHTWAVE · AUDIOKNIHA'), 'paused': tr('POZASTAVENO')},
        'subtitle': book?.name ?? '',
        'tag': tr('KAPITOLA {0}/{1}', [episodeIndex + 1, episodes.length]),
        'playing': isOn,
        'book': true,
        // Zaokrouhleno: aktivita se neposila kvuli kazdemu promile.
        'progress': (progress * 200).round() / 200,
        'bars': const <int>[],
      };
    }
    final s = station;
    if (s == null) return null;
    return {
      'title': s.title,
      't': {'book': tr('NIGHTWAVE · AUDIOKNIHA'), 'paused': tr('POZASTAVENO')},
      'subtitle': mixNowPlaying ?? folder?.name ?? '',
      'tag': isTuning ? tr('LADÍM…') : 'FM ${s.frequency}',
      'playing': isOn,
      'book': false,
      'progress': 0.0,
      'bars': _liveBars(),
    };
  }

  /// Sestnact sloupcu vizualizeru (0 az 100) z rozboru prave hrajici pisnicky.
  List<int> _liveBars() {
    if (!isOn || isTuning) return List<int>.filled(16, 0);
    final vs = audio.visualStation ?? station;
    if (vs == null) return const [];
    final data = VisualAnalyzer.instance.dataFor(vs.path);
    if (data == null) {
      if (!vs.isMix) VisualAnalyzer.instance.want(vs);
      return const [];
    }
    if (!data.sample(audio.position, _liveBand)) return const [];
    final g = audio.musicLevel;
    final raw = <double>[
      for (var i = 0; i < 16; i++) _liveBand[2 + i] * g,
    ];
    // Prizpusobi se hlasitosti pisnicky, aby sloupce nebyly porad nizke.
    var peak = 0.0;
    for (final v in raw) {
      if (v > peak) peak = v;
    }
    _liveMax = _liveMax * 0.95;
    if (peak > _liveMax) _liveMax = peak;
    if (_liveMax < 0.3) _liveMax = 0.3;
    return [
      for (final v in raw) (v / _liveMax * 100).round() > 100 ? 100 : (v / _liveMax * 100).round(),
    ];
  }

  /// Tlacitka v zive aktivite. Vrati se az po provedeni (u zapnuti az ve
  /// chvili, kdy uz opravdu neco zni): do te doby iOS aplikaci na pozadi
  /// neuspi a dovoli ji spustit zvuk.
  Future<void> _onLiveCommand(String cmd) async {
    switch (cmd) {
      case 'toggle':
        if (!hasContent) return;
        if (isOn) {
          await togglePlay();
        } else {
          unawaited(togglePlay());
          await _waitAudible();
        }
      case 'next':
        unawaited(isBooks ? nextEpisode() : next());
        await _waitAudible();
      case 'prev':
        unawaited(isBooks ? previousEpisode() : previous());
        await _waitAudible();
    }
  }

  /// Pocka, az se dohraje ladeni a stanice (nebo kniha) opravdu hraje.
  /// Nejvys 9 sekund; kdyz se mezitim prehravani vypne, skonci hned.
  Future<void> _waitAudible() async {
    final end = DateTime.now().add(const Duration(seconds: 9));
    await Future<void>.delayed(const Duration(milliseconds: 150));
    while (DateTime.now().isBefore(end)) {
      if (!isOn) return;
      if (!isTuning && audio.audible) return;
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
  }
}
