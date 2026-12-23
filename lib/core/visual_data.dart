import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// Predem spocitana hlasitost a spektrum jednoho souboru.
/// Snimek = hlasitost L, hlasitost R a [bands] pasem spektra (0..1).
class VisualData {
  VisualData(this.bytes)
      : fps = bytes[4],
        bands = bytes[5];

  static const header = 8;

  final Uint8List bytes;
  final int fps;
  final int bands;

  int get stride => 2 + bands;
  int get frames => (bytes.length - header) ~/ stride;

  static bool valid(Uint8List b) =>
      b.length > header && b[0] == 0x4E && b[1] == 0x57 && b[2] == 0x56 && b[3] == 0x31 && b[4] > 0 && b[5] > 0;

  /// Hodnoty v case [pos] (plynule mezi snimky) do [out] (delka [stride]).
  bool sample(Duration pos, List<double> out) {
    final count = frames;
    if (count == 0) return false;
    final t = pos.inMicroseconds * fps / 1e6;
    var i = t.floor();
    var f = t - i;
    if (i < 0) {
      i = 0;
      f = 0;
    }
    if (i >= count - 1) {
      i = count - 1;
      f = 0;
    }
    final a = header + i * stride;
    final b = i + 1 < count ? a + stride : a;
    final n = out.length < stride ? out.length : stride;
    for (var k = 0; k < n; k++) {
      out[k] = (bytes[a + k] * (1 - f) + bytes[b + k] * f) / 255.0;
    }
    return true;
  }
}

/// Rozbor stanic pro vizualizer. Kazda stanice se rozebere jen jednou
/// a vysledek zustane ve slozce Vizualizace (vedle Radii a Audioknih).
/// Kdyz stanici smazes nebo nahradis jinym souborem, jeji rozbor se pri
/// dalsim nacteni knihovny sam smaze.
class VisualAnalyzer {
  VisualAnalyzer._();
  static final instance = VisualAnalyzer._();

  static const fps = 25;
  /// Nazev slozky, podle jazyka ho nastavi LibraryService.
  static String folderName = 'Vizualizace';

  /// Zmeni se, kdyz je hotovy dalsi rozbor (pro prekresleni a postup).
  final ValueNotifier<int> changed = ValueNotifier(0);

  final _loaded = <String, VisualData>{}; // podle cesty k souboru
  final _order = Queue<String>(); // v pameti drzime jen par souboru
  final _queue = <Station>[];
  final _failed = <String>{};
  Station? _working;
  Directory? _dir;

  /// Nastavi koren dokumentu aplikace (slozka Vizualizace bude v nem).
  Future<void> configure(Directory documents) async {
    _dir = Directory(p.join(documents.path, folderName));
    try {
      if (!_dir!.existsSync()) _dir!.createSync(recursive: true);
      // Stara skryta mezipamet z prvni verze uz neni potreba.
      final old = Directory(p.join((await getApplicationSupportDirectory()).path, 'visual'));
      if (old.existsSync()) old.deleteSync(recursive: true);
    } catch (_) {}
  }

  VisualData? dataFor(String path) => _loaded[path];
  bool isWorking(String path) => _working?.path == path || _queue.any((s) => s.path == path);
  bool failed(String path) => _failed.contains(path);
  bool get busy => _working != null || _queue.isNotEmpty;

  /// Soubor s rozborem stanice: Vizualizace/<slozka>/<soubor>.<velikost>.nwv
  File? fileFor(Station s) {
    final dir = _dir;
    if (dir == null) return null;
    final int size;
    try {
      size = File(s.path).lengthSync();
    } catch (_) {
      return null;
    }
    var rel = s.relPath;
    for (final prefix in const ['Rádia/', 'Rádia/', 'Radio/']) {
      if (rel.startsWith(prefix)) rel = rel.substring(prefix.length);
    }
    return File(p.joinAll([dir.path, ...rel.split('/')]) + '.${size.toRadixString(16)}.nwv');
  }

  /// Je stanice uz rozebrana (lezi rozbor na disku)?
  bool isDone(Station s) => fileFor(s)?.existsSync() ?? false;

