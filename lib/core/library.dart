import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'l10n.dart';
import 'mix.dart';
import 'models.dart';
import 'plat.dart';
import 'visual_data.dart';

/// Knihovna radii.
///
/// Vse zije ve slozce Documents aplikace, takze je videt i v aplikaci
/// Soubory (Na mem iPhonu > Nightwave > Radia / Audioknihy).
class LibraryService {
  static const audioExtensions = {'.mp3', '.flac', '.m4a', '.m4b', '.aac', '.wav'};

  late Directory root;
  late Directory _metaDir;
  late Directory _artDir;
  late File _cacheFile;
  Map<String, dynamic> _cache = {};

  /// Jen pro testy: jina korenova slozka.
  static Directory? rootOverride;

  /// Android: slozka primo v ulozisti telefonu ceka na povoleni.
  bool needsStorageAccess = false;

  /// iPhone: Dokumenty aplikace (videt v Souborech).
  /// Mac a Windows: Hudba/Nightwave.
  /// Android: slozka Nightwave v ulozisti telefonu, bez povoleni slozka aplikace.
  Future<Directory> _pickRoot() async {
    if (Plat.desktop) {
      final home = Platform.environment[Plat.windows ? 'USERPROFILE' : 'HOME'];
      final base = home != null
          ? p.join(home, 'Music')
          : (await getApplicationSupportDirectory()).path;
      return Directory(p.join(base, 'Nightwave'));
    }
    if (Plat.android) {
      final shared = await AudioAnalyzer.storage();
      needsStorageAccess = shared == '';
      if (shared != null && shared.isNotEmpty) return Directory(shared);
      return await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    }
    return getApplicationDocumentsDirectory();
  }

  /// Android: uzivatel mezitim povolil pristup k ulozisti. Presune knihovnu
  /// do viditelne slozky Nightwave. Vraci true, kdyz se koren zmenil.
  Future<bool> adoptSharedStorage() async {
    if (!needsStorageAccess) return false;
    final shared = await AudioAnalyzer.storage();
    if (shared == null || shared.isEmpty) return false;
    needsStorageAccess = false;
    final old = root;
    root = Directory(shared);
    await root.create(recursive: true);
    final before = [radioFolderName, booksFolderName, VisualAnalyzer.folderName];
    _pickNames();
    final after = [radioFolderName, booksFolderName, VisualAnalyzer.folderName];
    for (var i = 0; i < before.length; i++) {
      final from = Directory(p.join(old.path, before[i]));
      if (from.existsSync()) await _moveInto(from, Directory(p.join(root.path, after[i])));
    }
    return true;
  }

  static Future<void> _moveInto(Directory from, Directory to) async {
    await to.create(recursive: true);
    for (final e in from.listSync()) {
      final target = p.join(to.path, p.basename(e.path));
      if (e is Directory) {
        await _moveInto(e, Directory(target));
      } else if (e is File && !File(target).existsSync()) {
        try {
          await e.rename(target);
        } catch (_) {
          await e.copy(target);
          await e.delete();
        }
      }
    }
    if (from.listSync().isEmpty) await from.delete();
  }

  Future<void> init() async {
    root = rootOverride ?? await _pickRoot();
    await root.create(recursive: true);
    _pickNames();
    final support = await getApplicationSupportDirectory();
    _metaDir = Directory(p.join(support.path, 'meta'));
    _artDir = Directory(p.join(_metaDir.path, 'art'));
    await _artDir.create(recursive: true);
    _cacheFile = File(p.join(_metaDir.path, 'cache.json'));
    _aliasFile = File(p.join(_metaDir.path, 'aliases.json'));
    _durFile = File(p.join(_metaDir.path, 'durations.json'));
    try {
      if (await _durFile.exists()) {
        _durations = jsonDecode(await _durFile.readAsString()) as Map<String, dynamic>;
      }
    } catch (_) {
      _durations = {};
    }
    try {
      if (await _aliasFile.exists()) {
        _aliases = (jsonDecode(await _aliasFile.readAsString()) as Map<String, dynamic>).cast<String, String>();
      }
    } catch (_) {
      _aliases = {};
    }
    if (await _cacheFile.exists()) {
      try {
        _cache = jsonDecode(await _cacheFile.readAsString()) as Map<String, dynamic>;
      } catch (_) {
        _cache = {};
      }
    }
  }

