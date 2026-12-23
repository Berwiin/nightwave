import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/plat.dart';

/// Nazev aplikace na jednom miste, at jde snadno zmenit.
const kAppName = 'NIGHTWAVE';
const kAppScript = 'FM';

/// Povrch tlacitek a panelu: plochy, chromovy (odrazi se pri naklonu
/// telefonu) a Liquid Glass (pruhledne sklo nad rozmazanym obalem).
enum Finish { flat, chrome, glass }

/// Jedna barevna sada (skin).
class RetroPalette {
  const RetroPalette({
    required this.id,
    required this.name,
    required this.isLight,
    this.finish = Finish.flat,
    required this.bg,
    required this.panel,
    required this.panelHi,
    required this.bezel,
    required this.border,
    required this.borderDim,
    required this.edge,
    required this.text,
    required this.textDim,
    required this.textFaint,
    required this.teal,
    required this.tealDeep,
    required this.red,
    required this.amber,
    required this.pink,
    required this.onAccent,
    required this.screenText,
    required this.screenDim,
    required this.screenFaint,
  });

  final String id;
  final String name;
  final bool isLight;
  final Finish finish;
  final Color bg, panel, panelHi, bezel, border, borderDim, edge;
  final Color text, textDim, textFaint;

  /// Hlavni akcent (radio) a druhy akcent (audioknihy).
  final Color teal, tealDeep, red, amber, pink;

  /// Barva textu a ikon na akcentu (rozsvicene tlacitko).
  final Color onAccent;

  /// Texty uvnitr cerne "obrazovky" (ta zustava tmava ve vsech skinech).
  final Color screenText, screenDim, screenFaint;

  static const dark = RetroPalette(
    id: 'dark',
    name: 'Tmavý',
    isLight: false,
    bg: Color(0xFF0F0E0D),
    panel: Color(0xFF1A1817),
    panelHi: Color(0xFF242120),
    bezel: Color(0xFF050505),
    border: Color(0xFF4E4945),
    borderDim: Color(0xFF2E2B29),
    edge: Color(0xFF000000),
    text: Color(0xFFF1E8DC),
    textDim: Color(0xFF9A9188),
    textFaint: Color(0xFF5F5852),
    teal: Color(0xFF7ED6C8),
    tealDeep: Color(0xFF2F6E69),
    red: Color(0xFFFF4B3A),
    amber: Color(0xFFFFB347),
    pink: Color(0xFFE79A9A),
    onAccent: Color(0xFF0F0E0D),
    screenText: Color(0xFFF1E8DC),
    screenDim: Color(0xFF9A9188),
    screenFaint: Color(0xFF5F5852),
  );

  static const light = RetroPalette(
    id: 'light',
    name: 'Světlý',
    isLight: true,
    bg: Color(0xFFF1E9DF),
    panel: Color(0xFFFAF5EE),
    panelHi: Color(0xFFE7DDD0),
    bezel: Color(0xFF141312),
    border: Color(0xFF2A2623),
    borderDim: Color(0xFFCFC4B6),
    edge: Color(0xFF2A2623),
    text: Color(0xFF1C1A18),
    textDim: Color(0xFF6B635B),
    textFaint: Color(0xFFA89F95),
    teal: Color(0xFF9ED6D0),
    tealDeep: Color(0xFF3E8C84),
    red: Color(0xFFE0453A),
    amber: Color(0xFFF0A23C),
    pink: Color(0xFFE08A8A),
    onAccent: Color(0xFF141312),
    screenText: Color(0xFFF1E8DC),
    screenDim: Color(0xFF9A9188),
    screenFaint: Color(0xFF5F5852),
  );

  /// Oranzovo fialovy skin podle ikony.
  static const sunset = RetroPalette(
    id: 'sunset',
    name: 'Západ slunce',
    isLight: false,
    bg: Color(0xFF130A1C),
    panel: Color(0xFF221030),
    panelHi: Color(0xFF311843),
    bezel: Color(0xFF09040F),
    border: Color(0xFF6E3E86),
    borderDim: Color(0xFF3A2048),
    edge: Color(0xFF000000),
    text: Color(0xFFFFE8DE),
    textDim: Color(0xFFC9A0BE),
    textFaint: Color(0xFF7D5880),
    teal: Color(0xFFFF7A8A),
    tealDeep: Color(0xFF9A2F6E),
    red: Color(0xFFFF5340),
    amber: Color(0xFFFFA45C),
    pink: Color(0xFFD86CF0),
    onAccent: Color(0xFF1A0A20),
    screenText: Color(0xFFFFE8DE),
    screenDim: Color(0xFFC9A0BE),
    screenFaint: Color(0xFF7D5880),
  );

