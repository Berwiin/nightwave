import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/l10n.dart';
import '../theme.dart';
import 'visualizer.dart' show VisLevels;

/// Psychedelicka vizualizace jako ve starem Windows Media Playeru
/// (Ambience, Battery, Alchemy, Plenoptic, Bars and Waves) a ve Winampu (Geiss).
/// Vse reaguje na hudbu: na uderu basu obraz kopne, zableskne se a posune barvy.
/// Funguje jako "zpetna vazba": kazdy snimek se predchozi obraz trochu
/// zvetsi, otoci, ztmavi a posune v barve, a pres nej se nakresli nove tvary
/// podle hudby. Tim vznikaji typicke barevne viry, tunely a stopy.
class WmpVisual extends StatefulWidget {
  const WmpVisual({
    super.key,
    required this.preset,
    this.onNext,
    this.random = true,
    this.interval = 25,
    this.style = 0,
    this.showName = true,
    this.interactive = true,
    this.preview = false,
    this.stack = 0,
  });

  /// Skladani efektu na sebe: 0 ne, 1 obcas jedna vrstva navic,
  /// 2 casto jedna az dve vrstvy, ktere se samy stridaji.
  final int stack;

  /// Maly nahled (v nastaveni): mensi rozliseni a mene snimku, at jich muze
  /// bezet hodne naraz.
  final bool preview;

  final int preset;

  /// Klepnuti prepne na dalsi efekt (dostane jeho cislo, at se ulozi).
  final ValueChanged<int>? onNext;

  /// Jako original: efekty se samy nahodne stridaji a obcas i michaji dva naraz.
  final bool random;

  /// Prumerna doba jednoho efektu v sekundach.
  final double interval;

  /// Ze kterych efektu se nahodne vybira: 0 vsechny, 1 jen Windows, 2 jen Geiss.
  final int style;

  /// Kratce ukazat nazev efektu pri zmene.
  final bool showName;

  /// False = jen nahled (v nastaveni): bez klepnuti.
  final bool interactive;

  static const presetNames = [
    'Vír',
    'Kaleidoskop',
    'Tunel',
    'Plazma',
    'Hvězdy',
    'Geiss kruh',
    'Geiss vlny',
    'Geiss paprsky',
    'Spirála',
    'Ohňostroj',
    'Vlnky',
    'Spektrum',
    'Květ',
    'Laser',
  ];
  static int get presetCount => presetNames.length;

  /// Efekty z Winampu (Geiss), ostatni jsou ve stylu Windows Media Playeru.
  /// Cisla zustavaji stejna, aby sedely ulozene volby.
  static const geissPresets = {5, 6, 7};
  static bool isGeiss(int preset) => geissPresets.contains(preset % presetCount);

  @override
  State<WmpVisual> createState() => _WmpVisualState();
}

class _Params {
  const _Params(this.zoom, this.rot, this.fade, this.hueStep, this.blur, [this.bg = const Color(0xFF000000)]);
  final double zoom;
  final double rot;
  final double fade;
  final double hueStep;
  final double blur;

  /// Barva, ke ktere stary obraz tmavne (u Geisse podle palety, jinak cerna).
  final Color bg;

  static _Params lerp(_Params a, _Params b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return _Params(
      l(a.zoom, b.zoom),
      l(a.rot, b.rot),
      l(a.fade, b.fade),
      l(a.hueStep, b.hueStep),
      l(a.blur, b.blur),
      Color.lerp(a.bg, b.bg, t)!,
    );
  }
}

/// Jeden efekt ve vrstveni: plynule se objevuje a mizi.
class _Layer {
  _Layer(this.preset, this.weight);
  final int preset;

  /// Cilova sila: 1 hlavni efekt, asi 0,5 az 0,75 vrstva navrch, 0 = odchazi.
  double weight;

  /// Aktualni sila (plynule se blizi k [weight]).
  double alpha = 0;
}

/// Jiskra ohnostroje (souradnice a rychlost v nasobcich polomeru).
class _Spark {
  _Spark(this.x, this.y, this.vx, this.vy, this.hue);
  double x;
  double y;
  double vx;
  double vy;
  final double hue;
  double life = 1;
}

/// Vlnka, ktera se na uderu rozbehne ze stredu.
class _Ring {
  _Ring(this.hue, this.seed);
  final double hue;
  final double seed;
  double age = 0;
}

/// Barevna paleta Geisse: pozadi, barva car a nejsvetlejsi odlesk.
class _Pal {
  const _Pal(this.bg, this.ink, this.hi);
  final Color bg;
  final Color ink;
  final Color hi;
}