  late File _durFile;
  Map<String, dynamic> _durations = {};

  /// Soubory mixovanych radii nalezene pri poslednim nacteni (pro uklid).
  final _mixSeen = <String>{};

  /// Mixovane radio: podslozka skupiny, ktera ma pisnicky primo v sobe
  /// (a obvykle i podslozku "DJ & Idents"). Delky souboru se ctou jen
  /// poprve, pak jsou v mezipameti.
  Future<Station?> _scanMix(Directory dir, String rel) async {
    bool isAudio(File f) =>
        !p.basename(f.path).startsWith('.') && audioExtensions.contains(p.extension(f.path).toLowerCase());
    final songs = dir.listSync().whereType<File>().where(isAudio).toList()
      ..sort((a, b) => naturalCompare(p.basename(a.path), p.basename(b.path)));
    if (songs.isEmpty) return null;
    final extras = <File>[];
    for (final sub in dir.listSync().whereType<Directory>()) {
      if (p.basename(sub.path).startsWith('.')) continue;
      extras.addAll(sub.listSync(recursive: true).whereType<File>().where(isAudio));
    }
    extras.sort((a, b) => naturalCompare(p.basename(a.path), p.basename(b.path)));

    String relOf(File f) => '$rel/${p.relative(f.path, from: dir.path).replaceAll(r'\', '/')}';
    String keyOf(File f) {
      final st = f.statSync();
      return '${relOf(f)}|${st.size}';
    }

    final all = [...songs, ...extras];
    for (final f in all) {
      _mixSeen.add(keyOf(f));
    }
    final missing = all.where((f) => _durations[keyOf(f)] == null).toList();
    if (missing.isNotEmpty) {
      final ds = await AudioAnalyzer.durations([for (final f in missing) f.path]);
      for (var i = 0; i < missing.length && i < ds.length; i++) {
        var d = ds[i];
        // Kdyz to nepozna system, zkusi se delka z hlavicky souboru.
        if (d <= 0) d = await _headerDuration(missing[i].path);
        if (d > 0) _durations[keyOf(missing[i])] = d;
      }
      try {
        await _durFile.writeAsString(jsonEncode(_durations));
      } catch (_) {}
    }
    final byPath = <String, double>{
      for (final f in all) f.path: ((_durations[keyOf(f)] as num?) ?? 0).toDouble(),
    };
    final spec = MixSpec.parse(
      songFiles: [for (final f in songs) (path: f.path, rel: relOf(f))],
      extraFiles: [for (final f in extras) (path: f.path, rel: relOf(f))],
      dur: (path) => byPath[path] ?? 0,
    );
    if (spec.isEmpty) return null;
    // Obrazek stanice: cover.jpg / folder.jpg (nebo .png) ve slozce.
    final art = _coverIn(dir);
    return Station(
      path: dir.path,
      relPath: rel,
      title: p.basename(dir.path),
      format: 'MIX',
      artPath: art,
      seedKey: _aliases[rel],
      mix: spec,
    );
  }

  static Future<double> _headerDuration(String path) async {
    try {
      return await Isolate.run(() => (readMetadata(File(path)).duration?.inMilliseconds ?? 0) / 1000);
    } catch (_) {
      return 0;
    }
  }

  late File _aliasFile;
  Map<String, String> _aliases = {};

  /// Soubor byl preveden (zmensen) a ma novou cestu: zapamatovat si puvodni,
  /// at stanice nezmeni frekvenci ani misto v "zivem vysilani".
  Future<void> addAlias(String newRel, String oldRel) async {
    _aliases[newRel] = _aliases[oldRel] ?? oldRel;
    _aliases.remove(oldRel);
    try {
      await _aliasFile.writeAsString(jsonEncode(_aliases));
    } catch (_) {}
  }