  /// Chrom z 90. let: stribrne lestene plochy, modry akcent.
  static const chrome = RetroPalette(
    id: 'chrome',
    name: 'Chrom',
    isLight: true,
    finish: Finish.chrome,
    bg: Color(0xFF8E959E),
    panel: Color(0xFFC9CED6),
    panelHi: Color(0xFFB3B9C2),
    bezel: Color(0xFF0B0C0E),
    border: Color(0xFF3B4048),
    borderDim: Color(0xFF7D848E),
    edge: Color(0xFF2A2E34),
    text: Color(0xFF14171B),
    textDim: Color(0xFF3E444C),
    textFaint: Color(0xFF6A717B),
    teal: Color(0xFF3D8BFF),
    tealDeep: Color(0xFF1F4F9E),
    red: Color(0xFFE5332A),
    amber: Color(0xFFFF9A2E),
    pink: Color(0xFFE97CA0),
    onAccent: Color(0xFFFFFFFF),
    screenText: Color(0xFFE9EEF5),
    screenDim: Color(0xFF9AA3AE),
    screenFaint: Color(0xFF5C646E),
  );

  /// Liquid Glass: pruhledne sklo nad rozmazanym obrazkem stanice.
  static const glass = RetroPalette(
    id: 'glass',
    name: 'Liquid Glass',
    isLight: false,
    finish: Finish.glass,
    bg: Color(0xFF0E1020),
    panel: Color(0xE61A1C30),
    panelHi: Color(0xF0262A44),
    bezel: Color(0x99050510),
    border: Color(0x59FFFFFF),
    borderDim: Color(0x26FFFFFF),
    edge: Color(0x00000000),
    text: Color(0xFFFFFFFF),
    textDim: Color(0xB3FFFFFF),
    textFaint: Color(0x66FFFFFF),
    teal: Color(0xFF8CE8FF),
    tealDeep: Color(0xFF2B6F85),
    red: Color(0xFFFF5A5F),
    amber: Color(0xFFFFC46B),
    pink: Color(0xFFFF9AD5),
    onAccent: Color(0xFFFFFFFF),
    screenText: Color(0xFFFFFFFF),
    screenDim: Color(0xB3FFFFFF),
    screenFaint: Color(0x66FFFFFF),
  );

  // ---------- retro skiny z 80. a 90. let ----------

  /// Miami 1984: synthwave, tyrkys a ruzova na fialove noci.
  static const miami = RetroPalette(
    id: 'miami',
    name: 'Miami 84',
    isLight: false,
    bg: Color(0xFF12062A),
    panel: Color(0xFF1E0B3D),
    panelHi: Color(0xFF2A1052),
    bezel: Color(0xFF07021A),
    border: Color(0xFF7A3FD0),
    borderDim: Color(0xFF3A1C66),
    edge: Color(0xFF000000),
    text: Color(0xFFFFE6F7),
    textDim: Color(0xFFC79BE0),
    textFaint: Color(0xFF7C58A0),
    teal: Color(0xFF2DE2E6),
    tealDeep: Color(0xFF136F7A),
    red: Color(0xFFFF3864),
    amber: Color(0xFFFFB000),
    pink: Color(0xFFFF6AD5),
    onAccent: Color(0xFF12062A),
    screenText: Color(0xFFFFE6F7),
    screenDim: Color(0xFFC79BE0),
    screenFaint: Color(0xFF7C58A0),
  );

