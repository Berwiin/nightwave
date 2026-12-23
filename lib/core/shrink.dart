import 'dart:io';

import 'dart:isolate';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'l10n.dart';
import 'models.dart';
import 'mp4_tags.dart';
import 'plat.dart';
import 'visual_data.dart';

/// Moznosti zmenseni hudby (AAC v M4A, prevod primo v telefonu).
class ShrinkQuality {
  const ShrinkQuality(this.label, this.note, this.bitrate, {this.he = false});
  final String label;
  final String note;
  final int bitrate;
  final bool he;

  /// Kolik zabere hodina hudby.
  int get mbPerHour => (bitrate * 3600 / 8 / 1e6).round();

  /// Popis kvality; u audioknih s ohledem na mluvene slovo.
  String noteFor(bool books) => books && he ? 'HE-AAC 64 kb/s, na mluvené slovo ideální' : note;

  /// Windows umi zakodovat jen AAC do 192 kb/s, ostatni i HE-AAC a 256 kb/s.
  static final all = Plat.windows
      ? const [
          ShrinkQuality('Vysoká', 'AAC 192 kb/s, prakticky stejná', 192000),
          ShrinkQuality('Dobrá', 'AAC 160 kb/s, rozdíl těžko poznáš', 160000),
          ShrinkQuality('Úsporná', 'AAC 128 kb/s, dobrá', 128000),
          ShrinkQuality('Malá', 'AAC 96 kb/s, na mluvené slovo stačí', 96000),
        ]
      : _full;

  static const _full = [
    ShrinkQuality('Stejná', 'AAC 256 kb/s, k nerozeznání', 256000),
    ShrinkQuality('Vysoká', 'AAC 192 kb/s, prakticky stejná', 192000),
    ShrinkQuality('Úsporná', 'AAC 128 kb/s, dobrá', 128000),
    ShrinkQuality('Malá', 'HE-AAC 64 kb/s, na rádio stačí', 64000, he: true),
  ];
}

/// Postupne prevede soubory do usporneho AAC. Puvodni soubor se smaze az
/// po uspesnem prevodu, a jen kdyz je novy soubor opravdu mensi.
class ShrinkService extends ChangeNotifier {
  bool running = false;

  /// Co se prevadi (nebo naposledy prevadelo): true audioknihy, false radia.
  bool books = false;
  int done = 0;
  int total = 0;
  int converted = 0;
  int savedBytes = 0;
  String? current;
  int currentBytes = 0;
  bool _stop = false;

  void stop() {
    _stop = true;
    notifyListeners();
  }

  // ---------- ziva aktivita (zamcena obrazovka, Dynamic Island) ----------

  bool _live = false;
  bool _liveOn = false;

  /// Ukazovat prubeh jako zivou aktivitu. Jde prepnout i behem prevodu.
  set live(bool v) {
    _live = v;
    if (!running) return;
    if (v && !_liveOn) {
      _liveStart();
    } else if (!v && _liveOn) {
      _liveOn = false;
      AudioAnalyzer.liveEnd();
    }
  }

  Map<String, Object> _liveState({bool finished = false, String? text}) => {
        // Hotove texty: rozsireni aplikace s aktivitou preklady nema.
        't': {
          'kind': tr(books ? 'AUDIOKNIHY' : 'RÁDIA'),
          'head': tr('NIGHTWAVE · ÚSPORA MÍSTA'),
          'title': finished
              ? tr(books ? 'Audioknihy zmenšeny' : 'Rádia zmenšena')
              : tr(books ? 'Zmenšuji audioknihy' : 'Zmenšuji rádia'),
          'done': tr('HOTOVO'),
          'saved': tr('ušetřeno {0}', [formatBytes(savedBytes)]),
          'count': tr('{0} z {1}', [finished ? done : done + 1, total]),
        },
        'done': done,
        'total': total,
        'current': text ?? current ?? '',
        'saved': formatBytes(savedBytes),
        'finished': finished,
      };

  Future<void> _liveStart() async {
    _liveOn = true;
    final ok = await AudioAnalyzer.liveStart(kind: books ? 'AUDIOKNIHY' : 'RÁDIA', state: _liveState());
    if (!ok) _liveOn = false;
  }

  void _liveUpdate() {
    if (_liveOn) AudioAnalyzer.liveUpdate(_liveState());
  }