  /// Dve hlavni slozky v Documents (videt v aplikaci Soubory):
  /// Radia/<skupina>/<stanice> a Audioknihy/<kniha>/<kapitoly>.
  /// Nova instalace je zalozi podle jazyka (cesky, jinak anglicky), potom
  /// uz zustavaji, i kdyz se jazyk zmeni.
  static String booksFolderName = 'Audioknihy';
  static String radioFolderName = 'R\u00e1dia';

  void _pickNames() {
    bool has(String n) => Directory(p.join(root.path, n)).existsSync();
    final czech = has('R\u00e1dia') || has('Audioknihy') || (!has('Radio') && !has('Audiobooks') && L.czech);
    radioFolderName = czech ? 'R\u00e1dia' : 'Radio';
    booksFolderName = czech ? 'Audioknihy' : 'Audiobooks';
    VisualAnalyzer.folderName = czech ? 'Vizualizace' : 'Visualizations';
  }

  Directory get booksRoot => Directory(p.join(root.path, booksFolderName));
  Directory get radioRoot => Directory(p.join(root.path, radioFolderName));

  /// Nazvy, ktere v korenu nejsou skupinou radii. "Rádia" muze iOS vratit
  /// i v rozlozenem tvaru (a + carka), proto obe varianty.
  static const _reservedTop = {
    'Inbox', 'Audioknihy', 'R\u00e1dia', 'Ra\u0301dia', 'Vizualizace', 'Radio', 'Audiobooks', 'Visualizations', //
  };

  /// Jednorazove presune stare skupiny radii z korene Documents do slozky Radia.
  /// Vraci true, kdyz neco presunul (aplikace pak prepise ulozene cesty).
  Future<bool> migrateLegacyLayout() async {
    await booksRoot.create(recursive: true);
    await radioRoot.create(recursive: true);
    // Stare rozlozeni existovalo jen na iPhonu, jinde nic nepresouvat.
    if (!Plat.ios) return false;
    var moved = false;
    final legacy = root.listSync().whereType<Directory>().where((d) {
      final name = p.basename(d.path);
      return !name.startsWith('.') && !_reservedTop.contains(name);
    }).toList();
    for (final dir in legacy) {
      final name = p.basename(dir.path);
      var target = p.join(radioRoot.path, name);
      var i = 2;
      while (Directory(target).existsSync()) {
        target = p.join(radioRoot.path, '$name ($i)');
        i++;
      }
      try {
        await dir.rename(target);
        moved = true;
      } catch (_) {}
    }
    if (moved) {
      // Klice cache tagu odpovidaji novym cestam, at se nemusi vse cist znovu.
      final migrated = <String, dynamic>{};
      _cache.forEach((key, value) {
        final isNew = key.startsWith('$booksFolderName/') || key.startsWith('$radioFolderName/');
        migrated[isNew ? key : '$radioFolderName/$key'] = value;
      });
      _cache = migrated;
      await _cacheFile.writeAsString(jsonEncode(_cache));
    }
    return moved;
  }