  /// Chci data pro tuhle stanici hned (jde na zacatek fronty).
  void want(Station s) {
    if (s.isMix) return;
    if (_loaded.containsKey(s.path)) {
      _order
        ..remove(s.path)
        ..addLast(s.path);
      return;
    }
    if (_failed.contains(s.path) || _working?.path == s.path) return;
    _queue
      ..removeWhere((e) => e.path == s.path)
      ..insert(0, s);
    _pump();
  }

  /// Ostatni stanice rozebrat postupne na pozadi (jen ty, co jeste nejsou).
  void prefetch(Iterable<Station> stations) {
    for (final s in stations) {
      if (s.isMix) continue;
      if (_failed.contains(s.path) || _working?.path == s.path || _queue.any((e) => e.path == s.path)) continue;
      // Pozor: soubor se stejnym nazvem mohl byt mezitim zmenseny, pak jeho
      // stary rozbor neplati, i kdyz je jeste v pameti.
      if (isDone(s)) continue;
      _queue.add(s);
    }
    _pump();
  }

  /// Zkusit znovu i stanice, ktere se rozebrat nepovedly.
  void retryFailed(Iterable<Station> stations) {
    _failed.clear();
    prefetch(stations);
  }

  /// Smaze rozbory, ke kterym uz neexistuje stanice (smazana, prejmenovana,
  /// nahrazena jinym souborem), a prazdne slozky.
  Future<void> cleanup(Iterable<Station> stations) async {
    final dir = _dir;
    if (dir == null || !dir.existsSync()) return;
    final keep = <String>{};
    for (final s in stations) {
      final f = fileFor(s);
      if (f != null) keep.add(p.normalize(f.path));
    }
    final working = _working == null ? null : fileFor(_working!)?.path;
    try {
      final entries = dir.listSync(recursive: true);
      for (final e in entries.whereType<File>()) {
        final path = p.normalize(e.path);
        if (keep.contains(path)) continue;
        if (working != null && (path == p.normalize(working) || path == p.normalize('$working.tmp'))) continue;
        try {
          e.deleteSync();
        } catch (_) {}
      }
      // Prazdne slozky odspodu.
      final dirs = entries.whereType<Directory>().toList()..sort((a, b) => b.path.length.compareTo(a.path.length));
      for (final d in dirs) {
        // Do slozky se prave muze zapisovat rozbor, jen v ni jeste nic neni.
        if (working != null && p.isWithin(d.path, working)) continue;
        try {
          if (d.existsSync() && d.listSync().isEmpty) d.deleteSync();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Uklid vizualizace selhal: $e');
    }
    changed.value++;
  }

  /// Pozastavit rozbor (napr. behem zmensovani hudby, at se neperou o procesor).
  bool get hold => _hold;
  set hold(bool v) {
    _hold = v;
    if (!v) _pump();
  }

  bool _hold = false;

  Future<void> _pump() async {
    if (_hold || _working != null || _queue.isEmpty) return;
    final s = _queue.removeAt(0);
    _working = s;
    changed.value++;
    try {
      final data = await _get(s);
      if (data != null) {
        _remember(s.path, data);
      } else {
        _failed.add(s.path);
      }
    } catch (e) {
      debugPrint('Rozbor zvuku selhal: $e');
      _failed.add(s.path);
    }
    _working = null;
    changed.value++;
    _pump();
  }

  void _remember(String path, VisualData data) {
    _loaded[path] = data;
    _order
      ..remove(path)
      ..addLast(path);
    // V pameti nejvic 6 souboru (hodina = asi 1,6 MB).
    while (_order.length > 6) {
      _loaded.remove(_order.removeFirst());
    }
  }

  Future<VisualData?> _get(Station s) async {
    if (!File(s.path).existsSync()) return null;
    final out = fileFor(s);
    if (out == null) return null;
    if (out.existsSync()) {
      final bytes = await out.readAsBytes();
      if (VisualData.valid(bytes)) return VisualData(bytes);
    }
    out.parent.createSync(recursive: true);
    final ok = await AudioAnalyzer.analyze(path: s.path, out: out.path, fps: fps);
    if (!ok || !out.existsSync()) return null;
    final bytes = await out.readAsBytes();
    return VisualData.valid(bytes) ? VisualData(bytes) : null;
  }
}
