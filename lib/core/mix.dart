import 'dart:math';

/// Mixovane radio: slozka s pisnickami a podslozkou "DJ & Idents".
/// Aplikace z nich sama sklada vysilani jako v GTA: mezi pisnickami
/// znelky a reci DJ, pres zacatek pisnicky DJ uvadi, pres konec ji louci.

enum MixKind { song, ident, line, intro, outro }

class MixClip {
  const MixClip({
    required this.path,
    required this.rel,
    required this.dur,
    required this.kind,
    this.key,
    this.artist,
    this.title,
  });

  final String path;
  final String rel;

  /// Delka v sekundach.
  final double dur;
  final MixKind kind;

  /// Normalizovany "interpret - nazev" (pisnicky a uvadeni ke konkretni pisnicce).
  final String? key;
  final String? artist;
  final String? title;
}

class MixSpec {
  MixSpec({
    required this.songs,
    required this.idents,
    required this.lines,
    required this.intros,
    required this.outros,
    required this.introsFor,
    required this.outrosFor,
  });

  /// Pisnicky; nektere jsou rozdelene na vic casti, ty jdou za sebou.
  final List<List<MixClip>> songs;
  final List<MixClip> idents;
  final List<MixClip> lines;
  final List<MixClip> intros;
  final List<MixClip> outros;
  final Map<String, List<MixClip>> introsFor;
  final Map<String, List<MixClip>> outrosFor;

  bool get isEmpty => songs.isEmpty;

  /// Vsechny soubory, ktere hraji v hlavni stope (pro vizualizer).
  Iterable<MixClip> get mainClips sync* {
    for (final g in songs) {
      yield* g;
    }
    yield* idents;
    yield* lines;
  }

  Iterable<MixClip> get allClips sync* {
    yield* mainClips;
    yield* intros;
    yield* outros;
    for (final l in introsFor.values) {
      yield* l;
    }
    for (final l in outrosFor.values) {
      yield* l;
    }
  }

  /// Rozdeli soubory stanice podle nazvu.
  /// [songFiles] jsou soubory primo ve slozce stanice, [extraFiles] soubory
  /// v podslozkach (DJ & Idents). [dur] vraci delku souboru v sekundach.
  static MixSpec parse({
    required List<({String path, String rel})> songFiles,
    required List<({String path, String rel})> extraFiles,
    required double Function(String path) dur,
  }) {
    // Pisnicky: "1602 - ARTIST - Title @hex.m4a"; casti se stejnym cislem
    // patri k sobe a hraji v poradi podle @hex.
    final groups = <String, List<({MixClip clip, String order})>>{};
    final groupOrder = <String>[];
    for (final f in songFiles) {
      final d = dur(f.path);
      if (d <= 1) continue;
      var name = _base(f.path);
      var order = '';
      final at = RegExp(r'\s*@([0-9a-fA-F]+)$').firstMatch(name);
      if (at != null) {
        order = at.group(1)!.padLeft(16, '0').toLowerCase();
        name = name.substring(0, at.start);
      }
      final idMatch = RegExp(r'^(\d+)\s*-\s*').firstMatch(name);
      final id = idMatch?.group(1);
      final display = idMatch == null ? name : name.substring(idMatch.end);
      final dash = display.indexOf(' - ');
      final artist = dash > 0 ? display.substring(0, dash).trim() : null;
      final title = (dash > 0 ? display.substring(dash + 3) : display).replaceAll('_', "'").trim();
      final clip = MixClip(
        path: f.path,
        rel: f.rel,
        dur: d,
        kind: MixKind.song,
        key: norm(display),
        artist: artist?.replaceAll('_', "'"),
        title: title,
      );
      final gk = id ?? display;
      if (!groups.containsKey(gk)) groupOrder.add(gk);
      (groups[gk] ??= []).add((clip: clip, order: order));
    }
    final songs = <List<MixClip>>[];
    for (final gk in groupOrder) {
      final parts = groups[gk]!..sort((a, b) => a.order.compareTo(b.order));
      songs.add([for (final x in parts) x.clip]);
    }

    final idents = <MixClip>[];
    final lines = <MixClip>[];
    final intros = <MixClip>[];
    final outros = <MixClip>[];
    final introsFor = <String, List<MixClip>>{};
    final outrosFor = <String, List<MixClip>>{};
    // Kdyz existuje stejny zaznam jako .ogg i .m4a, staci jeden (ogg iPhone neumi).
    for (final f in extraFiles) {
      final d = dur(f.path);
      if (d <= 0.3) continue;
      final name = _base(f.path);
      String rest(String marker) {
        final i = name.indexOf(marker);
        var r = name.substring(i + marker.length);
        r = r.replaceAll(RegExp(r'\s*\(\d+\)$'), '').replaceAll(RegExp(r'\s*\d+$'), '').trim();
        return r.startsWith('- ') ? r.substring(2).trim() : r;
      }

      MixClip clip(MixKind k, [String? key]) =>
          MixClip(path: f.path, rel: f.rel, dur: d, kind: k, key: key == null || key.isEmpty ? null : norm(key));

      if (name.contains('DJ Into Ads') || name.contains('DJ Into News')) {
        continue; // reklamy ani zpravy nemame, uvadeni k nim by nedavalo smysl
      } else if (name.contains('Ident')) {
        idents.add(clip(MixKind.ident));
      } else if (name.contains('DJ Intro')) {
        final k = rest('DJ Intro');
        if (k.isEmpty) {
          intros.add(clip(MixKind.intro));
        } else {
          (introsFor[norm(k)] ??= []).add(clip(MixKind.intro, k));
        }
      } else if (name.contains('DJ Outro')) {
        final k = rest('DJ Outro');
        if (k.isEmpty) {
          outros.add(clip(MixKind.outro));
        } else {
          (outrosFor[norm(k)] ??= []).add(clip(MixKind.outro, k));
        }
      } else {
        // DJ Line, Talk, Show Intro a cokoli dalsiho: mezi pisnicky.
        lines.add(clip(MixKind.line));
      }
    }
    return MixSpec(
      songs: songs,
      idents: idents,
      lines: lines,
      intros: intros,
      outros: outros,
      introsFor: introsFor,
      outrosFor: outrosFor,
    );
  }