  /// Projde radia i audioknihy najednou (sdileji cache tagu).
  Future<({List<RadioFolder> radio, List<RadioFolder> books})> scanAll() async {
    await booksRoot.create(recursive: true);
    await radioRoot.create(recursive: true);
    final seen = <String>{};
    var changed = false;
    _mixSeen.clear();

    Future<List<RadioFolder>> scanRoot(Directory base, String relPrefix, {required bool books}) async {
      final dirs = base
          .listSync()
          .whereType<Directory>()
          .where((d) {
            final name = p.basename(d.path);
            return !name.startsWith('.');
          })
          .toList()
        ..sort((a, b) => naturalCompare(p.basename(a.path), p.basename(b.path)));

      final result = <RadioFolder>[];
      for (final dir in dirs) {
        final folderName = p.basename(dir.path);
        final files = dir
            .listSync()
            .whereType<File>()
            .where((f) =>
                !p.basename(f.path).startsWith('.') &&
                audioExtensions.contains(p.extension(f.path).toLowerCase()))
            .toList()
          ..sort((a, b) => naturalCompare(p.basename(a.path), p.basename(b.path)));

        var items = <Station>[];
        for (final file in files) {
          final rel = '$relPrefix$folderName/${p.basename(file.path)}';
          seen.add(rel);
          final stat = file.statSync();
          final cached = _cache[rel];
          Map<String, dynamic>? meta;
          if (cached is Map<String, dynamic> &&
              cached['size'] == stat.size &&
              cached['mtime'] == stat.modified.millisecondsSinceEpoch) {
            meta = cached;
            // Obrazek z cache musi opravdu existovat, jinak tagy precist znovu.
            final a = _artFile(meta['art'] as String?);
            if (meta['art'] != null && (a == null || !a.existsSync())) meta = null;
          }
          if (meta == null) {
            meta = await _readMeta(file.path, rel, stat);
            _cache[rel] = meta;
            changed = true;
          }
          final art = _artFile(meta['art'] as String?)?.path;
          final tagTitle = (meta['title'] as String?)?.trim();
          items.add(Station(
            path: file.path,
            relPath: rel,
            title: tagTitle != null && tagTitle.isNotEmpty ? tagTitle : _titleFromFile(file.path),
            artist: meta['artist'] as String?,
            album: meta['album'] as String?,
            artPath: art != null && File(art).existsSync() ? art : null,
            format: p.extension(file.path).replaceFirst('.', '').toUpperCase(),
            seedKey: _aliases[rel],
          ));
        }
        // Mixovana radia: podslozky s pisnickami (jen u radii).
        if (!books) {
          final subs = dir.listSync().whereType<Directory>().where((d) => !p.basename(d.path).startsWith('.')).toList()
            ..sort((a, b) => naturalCompare(p.basename(a.path), p.basename(b.path)));
          for (final sub in subs) {
            final rel = '$relPrefix$folderName/${p.basename(sub.path)}';
            try {
              final st = await _scanMix(sub, rel);
              if (st != null) items.add(st);
            } catch (e) {
              debugPrint('Mixovane radio ${sub.path}: $e');
            }
          }
        }
        // U knih maji kapitoly casto stejny titul v tagu: pak radsi nazev souboru.
        if (books && items.map((e) => e.title).toSet().length < items.length) {
          items = [for (final e in items) e.copyWith(title: _titleFromFile(e.path))];
        }
        if (books) items = _dropNumbers(items);
        result.add(RadioFolder(name: folderName, path: dir.path, stations: items, cover: books ? _coverIn(dir) : null));
      }
      return result;
    }

    final radio = await scanRoot(radioRoot, '$radioFolderName/', books: false);
    final books = await scanRoot(booksRoot, '$booksFolderName/', books: true);

    // Uklid cache po smazanych souborech.
    final stale = _cache.keys.where((k) => !seen.contains(k)).toList();
    for (final key in stale) {
      final art = _artFile((_cache[key] as Map?)?['art'] as String?);
      if (art != null) {
        try {
          art.deleteSync();
        } catch (_) {}
      }
      _cache.remove(key);
      changed = true;
    }
    if (changed) {
      await _cacheFile.writeAsString(jsonEncode(_cache));
    }
    // Kdyz se nic nenaslo, muze jit i o chybu cteni: pak radsi nic nemazat.
    if (radio.isNotEmpty || books.isNotEmpty) await _cleanupMeta(radio, books);
    return (radio: radio, books: books);
  }