  Future<void> _one(
    Station s,
    File src,
    File tmp,
    ShrinkQuality q,
    Future<void> Function(Station old, String newPath) onRenamed,
  ) async {
    final before = src.lengthSync();
    if (tmp.existsSync()) tmp.deleteSync();
    final r = await AudioAnalyzer.convert(path: s.path, out: tmp.path, bitrate: q.bitrate, he: q.he);
    if (r != 'ok' || !tmp.existsSync()) return;
    // Na vsech systemech: iPhone a Mac nazev z FLAC sami nekdy neprenesou.
    await _copyTags(s.path, tmp.path);
    final after = tmp.lengthSync();
    // Jen kdyz je to opravdu znatelne mensi, jinak nechat original.
    if (after <= 0 || after >= before * 0.92) return;
    final dir = p.dirname(s.path);
    final base = p.basenameWithoutExtension(s.path);
    var target = p.join(dir, '$base.m4a');
    if (target != s.path && File(target).existsSync()) {
      var i = 2;
      while (File(p.join(dir, '$base ($i).m4a')).existsSync()) {
        i++;
      }
      target = p.join(dir, '$base ($i).m4a');
    }
    // Nejdriv dostat novy soubor do cilove slozky, original smazat az
    // nakonec: ani pri padu nebo plnem disku se pisnicka neztrati.
    final staged = File(p.join(dir, '.nightwave_prevod.m4a'));
    try {
      try {
        await tmp.rename(staged.path);
      } catch (_) {
        await tmp.copy(staged.path);
      }
      await staged.rename(target);
    } catch (_) {
      if (staged.existsSync()) staged.deleteSync();
      rethrow;
    }
    if (target != s.path) {
      try {
        await src.delete();
      } catch (_) {
        // Windows: puvodni soubor prave hraje a je zamceny. Nechat ho byt.
        File(target).deleteSync();
        rethrow;
      }
    }
    savedBytes += before - after;
    converted++;
    await onRenamed(s, target);
  }

  /// [onRenamed] dostane starou a novou relativni cestu prevedeneho souboru.
  Future<void> run(
    List<Station> stations,
    ShrinkQuality q, {
    required bool books,
    required Future<void> Function(Station old, String newPath) onRenamed,
  }) async {
    if (running) return;
    running = true;
    this.books = books;
    _stop = false;
    done = 0;
    converted = 0;
    savedBytes = 0;
    // Nejvetsi soubory napred: uspora je videt hned.
    int sizeOf(Station s) {
      try {
        return File(s.path).lengthSync();
      } catch (_) {
        return 0;
      }
    }

    final sizes = {for (final s in stations) s.path: sizeOf(s)};
    stations = [...stations]..sort((a, b) => sizes[b.path]!.compareTo(sizes[a.path]!));
    total = stations.length;
    VisualAnalyzer.instance.hold = true;
    notifyListeners();
    if (_live) await _liveStart();
    final tmpDir = await getTemporaryDirectory();
    final tmp = File(p.join(tmpDir.path, 'nightwave_prevod.m4a'));
    try {
      for (final s in stations) {
        if (_stop) break;
        current = s.title;
        currentBytes = sizes[s.path] ?? 0;
        notifyListeners();
        _liveUpdate();
        final src = File(s.path);
        if (!src.existsSync()) {
          done++;
          continue;
        }
        try {
          await _one(s, src, tmp, q, onRenamed);
        } catch (e) {
          // Jeden zamceny nebo poskozeny soubor nesmi zastavit zbytek.
          debugPrint('Zmenseni ${s.title}: $e');
        }
        if (tmp.existsSync()) tmp.deleteSync();
        done++;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Zmenseni selhalo: $e');
    } finally {
      if (tmp.existsSync()) {
        try {
          tmp.deleteSync();
        } catch (_) {}
      }
      if (_liveOn) {
        _liveOn = false;
        AudioAnalyzer.liveEnd(finalState: _liveState(finished: true, text: _stop ? tr('Zastaveno') : tr('Hotovo')));
      }
      running = false;
      current = null;
      VisualAnalyzer.instance.hold = false;
      notifyListeners();
    }
  }
}

/// Nazev, interpret, album a obrazek z puvodniho souboru do noveho.
Future<void> _copyTags(String from, String to) async {
  try {
    await Isolate.run(() async {
      final m = readMetadata(File(from), getImage: true);
      // Bez nazvu neni co prepisovat, nechat to, co prenesl prevod.
      if ((m.title ?? '').trim().isEmpty && m.pictures.isEmpty) return;
      await Mp4Tags.write(to,
          title: m.title,
          artist: m.artist,
          album: m.album,
          picture: m.pictures.isNotEmpty ? m.pictures.first.bytes : null);
    });
  } catch (_) {
    // Puvodni soubor tagy nema.
  }
}

/// Velikost souboru v citelne podobe (1,4 GB / 230 MB).
String formatBytes(int b) {
  if (b >= 1e9) return '${L.decimal((b / 1e9).toStringAsFixed(1))} GB';
  return '${(b / 1e6).round()} MB';
}
