/// Datove modely: slozka (skupina radii) a stanice (jeden soubor).
import 'l10n.dart';
import 'mix.dart';

class Station {
  Station({
    required this.path,
    required this.relPath,
    required this.title,
    required this.format,
    this.artist,
    this.album,
    this.artPath,
    this.seedKey,
    this.mix,
  }) : seed = fnv1a(_seedSource(seedKey ?? relPath));

  /// Mixovane radio (slozka s pisnickami, DJ a znelkami). Pak je [path]
  /// cesta ke slozce stanice.
  final MixSpec? mix;
  bool get isMix => mix != null;

  MixSchedule? _schedule;

  /// Program mixovaneho radia (spocita se jednou).
  MixSchedule? get schedule => mix == null ? null : (_schedule ??= MixSchedule.build(mix!, seed));

  /// Puvodni cesta souboru pred prevodem (zmensenim). Diky ni ma prevedena
  /// stanice dal stejnou frekvenci a stejne misto v "zivem vysilani".
  final String? seedKey;

  /// Nazev hlavni slozky (Rádia nebo Radio) do zakladu nepatri, stanice pak
  /// hraje na vsech zarizenich stejne.
  static String _seedSource(String rel) =>
      rel.startsWith('R\u00e1dia/') || rel.startsWith('Radio/') ? rel.substring(6) : rel;

  /// Absolutni cesta k souboru v telefonu.
  final String path;

  /// Relativni cesta "Slozka/soubor.mp3", slouzi jako stabilni identita.
  final String relPath;

  final String title;
  final String? artist;
  final String? album;

  /// Cesta k vytazene miniature (pokud soubor nejakou ma).
  final String? artPath;

  /// MP3, FLAC, ...
  final String format;

  /// Pevny posun stanice, aby vsechna radia nebezela synchronne od nuly.
  final int seed;

  /// Fejkova frekvence 87.5 az 108.0 MHz, odvozena z identity stanice.
  String get frequency {
    final tenths = 875 + (seed % 206);
    return '${tenths ~/ 10}.${tenths % 10}';
  }

  Station copyWith({String? title}) => Station(
        path: path,
        relPath: relPath,
        title: title ?? this.title,
        format: format,
        artist: artist,
        album: album,
        artPath: artPath,
        seedKey: seedKey,
        mix: mix,
      );

  String get subtitle {
    final parts = <String>[
      if (artist != null && artist!.trim().isNotEmpty) artist!.trim(),
      if (album != null && album!.trim().isNotEmpty && album != title) album!.trim(),
    ];
    return parts.isEmpty ? 'FM $frequency MHz' : parts.join(' · ');
  }
}

class RadioFolder {
  RadioFolder({required this.name, required this.path, required this.stations, this.cover});

  /// Obal knihy jako obrazek ve slozce (cover.jpg).
  final String? cover;

  final String name;
  final String path;
  final List<Station> stations;

  String get countLabel {
    final n = stations.length;
    if (n == 1) return tr('1 stanice');
    if (n >= 2 && n <= 4) return tr('{0} stanice', [n]);
    return tr('{0} stanic', [n]);
  }

  /// Pro audioknihy: "12 kapitol".
  String get chapterLabel {
    final n = stations.length;
    if (n == 1) return tr('1 kapitola');
    if (n >= 2 && n <= 4) return tr('{0} kapitoly', [n]);
    return tr('{0} kapitol', [n]);
  }

  /// Obal: prvni soubor, ktery nejaky obrazek ma.
  String? get artPath {
    if (cover != null) return cover;
    for (final s in stations) {
      if (s.artPath != null) return s.artPath;
    }
    return null;
  }
}

/// Prirozene razeni: "Kapitola 2" je pred "Kapitola 10".
int naturalCompare(String a, String b) {
  final re = RegExp(r'\d+|\D+');
  final pa = re.allMatches(a.toLowerCase()).map((m) => m.group(0)!).toList();
  final pb = re.allMatches(b.toLowerCase()).map((m) => m.group(0)!).toList();
  for (var i = 0; i < pa.length && i < pb.length; i++) {
    final x = pa[i];
    final y = pb[i];
    final dx = x.codeUnitAt(0) >= 48 && x.codeUnitAt(0) <= 57;
    final dy = y.codeUnitAt(0) >= 48 && y.codeUnitAt(0) <= 57;
    int c;
    if (dx && dy) {
      c = BigInt.parse(x).compareTo(BigInt.parse(y));
      if (c == 0) c = x.length.compareTo(y.length);
    } else {
      c = x.compareTo(y);
    }
    if (c != 0) return c;
  }
  return pa.length.compareTo(pb.length);
}

/// FNV 1a 32 bit hash, deterministicky napric spustenimi.
int fnv1a(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}

/// Jak bude probihat jedno ladeni. Kazde ladeni je jine: delka sumu,
/// zachycene "zablesky" signalu a druh ruseni na obrazovce. Zvuk i obraz
/// pouzivaji stejny profil, takze spolu sedi.
class TuneProfile {
  const TuneProfile({
    required this.hold,
    required this.noiseOut,
    required this.stationIn,
    required this.ghosts,
    required this.variant,
  });

  /// Jak dlouho hraje jen sum (hledani stanice).
  final Duration hold;

  /// Jak dlouho sum dozniva pod nove naladenou stanici (i na obrazovce).
  final Duration noiseOut;

  /// Jak dlouho stanice vyplouva na plnou hlasitost.
  final Duration stationIn;

  /// Okamziky (od zacatku ladeni), kdy na chvili problikne signal stanice.
  final List<Duration> ghosts;

  /// Druh ruseni na obrazovce: 0 zrneni, 1 rolujici pruh, 2 vodorovne cary.
  final int variant;

  static const none = TuneProfile(
    hold: Duration.zero,
    noiseOut: Duration(milliseconds: 1300),
    stationIn: Duration(milliseconds: 1200),
    ghosts: [],
    variant: 0,
  );
}