  /// Vaporwave: pastelove 90. leta, mata a ruzova.
  static const vapor = RetroPalette(
    id: 'vapor',
    name: 'Vaporwave',
    isLight: false,
    bg: Color(0xFF1B1530),
    panel: Color(0xFF2A2148),
    panelHi: Color(0xFF362B5C),
    bezel: Color(0xFF0E0A1C),
    border: Color(0xFF8C7CD9),
    borderDim: Color(0xFF4A3F7A),
    edge: Color(0xFF000000),
    text: Color(0xFFFCEBFF),
    textDim: Color(0xFFC7B3F0),
    textFaint: Color(0xFF7D6CB0),
    teal: Color(0xFF7AF7E0),
    tealDeep: Color(0xFF2F8F80),
    red: Color(0xFFFF71CE),
    amber: Color(0xFFFFFB96),
    pink: Color(0xFFFF71CE),
    onAccent: Color(0xFF1B1530),
    screenText: Color(0xFFFCEBFF),
    screenDim: Color(0xFFC7B3F0),
    screenFaint: Color(0xFF7D6CB0),
  );

  /// Jantarovy monitor osmdesatkovych pocitacu.
  static const amberCrt = RetroPalette(
    id: 'amber',
    name: 'Jantarový terminál',
    isLight: false,
    bg: Color(0xFF0B0700),
    panel: Color(0xFF1A1203),
    panelHi: Color(0xFF241A06),
    bezel: Color(0xFF050300),
    border: Color(0xFF7A5410),
    borderDim: Color(0xFF3A2808),
    edge: Color(0xFF000000),
    text: Color(0xFFFFB000),
    textDim: Color(0xFFC28400),
    textFaint: Color(0xFF7A5300),
    teal: Color(0xFFFFB000),
    tealDeep: Color(0xFF7A5300),
    red: Color(0xFFFF5A1F),
    amber: Color(0xFFFFD36B),
    pink: Color(0xFFFF8A3D),
    onAccent: Color(0xFF0B0700),
    screenText: Color(0xFFFFB000),
    screenDim: Color(0xFFC28400),
    screenFaint: Color(0xFF7A5300),
  );

  /// Zeleny LCD jako na kapesni herni konzoli.
  static const gameboy = RetroPalette(
    id: 'gameboy',
    name: 'Kapesní konzole',
    isLight: true,
    bg: Color(0xFFC4CFA1),
    panel: Color(0xFFD5DEB2),
    panelHi: Color(0xFFB7C38E),
    bezel: Color(0xFF0F380F),
    border: Color(0xFF306230),
    borderDim: Color(0xFF9BAA74),
    edge: Color(0xFF0F380F),
    text: Color(0xFF0F380F),
    textDim: Color(0xFF306230),
    textFaint: Color(0xFF6F8550),
    teal: Color(0xFF8BAC0F),
    tealDeep: Color(0xFF306230),
    red: Color(0xFF8B1E3F),
    amber: Color(0xFF6B8A1E),
    pink: Color(0xFF4A6B2A),
    onAccent: Color(0xFF0F380F),
    screenText: Color(0xFF9BBC0F),
    screenDim: Color(0xFF6F8A20),
    screenFaint: Color(0xFF3F5A18),
  );

  /// Sedy pocitac z 90. let: sede panely, modra lista, tyrkysova plocha.
  static const win95 = RetroPalette(
    id: 'win95',
    name: 'Kancelář 95',
    isLight: true,
    bg: Color(0xFF008080),
    panel: Color(0xFFC0C0C0),
    panelHi: Color(0xFFDFDFDF),
    bezel: Color(0xFF000000),
    border: Color(0xFF404040),
    borderDim: Color(0xFF9A9A9A),
    edge: Color(0xFF000000),
    text: Color(0xFF000000),
    textDim: Color(0xFF3A3A3A),
    textFaint: Color(0xFF6E6E6E),
    teal: Color(0xFF000080),
    tealDeep: Color(0xFF00005A),
    red: Color(0xFFC00000),
    amber: Color(0xFF808000),
    pink: Color(0xFF800080),
    onAccent: Color(0xFFFFFFFF),
    screenText: Color(0xFFF1E8DC),
    screenDim: Color(0xFF9A9188),
    screenFaint: Color(0xFF5F5852),
  );