  static String _base(String path) {
    final slash = path.lastIndexOf('/');
    var n = slash >= 0 ? path.substring(slash + 1) : path;
    final dot = n.lastIndexOf('.');
    if (dot > 0) n = n.substring(0, dot);
    return n;
  }

  /// Pro porovnani nazvu: mala pismena, jen pismena a cislice.
  static String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
}

/// Polozka hlavni stopy (pisnicka, znelka nebo rec DJ mezi pisnickami).
class MixEvent {
  const MixEvent(this.clip, this.start);
  final MixClip clip;
  final double start;
  double get end => start + clip.dur;
}

/// DJ, ktery mluvi pres pisnicku (uvadeni nebo louceni).
class MixOverlay {
  const MixOverlay(this.clip, this.start);
  final MixClip clip;
  final double start;
  double get end => start + clip.dur;
}

/// Pevny "program" stanice. Kazda stanice ma svuj (podle seed), opakuje se
/// po [length] sekundach a podle hodin se z nej pocita, co zrovna hraje.
class MixSchedule {
  MixSchedule._(this.events, this.overlays, this.length);

  final List<MixEvent> events;
  final List<MixOverlay> overlays;
  final double length;

  /// Tri ruzne zamichane pruchody vsemi pisnickami.
  static MixSchedule build(MixSpec spec, int seed) {
    final rnd = Random(seed);
    final events = <MixEvent>[];
    final overlays = <MixOverlay>[];
    var t = 0.0;
    var lastSong = -1;
    MixClip? lastExtra;

    MixClip? pick(List<MixClip> list) {
      if (list.isEmpty) return null;
      if (list.length == 1) return list.first;
      MixClip c;
      do {
        c = list[rnd.nextInt(list.length)];
      } while (identical(c, lastExtra));
      return c;
    }

    void addMain(MixClip c) {
      events.add(MixEvent(c, t));
      t += c.dur;
      if (c.kind != MixKind.song) lastExtra = c;
    }

    final n = spec.songs.length;
    for (var pass = 0; pass < 3; pass++) {
      final order = List<int>.generate(n, (i) => i)..shuffle(rnd);
      if (n > 1 && order.first == lastSong) {
        final x = order.removeAt(0);
        order.add(x);
      }
      for (final si in order) {
        // Mezi pisnickami: znelka, rec DJ, obcas oboji, obcas nic.
        final r = rnd.nextDouble();
        if (r < 0.32) {
          final c = pick(spec.idents) ?? pick(spec.lines);
          if (c != null) addMain(c);
        } else if (r < 0.58) {
          final c = pick(spec.lines) ?? pick(spec.idents);
          if (c != null) addMain(c);
        } else if (r < 0.66) {
          final a = pick(spec.idents);
          if (a != null) addMain(a);
          final b = pick(spec.lines);
          if (b != null) addMain(b);
        }

        final parts = spec.songs[si];
        final songStart = t;
        for (final c in parts) {
          addMain(c);
        }
        final songEnd = t;
        lastSong = si;
        final key = parts.first.key;
        final firstDur = parts.first.dur;

        // Uvadeni pres zacatek pisnicky.
        var introEnd = songStart;
        final own = key == null ? null : spec.introsFor[key];
        MixClip? intro;
        if (own != null && own.isNotEmpty && rnd.nextDouble() < 0.8) {
          intro = own[rnd.nextInt(own.length)];
        } else if (spec.intros.isNotEmpty && rnd.nextDouble() < 0.3) {
          intro = spec.intros[rnd.nextInt(spec.intros.length)];
        }
        if (intro != null && intro.dur + 6 < firstDur) {
          final s = songStart + 0.6 + rnd.nextDouble() * 0.8;
          overlays.add(MixOverlay(intro, s));
          introEnd = s + intro.dur;
        }

        // Louceni pres konec pisnicky.
        final ownOut = key == null ? null : spec.outrosFor[key];
        MixClip? outro;
        if (ownOut != null && ownOut.isNotEmpty && rnd.nextDouble() < 0.6) {
          outro = ownOut[rnd.nextInt(ownOut.length)];
        } else if (spec.outros.isNotEmpty && rnd.nextDouble() < 0.18) {
          outro = spec.outros[rnd.nextInt(spec.outros.length)];
        }
        if (outro != null) {
          final s = songEnd - outro.dur - 1.2;
          if (s > introEnd + 20) overlays.add(MixOverlay(outro, s));
        }
      }
    }
    return MixSchedule._(events, overlays, t <= 0 ? 1 : t);
  }

  /// Index polozky, ktera hraje v case [t] (0 <= t < length).
  int indexAt(double t) {
    var lo = 0;
    var hi = events.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (events[mid].start <= t) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }
}