  /// Smaze vse, co patrilo k uz neexistujicim souborum: delky skladeb,
  /// puvodni cesty prevedenych souboru a obrazky, ke kterym nic nepatri.
  Future<void> _cleanupMeta(List<RadioFolder> radio, List<RadioFolder> books) async {
    // Delky souboru mixovanych radii.
    final oldDur = _durations.length;
    _durations.removeWhere((k, _) => !_mixSeen.contains(k));
    if (_durations.length != oldDur) {
      try {
        await _durFile.writeAsString(jsonEncode(_durations));
      } catch (_) {}
    }
    // Puvodni cesty prevedenych souboru.
    final rels = <String>{
      for (final f in [...radio, ...books])
        for (final s in f.stations) s.relPath,
    };
    final oldAlias = _aliases.length;
    _aliases.removeWhere((k, _) => !rels.contains(k));
    if (_aliases.length != oldAlias) {
      try {
        await _aliasFile.writeAsString(jsonEncode(_aliases));
      } catch (_) {}
    }
    // Obrazky z tagu, ke kterym uz neni zadny soubor.
    final used = <String>{
      for (final v in _cache.values)
        if (v is Map && v['art'] is String) p.basename(v['art'] as String),
    };
    try {
      for (final f in _artDir.listSync().whereType<File>()) {
        if (!used.contains(p.basename(f.path))) f.deleteSync();
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _readMeta(String path, String rel, FileStat stat) async {
    final meta = <String, dynamic>{
      'size': stat.size,
      'mtime': stat.modified.millisecondsSinceEpoch,
    };
    try {
      // Cteni tagu bezi mimo UI vlakno, aby se aplikace nezasekla.
      final raw = await Isolate.run(() => _extractTags(path));
      meta['title'] = raw['title'];
      meta['artist'] = raw['artist'];
      meta['album'] = raw['album'];
      final bytes = raw['bytes'] as Uint8List?;
      if (bytes != null && bytes.isNotEmpty) {
        final ext = _imageExt(bytes);
        final artFile = File(p.join(
          _artDir.path,
          '${fnv1a(rel).toRadixString(16)}_${stat.modified.millisecondsSinceEpoch}.$ext',
        ));
        await artFile.writeAsBytes(bytes, flush: true);
        // Jen nazev souboru: iOS meni cestu ke slozce aplikace pri kazde instalaci.
        meta['art'] = p.basename(artFile.path);
      }
    } catch (_) {
      // Soubor bez tagu nebo neznamy format: pouzije se nazev souboru.
    }
    return meta;
  }

  /// Obrazek v cache podle nazvu (funguje i se starymi zaznamy s celou cestou).
  File? _artFile(String? stored) =>
      stored == null ? null : File(p.join(_artDir.path, p.basename(stored)));

  String _imageExt(Uint8List b) {
    if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E) return 'png';
    return 'jpg';
  }

  /// Obrazek ve slozce: cover nebo folder, jinak jediny obrazek, ktery v ni je.
  String? _coverIn(Directory dir) {
    final images = [
      for (final f in dir.listSync().whereType<File>())
        if (const ['.jpg', '.jpeg', '.png'].contains(p.extension(f.path).toLowerCase()) &&
            !p.basename(f.path).startsWith('.'))
          f.path,
    ];
    for (final i in images) {
      if (const ['cover', 'folder'].contains(p.basenameWithoutExtension(i).toLowerCase())) return i;
    }
    return images.length == 1 ? images.single : null;
  }

  static final _leadNumber = RegExp(r'^\d{1,3}(?:\s*[-.)_]\s*|\s+)(?=\D)');

  /// Kapitoly "01 Odlet", "02 Navrat": poradove cislo ukazuje seznam sam,
  /// v nazvu by bylo dvakrat. Jen kdyz ho maji vsechny kapitoly.
  List<Station> _dropNumbers(List<Station> items) {
    if (items.length < 2 || !items.every((e) => _leadNumber.hasMatch(e.title))) return items;
    final names = [for (final e in items) e.title.replaceFirst(_leadNumber, '')];
    if (names.toSet().length < names.length) return items;
    return [for (var i = 0; i < items.length; i++) items[i].copyWith(title: names[i])];
  }

  String _titleFromFile(String path) =>
      p.basenameWithoutExtension(path).replaceAll('_', ' ').trim();

  // ---------- sprava knihovny ----------

  String? validateName(String name) {
    final n = name.trim();
    if (n.isEmpty) return tr('Zadej název');
    if (n.contains(RegExp(r'[/:\\*?"<>|]')) || n.startsWith('.') || n.endsWith('.')) return tr('Název obsahuje nepovolený znak');
    if (_reservedTop.contains(n)) return tr('Tento název je rezervovaný');
    return null;
  }

  Future<void> createFolder(String name, {bool book = false}) async {
    final dir = Directory(p.join(book ? booksRoot.path : radioRoot.path, name.trim()));
    if (await dir.exists()) throw FileSystemException(tr('Složka už existuje'));
    await dir.create();
  }

  Future<void> renameFolder(RadioFolder folder, String newName) async {
    final target = p.join(p.dirname(folder.path), newName.trim());
    if (await Directory(target).exists()) throw FileSystemException(tr('Složka už existuje'));
    await Directory(folder.path).rename(target);
  }

  Future<void> deleteFolder(RadioFolder folder) async {
    await Directory(folder.path).delete(recursive: true);
  }

  Future<void> deleteStation(Station station) async {
    if (station.isMix) {
      await Directory(station.path).delete(recursive: true);
    } else {
      await File(station.path).delete();
    }
  }

  /// Otevre vyber souboru (aplikace Soubory, iCloud ...) a nahraje je do slozky.
  /// Prida zvukove soubory do slozky [dir], vrati kolik.
  Future<int> importPaths(String dir, List<String> paths) async {
    var count = 0;
    for (final src in paths) {
      if (!audioExtensions.contains(p.extension(src).toLowerCase())) continue;
      final dest = _uniquePath(dir, p.basename(src));
      final source = File(src);
      try {
        // V telefonu je vybrany soubor docasna kopie, staci ji presunout.
        // Na pocitaci je to original uzivatele, ten se jen zkopiruje.
        if (Plat.desktop) throw const FileSystemException('kopirovat');
        await source.rename(dest);
      } catch (_) {
        await source.copy(dest);
      }
      count++;
    }
    return count;
  }

  /// Prida celou slozku s hudbou (i s podslozkami, treba mixovane radio).
  Future<int> importDirectory(String src, {required bool book}) async {
    final parent = book ? booksRoot.path : radioRoot.path;
    // Slozka z knihovny samotne by se kopirovala sama do sebe.
    if (p.equals(src, root.path) || p.isWithin(root.path, src) || p.isWithin(src, root.path)) return 0;
    var target = p.join(parent, p.basename(src));
    for (var i = 2; Directory(target).existsSync(); i++) {
      target = p.join(parent, '${p.basename(src)} ($i)');
    }
    var count = 0;
    await for (final e in Directory(src).list(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      final ext = p.extension(e.path).toLowerCase();
      final audio = audioExtensions.contains(ext);
      if (!audio && !const ['.jpg', '.jpeg', '.png'].contains(ext)) continue;
      final dest = File(p.join(target, p.relative(e.path, from: src)));
      await dest.parent.create(recursive: true);
      await e.copy(dest.path);
      if (audio) count++;
    }
    if (count == 0 && Directory(target).existsSync()) await Directory(target).delete(recursive: true);
    return count;
  }

  Future<int> importInto(RadioFolder folder) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: audioExtensions.map((e) => e.substring(1)).toList(),
    );
    if (result == null) return 0;
    final count = await importPaths(folder.path, [
      for (final f in result.files)
        if (f.path != null) f.path!,
    ]);
    try {
      await FilePicker.platform.clearTemporaryFiles();
    } catch (_) {}
    return count;
  }

  String _uniquePath(String dir, String fileName) {
    var candidate = p.join(dir, fileName);
    var i = 2;
    final base = p.basenameWithoutExtension(fileName);
    final ext = p.extension(fileName);
    while (File(candidate).existsSync()) {
      candidate = p.join(dir, '$base ($i)$ext');
      i++;
    }
    return candidate;
  }
}

/// Bezi v samostatnem isolate: precte tagy a prvni obrazek.
Map<String, Object?> _extractTags(String path) {
  final m = readMetadata(File(path), getImage: true);
  final Uint8List? bytes = m.pictures.isNotEmpty ? m.pictures.first.bytes : null;
  return <String, Object?>{
    'title': m.title,
    'artist': m.artist,
    'album': m.album,
    'bytes': bytes,
  };
}