class _WmpVisualState extends State<WmpVisual> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _repaint = ValueNotifier<int>(0);
  ui.Image? _frame;
  Duration _last = Duration.zero;
  Size _size = Size.zero;

  double _t = 0;
  double _hue = 0;
  double _level = 0;
  double _bass = 0;
  double _prevBass = 0;
  double _beat = 0;

  // Detekce uderu: prumerny bas, cas posledniho uderu a jeho sila.
  double _avgBass = 0;
  double _lastBeat = -1;
  double _hit = 0.5;
  double _spin = 0;
  final _sparks = <_Spark>[];
  final _rings = <_Ring>[];
  int _petals = 5;
  final _bands = Float64List(16);
  final _rnd = Random();

  String? _label;
  Timer? _labelTimer;

  /// Hraje pisnicka bez rozboru zvuku: efekt na ni zatim nemuze reagovat.
  bool _waiting = false;

  // Hlavni efekt a vsechny prave videt efekty (hlavni, vrstvy navrch
  // a ty, ktere zrovna plynule mizi). Kazdy ma vlastni silu.
  int _cur = 0;
  final _stack = <_Layer>[];
  double _nextSwitch = 0;
  double _nextLayer = 0;
  double _alpha = 1;

  // Geiss ma vzdy jen par barev (tmave pozadi az svetle cary). Paleta se
  // obcas sama plynule vymeni za jinou, jako v originale.
  static const _pals = <_Pal>[
    _Pal(Color(0xFF02140A), Color(0xFF2EE87A), Color(0xFFC8FFDC)), // zeleny fosfor
    _Pal(Color(0xFF1C0A24), Color(0xFFB8F5D8), Color(0xFFFFFFFF)), // fialova a mata
    _Pal(Color(0xFFDCF3E6), Color(0xFF3A1244), Color(0xFF0A0410)), // svetla mata
    _Pal(Color(0xFF000A18), Color(0xFF59C8FF), Color(0xFFE0F6FF)), // modry led
    _Pal(Color(0xFF160600), Color(0xFFFF9A2E), Color(0xFFFFE9C2)), // jantar
    _Pal(Color(0xFF14001C), Color(0xFFFF4FC8), Color(0xFFFFD6F4)), // ruzova
  ];
  int _palA = 0;
  int _palB = 0;
  double _palMix = 1;
  double _nextPal = 0;

  // Geiss kresli skutecny prubeh zvuku. Tady je jen sila pasem, tak se z nich
  // sklada podobna krivka: kazde pasmo prida vlnu jine hustoty, ktera se posouva.
  static const _waveFreq = [1.0, 2.0, 3.0, 5.0, 8.0, 13.0, 21.0, 34.0];
  static const _waveSmooth = [1.0, 1.0, 0.9, 0.8, 0.6, 0.45, 0.3, 0.2];
  static const _waveSpiky = [0.3, 0.3, 0.4, 0.5, 0.7, 0.9, 1.0, 1.0];
  final _wavePhase = Float64List(8);

  static int get _count => WmpVisual.presetCount;

  @override
  void initState() {
    super.initState();
    _cur = widget.preset % _count;
    _stack.add(_Layer(_cur, 1)..alpha = 1);
    _addExtras(_wantedExtras());
    _nextSwitch = _interval();
    _nextLayer = _layerInterval();
    _palA = _rnd.nextInt(_pals.length);
    _palB = _palA;
    _nextPal = 10 + _rnd.nextDouble() * 10;
    _ticker = createTicker(_tick)..start();
    _showLabel(rebuild: false);
  }

  @override
  void didUpdateWidget(covariant WmpVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.preset % _count;
    if (oldWidget.preset != widget.preset && p != _cur) _switchTo(p, rebuild: false);
    // Novy styl uz prave hrajici efekt nepouziva: prepnout co nejdriv.
    if (oldWidget.style != widget.style && widget.random && !_pool.contains(_cur)) _nextSwitch = _t;
    if (oldWidget.stack != widget.stack) {
      if (widget.stack == 0) {
        for (final l in _extras) {
          l.weight = 0;
        }
      } else {
        _nextLayer = _t + 1;
      }
    }
  }

  double _interval() => _t + widget.interval * (0.6 + _rnd.nextDouble() * 0.8);

  /// Efekty, ze kterych se nahodne vybira (podle nastaveneho stylu).
  List<int> get _pool => [
        for (var i = 0; i < _count; i++)
          if (widget.style == 0 || (widget.style == 2) == WmpVisual.isGeiss(i)) i,
      ];

  double _layerInterval() => _t + (widget.stack >= 2 ? 7 + _rnd.nextDouble() * 5 : 14 + _rnd.nextDouble() * 8);

  /// Vrstvy navrch hlavniho efektu, ktere jsou (nebo se stavaji) videt.
  List<_Layer> get _extras => [
        for (final l in _stack)
          if (l.preset != _cur && l.weight > 0) l,
      ];

  /// Kolik vrstev polozit na novy hlavni efekt (podle nastaveni skladani).
  int _wantedExtras() {
    if (widget.stack <= 0) return 0;
    final x = _rnd.nextDouble();
    if (widget.stack == 1) return x < 0.4 ? 1 : 0;
    return x < 0.2 ? 0 : (x < 0.7 ? 1 : 2);
  }

  /// Efekty, ktere jdou polozit na hlavni: stejny druh (Windows na Windows,
  /// Geiss na Geisse) a jeste nejsou videt.
  List<int> _mates() {
    final used = {
      for (final l in _stack)
        if (l.weight > 0) l.preset,
    };
    final source = widget.random ? _pool : [for (var i = 0; i < _count; i++) i];
    return [
      for (final i in source)
        if (!used.contains(i) && WmpVisual.isGeiss(i) == WmpVisual.isGeiss(_cur)) i,
    ];
  }

  /// Nastavi cilovou silu efektu (kdyz uz je ve vrstvach, jen se zesili).
  void _show(int preset, double weight) {
    for (final l in _stack) {
      if (l.preset == preset) {
        l.weight = weight;
        return;
      }
    }
    _stack.add(_Layer(preset, weight));
  }

  /// Polozi navrch [n] nahodnych vrstev. Pri trech efektech jsou vrstvy
  /// slabsi, at obraz neprezari do bila.
  void _addExtras(int n) {
    for (var k = 0; k < n; k++) {
      final mates = _mates();
      if (mates.isEmpty) return;
      final crowded = _extras.isNotEmpty || n > 1;
      _show(mates[_rnd.nextInt(mates.length)], (crowded ? 0.5 : 0.6) + 0.15 * _rnd.nextDouble());
    }
  }

  /// Vrstvy se meni samy: jedna pribude, odejde, nebo se vymeni za jinou.
  void _evolveLayers() {
    final extras = _extras;
    final maxExtras = widget.stack >= 2 ? 2 : 1;
    final roll = _rnd.nextDouble();
    if (extras.isNotEmpty && (extras.length >= maxExtras || roll < 0.35)) {
      extras[_rnd.nextInt(extras.length)].weight = 0;
      if (roll > 0.15) _addExtras(1);
    } else {
      _addExtras(1);
    }
    _showLabel();
  }

  void _switchTo(int preset, {bool rebuild = true}) {
    _cur = preset;
    for (final l in _stack) {
      l.weight = 0;
    }
    _show(preset, 1);
    _addExtras(_wantedExtras());
    _nextSwitch = _interval();
    _nextLayer = _layerInterval();
    _showLabel(rebuild: rebuild);
  }

  void _next() {
    final next = (_cur + 1) % _count;
    _switchTo(next);
    widget.onNext?.call(next);
  }

  /// Kratce ukaze nazev efektu (pri rebuild false build nasleduje sam).
  void _showLabel({bool rebuild = true}) {
    _labelTimer?.cancel();
    if (!widget.showName || !widget.interactive) {
      _label = null;
      return;
    }
    final name = [
      tr(WmpVisual.presetNames[_cur]),
      for (final l in _extras) tr(WmpVisual.presetNames[l.preset]),
    ].join(' + ');
    if (rebuild) {
      setState(() => _label = name);
    } else {
      _label = name;
    }
    _labelTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _label = null);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _labelTimer?.cancel();
    _frame?.dispose();
    _repaint.dispose();
    super.dispose();
  }

  /// Aktualni barva Geissovy palety (behem vymeny smichana ze dvou).
  Color _pal(Color Function(_Pal p) pick) => Color.lerp(pick(_pals[_palA]), pick(_pals[_palB]), _palMix)!;

  _Params _paramsOf(int preset) {
    final bg = _pal((p) => p.bg);
    final base = switch (preset % WmpVisual.presetCount) {
      0 => _Params(1.022, 0.010 + 0.035 * _bass, 0.955, 2.0, 0.7), // Vir
      1 => _Params(0.972, -0.009 - 0.02 * _beat, 0.93, 3.0, 0.0), // Kaleidoskop
      2 => _Params(1.05 + 0.04 * _beat, 0.005, 0.90, 1.5, 0.0), // Tunel
      3 => _Params(1.004, 0.002, 0.90, 4.0, 2.2), // Plazma
      4 => _Params(1.035 + 0.05 * _level, 0.0, 0.88, 1.0, 0.0), // Hvezdy
      5 => _Params(1.045 + 0.03 * _beat, 0.006 + 0.008 * sin(_t * 0.21), 0.93, 0.0, 0.0, bg), // Geiss kruh
      6 => _Params(1.035 + 0.015 * _level, -0.006 + 0.012 * sin(_t * 0.13), 0.93, 0.0, 0.0, bg), // Geiss vlny
      7 => _Params(1.075 + 0.03 * _bass, 0.012 * sin(_t * 0.17), 0.945, 0.0, 0.0, bg), // Geiss paprsky
      8 => _Params(1.012, 0.03 + 0.05 * _bass, 0.93, 2.5, 0.4), // Spirala
      9 => _Params(0.995, 0.0, 0.92, 1.0, 0.3), // Ohnostroj
      10 => _Params(1.0, 0.004, 0.90, 3.0, 0.5), // Vlnky
      11 => _Params(1.028, 0.0, 0.90, 2.0, 0.0), // Spektrum
      12 => _Params(0.985, 0.015 + 0.02 * _bass, 0.93, 2.0, 0.3), // Kvet
      _ => _Params(1.008, 0.003, 0.86, 1.5, 0.0), // Laser
    };
    if (WmpVisual.isGeiss(preset)) return base;
    // Na uderu obraz "kopne" dopredu.
    return _Params(base.zoom + 0.022 * _beat, base.rot, base.fade, base.hueStep, base.blur, base.bg);
  }

  /// Pouziva se prave efekt [p] (i v prechodu nebo primichany)?
  bool _uses(int p) => _stack.any((l) => l.preset == p && (l.alpha > 0 || l.weight > 0));

  /// Uder basu: posun barev, ohnostroj, vlnka, jiny pocet okvetnich listku.
  /// [soft]: jen tichy impulz, kdyz dlouho zadny uder neprisel.
  void _onBeat({bool soft = false}) {
    if (!soft) _hue = (_hue + 25 + 35 * _hit) % 360;
    if (_uses(9)) {
      final cx = (_rnd.nextDouble() - 0.5) * 1.2;
      final cy = (_rnd.nextDouble() - 0.5) * 0.9;
      final hue = _rnd.nextDouble() * 360;
      final n = (24 + 40 * _hit).round();
      for (var i = 0; i < n; i++) {
        final a = _rnd.nextDouble() * 2 * pi;
        final sp = 0.35 + _rnd.nextDouble() * 1.1;
        _sparks.add(_Spark(cx, cy, cos(a) * sp, sin(a) * sp, hue + _rnd.nextDouble() * 40));
      }
      if (_sparks.length > 220) _sparks.removeRange(0, _sparks.length - 220);
    }
    if (_uses(10)) _rings.add(_Ring(_hue, _rnd.nextDouble() * 10));
    if (_uses(12) && _hit > 0.7) _petals = 3 + _rnd.nextInt(6);
  }

  void _tick(Duration elapsed) {
    if (_size.isEmpty) return;
    // Nahledy v nastaveni jen asi 15 snimku za sekundu (je jich tam hodne).
    final frame = Duration(milliseconds: widget.preview ? 66 : 33);
    if (_last != Duration.zero && elapsed - _last < frame) return;
    final dt = _last == Duration.zero ? 1 / 30 : min(0.1, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    _t += dt;

    // Hudba z hlavniho vizualizeru. Kdyz nic nehraje, efekt jen pomalu dycha.
    final live = VisLevels.fresh && max(VisLevels.cur[0], VisLevels.cur[1]) > 0.03;
    final waiting = VisLevels.fresh && VisLevels.waiting && widget.interactive;
    if (waiting != _waiting) setState(() => _waiting = waiting);
    for (var b = 0; b < 16; b++) {
      _bands[b] = live ? VisLevels.cur[2 + b] : 0;
    }
    final idle = 0.16 + 0.06 * sin(_t * 0.8);
    _level = max(live ? max(VisLevels.cur[0], VisLevels.cur[1]) : 0.0, idle);
    final bass = live ? (_bands[0] + _bands[1] + _bands[2]) / 3 : idle * 0.8;
    // Uder: bas vyrazne nad svym prumerem (nebo prudky skok), nejvys 5x za sekundu.
    _avgBass += (bass - _avgBass) * min(1.0, dt * 1.5);
    final rise = bass - _prevBass;
    if (((bass > _avgBass * 1.18 + 0.03 && rise > 0.012) || rise > 0.08) && _t - _lastBeat > 0.2) {
      _beat = 1;
      _hit = ((bass - _avgBass) * 4).clamp(0.4, 1.0);
      _lastBeat = _t;
      _onBeat();
    } else if (_t - _lastBeat > 1.6) {
      // Dlouho bez uderu (ticha hudba, nic nehraje): aspon jemny impulz.
      _hit = 0.4;
      _lastBeat = _t;
      _onBeat(soft: true);
    }
    _beat = max(0.0, _beat - dt * 3.5);
    _prevBass = bass;
    _bass = bass;
    if (!live) {
      for (var b = 0; b < 16; b++) {
        _bands[b] = idle * (0.6 + 0.4 * sin(_t * 1.3 + b * 0.7));
      }
    }
    _hue = (_hue + dt * (20 + 70 * _level)) % 360;
    _spin += dt * (0.4 + 1.2 * _level);

    // Jiskry leti a padaji, vlnky se rozbihaji.
    for (final sp in _sparks) {
      sp.vx *= 0.97;
      sp.vy = sp.vy * 0.97 + 0.4 * dt;
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.life -= dt * 0.9;
    }
    _sparks.removeWhere((sp) => sp.life <= 0);
    for (final ring in _rings) {
      ring.age += dt;
    }
    _rings.removeWhere((ring) => ring.age >= 2.5);

    // Krivka zvuku pro Geisse se neustale posouva, rychleji pri hlasite hudbe.
    for (var k = 0; k < 8; k++) {
      _wavePhase[k] += dt * (2.5 + k * 3.1) * (k.isEven ? 1 : -1) * (0.6 + _level);
    }

    // Geiss: obcas se plynule vymeni barevna paleta.
    _palMix = min(1.0, _palMix + dt / 3);
    if (_t > _nextPal && _palMix >= 1) {
      _palA = _palB;
      var n = _rnd.nextInt(_pals.length);
      if (n == _palB) n = (n + 1) % _pals.length;
      _palB = n;
      _palMix = 0;
      _nextPal = _t + 14 + _rnd.nextDouble() * 12;
    }

    // Plynule prolinani: kazda vrstva se pomalu blizi ke sve sile,
    // a co uz zmizelo, se zahodi.
    for (final l in _stack) {
      if (l.alpha < l.weight) {
        l.alpha = min(l.weight, l.alpha + dt / 2.5);
      } else if (l.alpha > l.weight) {
        l.alpha = max(l.weight, l.alpha - dt / 2.0);
      }
    }
    _stack.removeWhere((l) => l.weight <= 0 && l.alpha <= 0);

    // Nahodne stridani jako v originale: hlavni efekt se vymeni na uderu
    // basu a dostane nove vrstvy.
    if (widget.random && _t > _nextSwitch && (_beat > 0.6 || _t > _nextSwitch + 5)) {
      final others = [
        for (final i in _pool)
          if (i != _cur) i,
      ];
      if (others.isEmpty) {
        _nextSwitch = _interval();
      } else {
        _switchTo(others[_rnd.nextInt(others.length)]);
      }
    }
    // Mezi tim se vrstvy na sobe samy meni (ne tesne pred vymenou hlavniho).
    if (widget.stack > 0 && _t > _nextLayer && (!widget.random || _t < _nextSwitch - 3)) {
      _evolveLayers();
      _nextLayer = _layerInterval();
    }
    _render();
    _repaint.value++;
  }

  double _bandAt(double x) {
    final pos = x.clamp(0.0, 1.0) * 15;
    final i = pos.floor();
    final f = pos - i;
    final a = _bands[i];
    final b = i < 15 ? _bands[i + 1] : a;
    return a + (b - a) * f;
  }

  Color _col(double hueOffset, {double s = 0.85, double v = 1, double a = 1}) =>
      HSVColor.fromAHSV((a * _alpha).clamp(0.0, 1.0), (_hue + hueOffset) % 360, s, v).toColor();

  /// Barevny posun a ztmaveni predchoziho snimku (barvy se pomalu "toci").
  /// Obraz tmavne k barve [bg] (u Windows efektu cerna).
  static List<double> _fadeHue(double fade, double degrees, Color bg) {
    final th = degrees * pi / 180;
    final c = cos(th);
    final s = sin(th);
    const lr = 0.213, lg = 0.715, lb = 0.072;
    final m = <double>[
      lr + c * (1 - lr) + s * (-lr), lg + c * (-lg) + s * (-lg), lb + c * (-lb) + s * (1 - lb), 0, 0,
      lr + c * (-lr) + s * 0.143, lg + c * (1 - lg) + s * 0.140, lb + c * (-lb) + s * (-0.283), 0, 0,
      lr + c * (-lr) + s * (-(1 - lr)), lg + c * (-lg) + s * lg, lb + c * (1 - lb) + s * lb, 0, 0,
      0, 0, 0, 1, 0,
    ];
    for (var i = 0; i < 15; i++) {
      if (i % 5 < 3) m[i] *= fade;
    }
    // Posun barvy (v rozsahu 0 az 255): co zmizi, nahradi barva pozadi.
    m[4] = (1 - fade) * bg.r * 255;
    m[9] = (1 - fade) * bg.g * 255;
    m[14] = (1 - fade) * bg.b * 255;
    return m;
  }

  void _render() {
    // Kresli se v mensim rozliseni (rychlost), na displeji se roztahne.
    final w = min(widget.preview ? 160.0 : 320.0, _size.width).roundToDouble();
    final h = (w * _size.height / _size.width).roundToDouble();
    if (w < 8 || h < 8) return;
    final rect = Rect.fromLTWH(0, 0, w, h);

    // Spolecny pohyb obrazu (zoom, otaceni, mizeni): vazeny prumer vsech
    // videt efektu, takze se slozene efekty navzajem tahnou a stacej.
    var total = 0.0;
    var p = _paramsOf(_cur);
    for (final l in _stack) {
      if (l.alpha <= 0.001) continue;
      total += l.alpha;
      p = total == l.alpha ? _paramsOf(l.preset) : _Params.lerp(p, _paramsOf(l.preset), l.alpha / total);
    }

    final rec = ui.PictureRecorder();
    final c = Canvas(rec, rect);
    c.drawRect(rect, Paint()..color = p.bg);
    final prev = _frame;
    if (prev != null) {
      c.save();
      c.translate(w / 2, h / 2);
      c.rotate(p.rot);
      c.scale(p.zoom);
      c.translate(-w / 2, -h / 2);
      final paint = Paint()
        ..colorFilter = ColorFilter.matrix(_fadeHue(p.fade, p.hueStep, p.bg))
        ..filterQuality = FilterQuality.low;
      if (p.blur > 0) paint.imageFilter = ui.ImageFilter.blur(sigmaX: p.blur, sigmaY: p.blur);
      c.drawImageRect(prev, Rect.fromLTWH(0, 0, prev.width.toDouble(), prev.height.toDouble()), rect, paint);
      c.restore();
    }

    final center = Offset(w / 2, h / 2);
    final r = min(w, h) * 0.42;
    void draw(int preset, double alpha) {
      if (alpha <= 0.01) return;
      _alpha = alpha;
      switch (preset % WmpVisual.presetCount) {
        case 0:
          _swirl(c, center, r);
        case 1:
          _kaleido(c, center, r);
        case 2:
          _tunnel(c, center, r);
        case 3:
          _plasma(c, center, r, w, h);
        case 4:
          _stars(c, center, r, w, h);
        case 5:
          _geissRing(c, center, r);
        case 6:
          _geissLines(c, center, r, w, h);
        case 7:
          _geissRays(c, center, r);
        case 8:
          _spiral(c, center, r);
        case 9:
          _fireworks(c, center, r);
        case 10:
          _ripples(c, center, r);
        case 11:
          _spectrum(c, center, w, h);
        case 12:
          _flower(c, center, r);
        default:
          _laser(c, center, r, w, h);
      }
    }

    var classic = 0.0;
    for (final l in _stack) {
      draw(l.preset, l.alpha);
      if (!WmpVisual.isGeiss(l.preset)) classic = max(classic, l.alpha);
    }
    // Zablesk na uderu jen jednou, i kdyz je efektu vic na sobe.
    if (classic > 0.01) {
      _alpha = classic;
      _beatGlow(c, center, r);
    }
    _alpha = 1;

    final pic = rec.endRecording();
    final img = pic.toImageSync(w.toInt(), h.toInt());
    pic.dispose();
    _frame?.dispose();
    _frame = img;
  }

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = color
    ..blendMode = BlendMode.plus;

  // Ambience: dva protichudne se tocici prstence podle spektra.
  void _swirl(Canvas c, Offset o, double r) {
    for (var ring = 0; ring < 2; ring++) {
      final path = Path();
      const n = 96;
      final dir = ring == 0 ? 1 : -1;
      final scale = ring == 0 ? 1.0 : 0.6;
      for (var i = 0; i <= n; i++) {
        final x = i / n;
        final a = x * 2 * pi + _t * 0.7 * dir;
        final v = _bandAt(1 - (2 * x - 1).abs());
        final rr = r * scale * (0.3 + 0.95 * v) * (1 + 0.3 * _beat);
        final pt = o + Offset(cos(a), sin(a)) * rr;
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      c.drawPath(path, _stroke(_col(ring * 140.0, a: 0.9), 1.6 + 2.4 * _level));
    }
    if (_beat > 0.1) {
      c.drawCircle(
        o,
        r * 0.22 * _beat,
        Paint()
          ..color = _col(60, a: 0.6 * _beat)
          ..blendMode = BlendMode.plus
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  // Battery: sestinasobne zrcadlene tvary jako v kaleidoskopu.
  void _kaleido(Canvas c, Offset o, double r) {
    const sym = 6;
    for (var k = 0; k < sym; k++) {
      final base = k * 2 * pi / sym + _t * 0.35;
      for (final mirror in const [1.0, -1.0]) {
        final path = Path();
        for (var j = 0; j < 16; j++) {
          final d = r * (0.12 + j / 15 * 0.95);
          final off = (_bands[j] - 0.25) * 0.9 * mirror;
          final a = base + off;
          final pt = o + Offset(cos(a), sin(a)) * d;
          if (j == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        c.drawPath(path, _stroke(_col(k * 20.0 + (mirror > 0 ? 0 : 180), a: 0.85), 1.2 + 2.0 * _level));
      }
      // Svitici tecka na konci kazdeho paprsku.
      final tip = o + Offset(cos(base), sin(base)) * r * (0.5 + 0.5 * _level);
      c.drawCircle(
        tip,
        2 + 10 * _bass,
        Paint()
          ..color = _col(200, a: 0.8)
          ..blendMode = BlendMode.plus,
      );
    }
  }

  // Alchemy: paprsky ze stredu, delka podle pasem, pri uderu kruh.
  void _tunnel(Canvas c, Offset o, double r) {
    const n = 36;
    for (var i = 0; i < n; i++) {
      final x = i / n;
      final a = x * 2 * pi + _t * 0.25;
      final v = _bandAt(1 - (2 * x - 1).abs());
      final len = r * (0.15 + 1.1 * v);
      c.drawLine(
        o + Offset(cos(a), sin(a)) * r * 0.06,
        o + Offset(cos(a), sin(a)) * len,
        _stroke(_col(x * 360, a: 0.75), 1.4),
      );
    }
    if (_beat > 0.05) {
      c.drawCircle(o, r * (0.25 + (1 - _beat) * 0.6), _stroke(_col(90, a: _beat), 2 + 4 * _hit));
    }
  }

  // Plenoptic: velke rozmazane barevne skvrny, ktere se vlni a pulzuji.
  void _plasma(Canvas c, Offset o, double r, double w, double h) {
    for (var k = 0; k < 5; k++) {
      final pos = o +
          Offset(
            cos(_t * (0.3 + k * 0.17) + k) * w * 0.3,
            sin(_t * (0.41 + k * 0.13) + k * 2) * h * 0.3,
          );
      final band = _bands[min(15, k * 3)];
      final rad = r * (0.14 + 0.7 * band);
      c.drawCircle(
        pos,
        rad,
        Paint()
          ..color = _col(k * 72.0, a: 0.08 + 0.17 * band)
          ..blendMode = BlendMode.plus
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.6),
      );
    }
  }

  // Hvezdy: letici hvezdne pole, rychlost a jas podle hudby.
  void _stars(Canvas c, Offset o, double r, double w, double h) {
    final count = (4 + _level * 30 + _beat * 60).round();
    for (var i = 0; i < count; i++) {
      final a = _rnd.nextDouble() * 2 * pi;
      final d = r * (0.05 + _rnd.nextDouble() * 0.25);
      final pt = o + Offset(cos(a), sin(a)) * d;
      c.drawCircle(
        pt,
        0.8 + _rnd.nextDouble() * 1.6,
        Paint()
          ..color = _col(_rnd.nextDouble() * 120, s: 0.5, a: 0.9)
          ..blendMode = BlendMode.plus,
      );
    }
  }

  /// Zablesk na uderu basu (u vsech efektu ve stylu Windows).
  void _beatGlow(Canvas c, Offset o, double r) {
    if (_beat < 0.05) return;
    final rad = r * (0.3 + 0.5 * _hit * _beat);
    c.drawCircle(
      o,
      rad,
      Paint()
        ..color = _col(0, a: 0.18 * _beat)
        ..blendMode = BlendMode.plus
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.5),
    );
  }

  // Spirala: tri ramena tecek, velikost a jas podle pasem, s hudbou se toci rychleji.
  void _spiral(Canvas c, Offset o, double r) {
    for (var arm = 0; arm < 3; arm++) {
      for (var i = 0; i < 28; i++) {
        final x = i / 27;
        final a = _spin + arm * 2 * pi / 3 + x * 3 * pi;
        final v = _bandAt(x);
        c.drawCircle(
          o + Offset(cos(a), sin(a)) * (r * (0.06 + 0.95 * x)),
          0.8 + 4.5 * v,
          Paint()
            ..color = _col(x * 140 + arm * 30, a: 0.35 + 0.65 * v)
            ..blendMode = BlendMode.plus,
        );
      }
    }
  }

  // Ohnostroj: na kazdem uderu vybuchne raketa jisker.
  void _fireworks(Canvas c, Offset o, double r) {
    for (final sp in _sparks) {
      c.drawCircle(
        o + Offset(sp.x, sp.y) * r,
        0.8 + 1.6 * sp.life,
        Paint()
          ..color = HSVColor.fromAHSV((min(1.0, sp.life * 1.3) * _alpha).clamp(0.0, 1.0), sp.hue % 360, 0.7, 1)
              .toColor()
          ..blendMode = BlendMode.plus,
      );
    }
  }

  // Vlnky: kazdy uder posle ze stredu vlnici se kruh.
  void _ripples(Canvas c, Offset o, double r) {
    for (final ring in _rings) {
      final k = ring.age / 2.5;
      final base = r * (0.08 + ring.age * 0.75);
      final path = Path();
      for (var i = 0; i <= 96; i++) {
        final x = i / 96;
        final a = x * 2 * pi;
        final wob = sin(a * 6 + ring.seed + _t * 2) * _bandAt((2 * x - 1).abs()) * r * 0.12 * (1 - k);
        final pt = o + Offset(cos(a), sin(a)) * (base + wob);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      final color = HSVColor.fromAHSV(((1 - k) * _alpha).clamp(0.0, 1.0), ring.hue % 360, 0.85, 1).toColor();
      c.drawPath(path, _stroke(color, 1.2 + 2.5 * (1 - k)));
    }
    c.drawCircle(
      o,
      r * (0.05 + 0.12 * _bass),
      Paint()
        ..color = _col(180, s: 0.5, a: 0.6)
        ..blendMode = BlendMode.plus,
    );
  }

  // Spektrum: zrcadlene sloupce od stredu, zoom z nich dela rozmazane mesto.
  void _spectrum(Canvas c, Offset o, double w, double h) {
    final bw = w / 34;
    for (var i = 0; i < 16; i++) {
      final hgt = _bands[i] * h * 0.42;
      final paint = _stroke(_col(i * 14.0, a: 0.6), bw * 0.55)..strokeCap = StrokeCap.butt;
      for (final side in const [-1.0, 1.0]) {
        final x = o.dx + side * (i + 0.5) * bw;
        c.drawLine(Offset(x, o.dy - hgt), Offset(x, o.dy + hgt), paint);
      }
    }
  }

  // Kvet: dva protichudne se tocici kvety, listky rostou s hudbou,
  // na silnem uderu se zmeni jejich pocet.
  void _flower(Canvas c, Offset o, double r) {
    final k = _petals;
    for (var layer = 0; layer < 2; layer++) {
      final path = Path();
      for (var i = 0; i <= 180; i++) {
        final x = i / 180;
        final a = x * 2 * pi + _t * 0.3 * (layer == 0 ? 1 : -1);
        final petal = sin(k * a / 2 + layer * 0.6).abs();
        final v = _bandAt(petal);
        final grow = pow(petal, 1.5).toDouble() * (0.5 + 0.8 * v);
        final rr = r * (0.18 + 0.55 * grow) * (layer == 1 ? 0.8 : 1.0);
        final pt = o + Offset(cos(a), sin(a)) * rr;
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      c.drawPath(path, _stroke(_col(layer * 160.0, a: 0.85), 1.2 + 1.5 * _level));
    }
  }

  // Laser: ctyri paprsky z rohu se sbihaji v bode, ktery krouzi.
  void _laser(Canvas c, Offset o, double r, double w, double h) {
    final target = o + Offset(r * 0.7 * sin(_t * 0.9), r * 0.45 * cos(_t * 1.3));
    final corners = [Offset.zero, Offset(w, 0), Offset(0, h), Offset(w, h)];
    for (var i = 0; i < 4; i++) {
      final v = _bands[i * 4];
      final end = target + Offset(sin(_t * 2 + i), cos(_t * 1.7 + i)) * (r * 0.1);
      c.drawLine(corners[i], end, _stroke(_col(i * 90.0, a: 0.5 + 0.5 * v), 0.8 + 3.5 * v + 2 * _beat));
    }
    c.drawCircle(
      target,
      2 + 6 * _level,
      Paint()
        ..color = _col(45, s: 0.4, a: 0.9)
        ..blendMode = BlendMode.plus,
    );
  }

  // ---------------- Winamp Geiss ----------------

  /// Vychylka krivky zvuku v bode x (0 az 1 po delce), zhruba -1 az 1.
  /// [spiky]: vic jemnych ostnu (vysky), jinak spis velke vlny.
  /// [speed]: jak rychle se krivka meni (mensi = ostny drzi misto).
  double _wave(double x, {double seed = 0, bool spiky = false, double speed = 1}) {
    final weights = spiky ? _waveSpiky : _waveSmooth;
    var y = 0.0;
    for (var k = 0; k < 8; k++) {
      final amp = (_bands[k * 2] * 0.7 + _bands[k * 2 + 1] * 0.3) * weights[k];
      y += amp * sin(2 * pi * _waveFreq[k] * x + _wavePhase[k] * speed + seed * (k + 1));
    }
    return y * 0.55;
  }

  /// Zubaty kruh z krivky zvuku (Geissuv kruhovy osciloskop).
  Path _ringPath(
    Offset o,
    double base,
    double amp, {
    double seed = 0,
    int n = 120,
    double spin = 0,
    bool spiky = false,
    double jitter = 0.3,
    double speed = 1,
  }) {
    final treble = (_bands[12] + _bands[13] + _bands[14] + _bands[15]) / 4;
    final path = Path();
    for (var i = 0; i <= n; i++) {
      final x = i / n;
      final a = x * 2 * pi + _t * spin;
      final y = _wave(x, seed: seed, spiky: spiky, speed: speed) + (_rnd.nextDouble() - 0.5) * treble * jitter;
      final pt = o + Offset(cos(a), sin(a)) * (base + amp * y);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path;
  }

  /// Krivka zvuku podel rovne cary z bodu [from] do [to].
  Path _linePath(Offset from, Offset to, double amp, {double seed = 0, int n = 120}) {
    final d = to - from;
    final len = d.distance;
    final path = Path();
    if (len < 1) return path;
    final nrm = Offset(-d.dy / len, d.dx / len);
    for (var i = 0; i <= n; i++) {
      final x = i / n;
      final pt = from + d * x + nrm * (_wave(x, seed: seed) * amp);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path;
  }

  /// Ostra cara barvou palety (Geiss nescita svetlo, kresli pres sebe).
  Paint _ink(Color color, double width, [double alpha = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color.withValues(alpha: (alpha * _alpha).clamp(0.0, 1.0));

  // Geiss kruh: kruhovy osciloskop, zoom z nej dela tunel s tmavou dirou.
  void _geissRing(Canvas c, Offset o, double r) {
    final ink = _pal((p) => p.ink);
    final hi = _pal((p) => p.hi);
    final ring = _ringPath(o, r * (0.40 + 0.10 * _level + 0.06 * _beat), r * (0.10 + 0.22 * _level), n: 140, spin: 0.15);
    c.drawPath(ring, _ink(ink, 1.7));
    c.drawPath(ring, _ink(hi, 0.6, 0.8));
    if (_beat > 0.3) {
      final inner = _ringPath(o, r * 0.22, r * 0.08 * _beat, seed: 2.3, n: 90, spin: -0.4);
      c.drawPath(inner, _ink(hi, 1.0, _beat));
    }
  }

  // Geiss vlny: dve vlnici se cary, pomalu se toci a rozbihaji do stran.
  void _geissLines(Canvas c, Offset o, double r, double w, double h) {
    final ink = _pal((p) => p.ink);
    final hi = _pal((p) => p.hi);
    final ang = _t * 0.12;
    final dir = Offset(cos(ang), sin(ang));
    final nrm = Offset(-dir.dy, dir.dx);
    final half = sqrt(w * w + h * h) / 2;
    final gap = r * (0.18 + 0.22 * (0.5 + 0.5 * sin(_t * 0.37)));
    final amp = r * (0.08 + 0.2 * _level);
    for (final k in const [-1.0, 1.0]) {
      final mid = o + nrm * (k * gap);
      final line = _linePath(mid - dir * half, mid + dir * half, amp, seed: k * 1.7);
      c.drawPath(line, _ink(ink, 1.5));
      c.drawPath(line, _ink(hi, 0.5, 0.7));
    }
  }

  // Geiss paprsky: maly ostnaty kruh uprostred, silny zoom z nej tahne paprsky.
  void _geissRays(Canvas c, Offset o, double r) {
    final ink = _pal((p) => p.ink);
    final hi = _pal((p) => p.hi);
    final ring = _ringPath(
      o,
      r * (0.18 + 0.06 * _bass),
      r * (0.10 + 0.14 * _level),
      seed: 0.5,
      spin: 0.05,
      spiky: true,
      jitter: 0.25,
      speed: 0.25,
    );
    c.drawPath(ring, _ink(ink, 1.5));
    c.drawPath(ring, _ink(hi, 0.6, 0.8));
    // Na uderu rovna cara pres stred, zoom ji roztahne do sikmeho pruhu.
    if (_beat > 0.5) {
      final a = _t * 0.9;
      final d = Offset(cos(a), sin(a)) * r * 1.1;
      c.drawPath(_linePath(o - d, o + d, r * 0.05, seed: 3.1, n: 60), _ink(hi, 0.9, _beat));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.interactive ? _next : null,
      child: LayoutBuilder(builder: (context, cons) {
        _size = cons.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF000000)),
            RepaintBoundary(child: CustomPaint(painter: _FramePainter(this, _repaint))),
            Positioned(
              left: 10,
              bottom: 10,
              child: AnimatedOpacity(
                opacity: _label == null && !_waiting ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  color: Colors.black.withValues(alpha: 0.6),
                  child: Text(
                    (_label ?? (_waiting ? tr('Čekám na rozbor zvuku…') : '')).toUpperCase(),
                    style: RetroText.mono(18, color: RetroColors.screenText),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.state, Listenable repaint) : super(repaint: repaint);
  final _WmpVisualState state;

  @override
  void paint(Canvas canvas, Size size) {
    final img = state._frame;
    if (img == null) return;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) => old.state != state;
}