  /// Stribrny kazetak z osmdesatek s oranzovymi tlacitky.
  static const walkman = RetroPalette(
    id: 'walkman',
    name: 'Kazeťák',
    isLight: true,
    bg: Color(0xFFD8D6D0),
    panel: Color(0xFFE9E7E2),
    panelHi: Color(0xFFF4F3EF),
    bezel: Color(0xFF1D1C1A),
    border: Color(0xFF5A5650),
    borderDim: Color(0xFFBDB9B1),
    edge: Color(0xFF3A3733),
    text: Color(0xFF1D1C1A),
    textDim: Color(0xFF5E5A54),
    textFaint: Color(0xFF95918A),
    teal: Color(0xFFFF6A13),
    tealDeep: Color(0xFFB0440A),
    red: Color(0xFFD62828),
    amber: Color(0xFFF2A900),
    pink: Color(0xFF2B6CB0),
    onAccent: Color(0xFFFFFFFF),
    screenText: Color(0xFFF1E8DC),
    screenDim: Color(0xFF9A9188),
    screenFaint: Color(0xFF5F5852),
  );

  static const all = [dark, light, sunset, chrome, glass, miami, vapor, amberCrt, gameboy, win95, walkman];
}

/// Aktualni skin. Bud se ridi rezimem telefonu (svetly / tmavy), nebo je
/// nastaveny natrvalo. Pri zmene se cela aplikace prekresli.
class Skin {
  static final ValueNotifier<RetroPalette> current = ValueNotifier(RetroPalette.dark);

  /// Zmena nastaveni (i kdyz se aktualni barvy nezmeni), pro prekresleni vyberu.
  static final ValueNotifier<int> settings = ValueNotifier(0);

  /// True: podle rezimu telefonu. False: trvale `fixedId`.
  static bool followSystem = true;
  static String fixedId = RetroPalette.dark.id;

  /// Ktery skin se pouzije, kdyz je telefon ve svetlem / tmavem rezimu.
  static String lightId = RetroPalette.light.id;
  static String darkId = RetroPalette.dark.id;

  static RetroPalette byId(String id) =>
      RetroPalette.all.firstWhere((p) => p.id == id, orElse: () => RetroPalette.dark);

  static bool get systemIsDark =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('skinMode');
    final legacy = prefs.getString('skin'); // starsi verze mela jen jeden skin
    if (mode == null && legacy != null) {
      followSystem = false;
      fixedId = legacy;
    } else {
      followSystem = mode != 'fixed';
      fixedId = prefs.getString('skinFixed') ?? fixedId;
    }
    lightId = prefs.getString('skinLight') ?? lightId;
    darkId = prefs.getString('skinDark') ?? darkId;
    apply();
  }

  /// Spocita aktualni skin (vola se i pri zmene rezimu telefonu).
  static void apply() {
    final id = followSystem ? (systemIsDark ? darkId : lightId) : fixedId;
    final p = byId(id);
    if (current.value.id != p.id) current.value = p;
    settings.value++;
  }

  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('skinMode', followSystem ? 'system' : 'fixed');
    await prefs.setString('skinFixed', fixedId);
    await prefs.setString('skinLight', lightId);
    await prefs.setString('skinDark', darkId);
  }

  static Future<void> setFollowSystem(bool v) async {
    followSystem = v;
    // Pri prepnuti na trvaly rezim zustane to, co je zrovna videt.
    if (!v) fixedId = current.value.id;
    apply();
    await _save();
  }

  static Future<void> setFixed(RetroPalette p) async {
    fixedId = p.id;
    apply();
    await _save();
  }

  static Future<void> setForLight(RetroPalette p) async {
    lightId = p.id;
    apply();
    await _save();
  }

  static Future<void> setForDark(RetroPalette p) async {
    darkId = p.id;
    apply();
    await _save();
  }

  static SystemUiOverlayStyle get overlay =>
      current.value.isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light;
}

/// Barvy aktualniho skinu.
class RetroColors {
  static RetroPalette get _p => Skin.current.value;
  static Color get bg => _p.bg;
  static Color get panel => _p.panel;
  static Color get panelHi => _p.panelHi;
  static Color get bezel => _p.bezel;
  static Color get border => _p.border;
  static Color get borderDim => _p.borderDim;
  static Color get edge => _p.edge;
  static Color get text => _p.text;
  /// Pismo na plose v barve textu (vybrany radek): pozadi skinu, kdyz je
  /// dost kontrastni, jinak bila nebo cerna (Chrom, Kancelar 95).
  static Color get onText {
    final b = bg.computeLuminance();
    if (text.computeLuminance() > 0.4) return b < 0.2 ? bg : const Color(0xFF15131C);
    return b > 0.6 ? bg : const Color(0xFFFFFFFF);
  }

  static Color get textDim => _p.textDim;
  static Color get textFaint => _p.textFaint;
  static Color get teal => _p.teal;
  static Color get tealDeep => _p.tealDeep;
  static Color get red => _p.red;
  static Color get amber => _p.amber;
  static Color get pink => _p.pink;
  static Color get onAccent => _p.onAccent;
  static Color get screenText => _p.screenText;
  static Color get screenDim => _p.screenDim;
  static Color get screenFaint => _p.screenFaint;

  static Finish get finish => _p.finish;

  /// Pozadi policka uvnitr skupiny tlacitek (u chromu a skla prusvitne,
  /// at je videt povrch pod nim).
  static Color get cell => _p.finish == Finish.flat ? _p.panel : const Color(0x00000000);
  /// Vypln rozsviceneho policka (play, aktivni predvolba). U skla prusvitna.
  static Color lit(Color accent) =>
      _p.finish == Finish.glass ? accent.withValues(alpha: 0.42) : accent;

  static Color get cellPressed => switch (_p.finish) {
        Finish.flat => _p.panelHi,
        Finish.chrome => const Color(0x22000000),
        Finish.glass => const Color(0x1FFFFFFF),
      };
}

class RetroText {
  static const _pixel = 'Pixel';
  static const _term = 'Terminal';

  /// Tucny pixelovy nadpis (jako "Tuning in..").
  static TextStyle title(double size, {Color? color}) => TextStyle(
        fontFamily: _pixel,
        fontSize: size,
        height: 1.05,
        color: color ?? RetroColors.text,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation('wght', 700)],
      );

  static TextStyle pixel(double size, {Color? color, double weight = 500}) => TextStyle(
        fontFamily: _pixel,
        fontSize: size,
        color: color ?? RetroColors.text,
        fontVariations: [FontVariation('wght', weight)],
      );

  /// Monospace terminal (jako "Please hold").
  static TextStyle mono(double size, {Color? color, double spacing = 1.2}) => TextStyle(
        fontFamily: _term,
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.text,
        letterSpacing: spacing,
      );

  /// Uzke verzalky (logo, cisla predvoleb, dekorativni napisy).
  static TextStyle condensed(double size, {Color? color, double spacing = 1.5}) => TextStyle(
        fontFamily: 'Condensed',
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.text,
        letterSpacing: spacing,
      );

  /// Drobne pixelove stitky, jen ASCII text (font nema diakritiku).
  static TextStyle tiny(double size, {Color? color}) => TextStyle(
        fontFamily: 'Tiny',
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.text,
      );

  /// Tucne bezpatkove pismo jako na samolepkach z 90. let (DIGITAL, STEREO).
  static TextStyle sticker(double size, {Color? color, FontWeight weight = FontWeight.w700, double spacing = 0.4}) =>
      TextStyle(
        fontFamily: 'Sticker',
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.text,
        letterSpacing: spacing,
        fontWeight: weight,
      );

  /// Velmi tucne pismo pro chromovy nadpis displeje.
  static TextStyle heavy(double size, {Color? color, double spacing = 1.2}) => TextStyle(
        fontFamily: 'Heavy',
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.text,
        letterSpacing: spacing,
      );

  static TextStyle script(double size, {Color? color}) => TextStyle(
        fontFamily: 'Script',
        fontSize: size,
        height: 1.0,
        color: color ?? RetroColors.teal,
      );
}

ThemeData buildRetroTheme() {
  final p = Skin.current.value;
  final base = p.isLight ? ThemeData.light(useMaterial3: true) : ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: p.teal,
      secondary: p.teal,
      surface: p.panel,
      error: p.red,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Terminal',
      bodyColor: p.text,
      displayColor: p.text,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dialogTheme: DialogThemeData(
      backgroundColor: p.panel,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.border, width: 2),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.text,
      contentTextStyle: RetroText.mono(20, color: RetroColors.onText),
      behavior: SnackBarBehavior.floating,
      // V sirokem okne jen kratka cedulka, ne pruh pres cely pult.
      width: Plat.desktop ? 400 : null,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.teal,
      selectionColor: p.tealDeep,
      selectionHandleColor: p.teal,
    ),
  );
}
