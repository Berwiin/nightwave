import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/audio_handler.dart';
import '../../core/models.dart';
import '../../core/visual_data.dart';
import '../theme.dart';

/// Vizualizer, ktery opravdu reaguje na hudbu. Hlasitost a spektrum
/// kazde stanice se jednou predem spocitaji (VisualAnalyzer) a podle
/// presne pozice prehravani se pak kresli. Pri ladeni ukazuje sum.
/// Klepnutim se prepina druh vizualizeru.
class Visualizer extends StatefulWidget {
  const Visualizer({
    super.key,
    required this.audio,
    required this.station,
    required this.active,
    required this.mode,
    this.colors = 0,
    this.dynamics = 0.5,
    this.onLongPress,
  });

  final RadioAudioHandler audio;
  final Station? station;
  final bool active;
  final int mode;

  /// Barevne schema (VisScheme.all).
  final int colors;

  /// Jak moc vizualizace reaguje: 0 klidna, 0.5 normalni, 1 divoka.
  final double dynamics;

  /// Podrzeni prstu prepne na dalsi druh vizualizeru.
  final VoidCallback? onLongPress;

  static const modeNames = [
    'Sloupce', 'Mono', 'Stereo', 'Ručičky', 'Matice', 'Zrcadlo', 'Elektrika', 'Osciloskop', 'Historie',
    'Vodopád', 'Vlna', 'Kazeta', 'Částice', 'Plameny',
  ];
  static int get modeCount => modeNames.length;

  @override
  State<Visualizer> createState() => _VisualizerState();
}

/// Aktualni hodnoty, ktere se kresli (meni se kazdy snimek).
class _Values {
  static const bands = 16;
  static const n = 2 + bands; // L, R, pasma

  final cur = Float64List(n);
  final peak = Float64List(n);
  final hold = Float64List(n);
  final needle = Float64List(2);
  bool analyzing = false;

  /// Cas pro vlnici se kresby (osciloskop, elektrika).
  double phase = 0;

  /// Historie hlasitosti (asi 5 s) pro vizualizer Historie.
  final hist = Float64List(150);
  int histPos = 0;

  /// Historie spektra pro Vodopad: [spectroLen] snimku po [bands] pasmech.
  static const spectroLen = 90;
  final spectro = Float64List(spectroLen * bands);
  int spectroPos = 0;

  /// Natoceni civek kazety.
  double reel = 0;

  /// Castice (x, y, vx, vy, zivot, barva) a predchozi basy pro detekci uderu.
  final particles = <List<double>>[];
  double _prevBass = 0;
  final _prng = Random();

  /// Rozsah, ve kterem se hudba prave pohybuje (pro dynamiku).
  final _lo = Float64List(n)..fillRange(0, n, 1);
  final _hi = Float64List(n);
  final _t = Float64List(n);

  /// Kdyz stanice jeste nema rozbor: poloha svetla jezdiciho tam a zpet
  /// (jako Knight Rider), null = normalni rezim.
  double? scan;
  int scanDir = 1;

  /// Jas "svetla" v miste x (ostra cela, dlouhy dohasinajici chvost).
  double scanAt(double x) {
    final s = scan;
    if (s == null) return 0;
    final d = (x - s) * scanDir;
    return d >= 0 ? exp(-d * d / 0.0025) : exp(-d * d / 0.03);
  }

  /// Plynuly prechod k novym hodnotam: rychly nabeh, pomalejsi pad,
  /// drzeni spicek a setrvacnost rucicek. Vraci, jestli se jeste neco hybe.
  bool update(List<double> target, double dt, {double dyn = 0.5}) {
    var moving = false;
    // Dynamika: nad polovinou se hudba "roztahne" do celeho rozsahu a vic
    // poskakuje, pod polovinou je pohyb klidnejsi a plynulejsi.
    final a = (dyn.clamp(0.0, 1.0) * 2 - 1);
    final attack = a >= 0 ? 0.75 + 0.22 * a : 0.75 + 0.45 * a;
    final release = a >= 0 ? 1.6 + 3.2 * a : 1.6 + 0.9 * a;
    for (var k = 0; k < n; k++) {
      final t0 = target[k].clamp(0.0, 1.0);
      // Sledovani rozsahu: horni hranice rychle nahoru a pomalu dolu, spodni naopak.
      _hi[k] = t0 > _hi[k] ? t0 : max(t0, _hi[k] - dt * 0.12);
      _lo[k] = t0 < _lo[k] ? t0 : min(t0, _lo[k] + dt * 0.08);
      var t = t0;
      if (a > 0 && t0 > 0.02) {
        final span = max(0.18, _hi[k] - _lo[k]);
        final norm = ((t0 - _lo[k]) / span).clamp(0.0, 1.0);
        t = t0 + (pow(norm, 1 + 0.6 * a).toDouble() - t0) * a * 0.85;
      }
      _t[k] = t;
      cur[k] = t > cur[k] ? cur[k] + (t - cur[k]) * attack : max(t, cur[k] - dt * release);
      if (cur[k] >= peak[k]) {
        peak[k] = cur[k];
        hold[k] = 0.8;
      } else if (hold[k] > 0) {
        hold[k] -= dt;
      } else {
        peak[k] = max(0.0, peak[k] - dt * 0.7);
      }
      if (cur[k] > 0.002 || peak[k] > 0.002) moving = true;
    }
    // Rucicky maji setrvacnost jako opravdovy VU metr (asi 0,3 s).
    for (var c = 0; c < 2; c++) {
      needle[c] += (_t[c] - needle[c]) * min(1.0, dt * (a >= 0 ? 7 + 6 * a : 7 + 3 * a));
      if (needle[c] > 0.002) moving = true;
    }
    phase += dt;
    hist[histPos] = max(cur[0], cur[1]);
    histPos = (histPos + 1) % hist.length;

    // Vodopad: aktualni spektrum (nebo jezdici svetlo) do historie.
    for (var b = 0; b < bands; b++) {
      spectro[spectroPos * bands + b] = scan != null ? scanAt(b / (bands - 1)) : cur[2 + b];
    }
    spectroPos = (spectroPos + 1) % spectroLen;

    // Kazeta: civky se toci rychleji, kdyz je hudba hlasitejsi.
    final level = scan != null ? 0.5 : max(cur[0], cur[1]);
    reel += dt * (0.6 + level * 5);

    // Castice: pri uderu basu vylet hrst jisker, jinak obcas jedna.
    final bass = scan != null ? scanAt(0.5) : (cur[2] + cur[3] + cur[4]) / 3;
    final hit = bass - _prevBass;
    _prevBass = bass;
    var spawn = 0;
    if (hit > 0.04) spawn += (hit * 60).round().clamp(2, 14);
    if (_prng.nextDouble() < level * 0.5) spawn += 1;
    for (var i = 0; i < spawn && particles.length < 160; i++) {
      final x = scan ?? (0.5 + (_prng.nextDouble() - 0.5) * 0.7);
      final speed = 0.6 + _prng.nextDouble() * (0.8 + bass * 1.6);
      final ang = -pi / 2 + (_prng.nextDouble() - 0.5) * 1.6;
      particles.add([x, 1.0, cos(ang) * speed * 0.35, sin(ang) * speed, 1.0, _prng.nextDouble()]);
    }
    for (final p in particles) {
      p[0] += p[2] * dt;
      p[1] += p[3] * dt;
      p[3] += 0.9 * dt; // gravitace
      p[4] -= dt * 0.9;
    }
    particles.removeWhere((p) => p[4] <= 0 || p[1] > 1.1 || p[0] < -0.1 || p[0] > 1.1);
    if (particles.isNotEmpty) moving = true;
    for (final h in hist) {
      if (h > 0.002) {
        moving = true;
        break;
      }
    }
    return moving;
  }

  double band(int b) => cur[2 + b];
  double bandPeak(int b) => peak[2 + b];

  /// Hodnota pasma pro libovolne misto 0..1 (plynule mezi pasmy).
  double bandAt(double x, {bool usePeak = false}) {
    final src = usePeak ? peak : cur;
    final pos = x.clamp(0.0, 1.0) * (bands - 1);
    final i = pos.floor();
    final f = pos - i;
    final a = src[2 + i];
    final b = i + 1 < bands ? src[2 + i + 1] : a;
    return a + (b - a) * f;
  }
}

class _VisualizerState extends State<Visualizer> with SingleTickerProviderStateMixin {
  final _values = _Values();
  final _target = List<double>.filled(_Values.n, 0);
  final _rnd = Random();
  final _repaint = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _scanPos = 0;
  String? _wanted;
  int _scanDir = 1;

  VisualAnalyzer get _an => VisualAnalyzer.instance;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    _an.changed.addListener(_wake);
    _request();
  }

  @override
  void didUpdateWidget(covariant Visualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.station?.path != widget.station?.path) _request();
    _wake();
  }

  void _request() {
    final s = widget.station;
    if (s != null) _an.want(s);
  }

  void _wake() {
    if (!mounted) return;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    // Kolem 30 snimku za sekundu: plynule, a setri baterii.
    if (_last != Duration.zero && elapsed - _last < const Duration(milliseconds: 30)) return;
    final dt = _last == Duration.zero ? 1 / 30 : min(0.1, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;

    for (var k = 0; k < _target.length; k++) {
      _target[k] = 0;
    }
    final audio = widget.audio;
    // U mixovanych radii se kresli prave hrajici pisnicka (nebo DJ).
    final vs = audio.visualStation ?? widget.station;
    final path = vs?.path;
    if (vs != null && path != _wanted && !vs.isMix) {
      _wanted = path;
      _an.want(vs);
    }
    final data = path == null ? null : _an.dataFor(path);
    _values.analyzing = false;

    // Rozbor jeste neni: svetlo jezdi tam a zpet (Knight Rider).
    final scanning = widget.active && data == null && audio.radioPlaying && audio.musicLevel > 0.3;
    if (scanning) {
      _scanPos += dt / 1.1 * _scanDir;
      if (_scanPos >= 1) {
        _scanPos = 1;
        _scanDir = -1;
      } else if (_scanPos <= 0) {
        _scanPos = 0;
        _scanDir = 1;
      }
      _values.scan = _scanPos;
      _values.scanDir = _scanDir;
    } else {
      _values.scan = null;
    }

    // Hudba podle predem spocitanych dat a presne pozice.
    if (data != null && audio.radioPlaying) {
      final g = audio.musicLevel;
      if (g > 0.001 && data.sample(audio.position, _target)) {
        for (var k = 0; k < _target.length; k++) {
          _target[k] *= g;
        }
      }
    }

    // Sum pri ladeni: vsude trochu, nejvic ve vyskach.
    final nz = audio.noiseLevel;
    if (nz > 0.01) {
      _target[0] = max(_target[0], nz * (0.5 + 0.25 * _rnd.nextDouble()));
      _target[1] = max(_target[1], nz * (0.5 + 0.25 * _rnd.nextDouble()));
      for (var b = 0; b < _Values.bands; b++) {
        final v = nz * (0.22 + 0.3 * _rnd.nextDouble() + 0.3 * b / (_Values.bands - 1));
        _target[2 + b] = max(_target[2 + b], v);
      }
    }

    final moving = _values.update(_target, dt, dyn: widget.dynamics) || nz > 0.01 || scanning;
    VisLevels.publish(_values.cur, waiting: scanning);
    _repaint.value++;
    if (!widget.active && !moving && !_values.analyzing) _ticker.stop();
  }

  @override
  void dispose() {
    _an.changed.removeListener(_wake);
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: widget.onLongPress,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _VisPainter(widget.mode, _values, _repaint, VisScheme.of(widget.colors)),
          size: Size.infinite,
        ),
      ),
    );
  }
}

// Barvy ukazatelu jako na hi-fi vezi.
const _green = Color(0xFF38E07B);
const _yellow = Color(0xFFF6D33C);
const _red = Color(0xFFFF4A4A);

/// Hlasitost je 0..1 pro -48..0 dB: zelena do -12 dB, zluta do -5 dB, pak cervena.
Color _zone(double f) => f > 0.9 ? _red : (f > 0.75 ? _yellow : _green);

class _VisPainter extends CustomPainter {
  _VisPainter(this.mode, this.v, Listenable repaint, this.sc) : super(repaint: repaint);
  final int mode;
  final _Values v;
  final VisScheme sc;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    switch (mode) {
      case 1:
        _meters(canvas, size, stereo: false);
      case 2:
        _meters(canvas, size, stereo: true);
      case 3:
        _needles(canvas, size);
      case 4:
        _matrix(canvas, size);
      case 5:
        _mirror(canvas, size);
      case 6:
        _electric(canvas, size);
      case 7:
        _scope(canvas, size);
      case 8:
        _history(canvas, size);
      case 9:
        _waterfall(canvas, size);
      case 10:
        _wave(canvas, size);
      case 11:
        _cassette(canvas, size);
      case 12:
        _particles(canvas, size);
      case 13:
        _flames(canvas, size);
      default:
        _bars(canvas, size);
    }
  }

  // ---- Sloupce: spektrum s padajicimi cepicemi ----
  void _bars(Canvas canvas, Size size) {
    final count = max(16, (size.width / 6).floor());
    final w = size.width / count;
    final on = Paint()..color = sc.base;
    final off = Paint()..color = RetroColors.textFaint;
    final cap = Paint()..color = RetroColors.textDim;
    final scanning = v.scan != null;
    for (var i = 0; i < count; i++) {
      final x = i / (count - 1);
      final val = scanning ? 0.06 + 0.85 * v.scanAt(x) : v.bandAt(x);
      final bh = max(2.0, val * size.height);
      final left = i * w;
      final bw = max(1.5, w * 0.55);
      if (sc.rainbow) on.color = sc.zone(x);
      if (scanning) {
        canvas.drawRect(Rect.fromLTWH(left, size.height - bh, bw, bh), val > 0.1 ? on : off);
        continue;
      }
      canvas.drawRect(Rect.fromLTWH(left, size.height - bh, bw, bh), val > 0.1 ? on : off);
      final pk = v.bandAt(x, usePeak: true);
      if (pk > 0.05) {
        final py = size.height - pk * size.height - 3;
        canvas.drawRect(Rect.fromLTWH(left, max(0.0, py), bw, 1.6), cap);
      }
    }
  }

  // ---- Mono / Stereo: vodorovne LED ukazatele zelena / zluta / cervena ----
  void _meters(Canvas canvas, Size size, {required bool stereo}) {
    const labelW = 14.0;
    final rows = stereo ? 2 : 1;
    final gap = stereo ? 5.0 : 0.0;
    final rowH = min(13.0, (size.height - gap * (rows - 1) - 8) / rows);
    final total = rowH * rows + gap * (rows - 1);
    var y = (size.height - 8 - total) / 2;
    final segs = max(16, ((size.width - labelW) / 9).floor());
    final segW = (size.width - labelW) / segs;
    for (var r = 0; r < rows; r++) {
      final level = stereo ? v.cur[r] : max(v.cur[0], v.cur[1]);
      final peak = stereo ? v.peak[r] : max(v.peak[0], v.peak[1]);
      _text(canvas, stereo ? (r == 0 ? 'L' : 'R') : 'M', Offset(0, y + rowH / 2), RetroColors.textDim, 9);
      final peakSeg = (peak * segs).ceil() - 1;
      for (var i = 0; i < segs; i++) {
        final f = (i + 1) / segs;
        final rect = Rect.fromLTWH(labelW + i * segW + 1, y, segW - 2.5, rowH);
        if (v.scan != null) {
          // Cervena svetla jezdici tam a zpet, druhy radek zrcadlove.
          final x = (i + 0.5) / segs;
          final glow = v.scanAt(stereo && r == 1 ? 1 - x : x);
          canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(1.5)),
              Paint()..color = Color.lerp(RetroColors.borderDim, sc.scan, glow)!);
          if (glow > 0.4) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect.inflate(1.5), const Radius.circular(2)),
              Paint()
                ..color = sc.scan.withValues(alpha: 0.35 * glow)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
            );
          }
          continue;
        }
        final lit = f <= level + 0.5 / segs || i == peakSeg;
        final color = lit ? sc.zone(f) : RetroColors.borderDim;
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(1.5)), Paint()..color = color);
        if (lit) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(2)),
            Paint()
              ..color = color.withValues(alpha: 0.28)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          );
        }
      }
      y += rowH + gap;
    }
    // Stupnice dB pod ukazatelem.
    const marks = {'-40': 0.17, '-20': 0.58, '-10': 0.79, '-3': 0.94, '0': 1.0};
    for (final m in marks.entries) {
      final x = labelW + m.value * (size.width - labelW) - 4;
      _text(canvas, m.key, Offset(x, size.height - 3), RetroColors.textFaint, 7, center: true);
    }
  }

  // ---- Rucicky: dva analogove VU metry L a R ----
  void _needles(Canvas canvas, Size size) {
    const gap = 8.0;
    final w = (size.width - gap) / 2;
    for (var c = 0; c < 2; c++) {
      final rect = Rect.fromLTWH(c * (w + gap), 0, w, size.height);
      // VU stupnice ukazuje -22 az 0 dB, at se rucicka hybe v pulce rozsahu.
      final scan = v.scan;
      final shown = scan != null
          ? (c == 0 ? scan : 1 - scan)
          : ((v.needle[c] * 48 - 26) / 22).clamp(0.0, 1.05);
      _vu(canvas, rect, shown, c == 0 ? 'L' : 'R');
    }
  }

  void _vu(Canvas canvas, Rect r, double value, String label) {
    final face = RRect.fromRectAndRadius(r, const Radius.circular(4));
    canvas.drawRRect(face, Paint()..color = RetroColors.panelHi);
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = RetroColors.borderDim,
    );
    canvas.save();
    canvas.clipRRect(face);
    final pivot = Offset(r.center.dx, r.bottom + r.height * 0.55);
    final radius = r.height * 1.3;
    const a0 = -0.75; // rad od svisle osy
    const a1 = 0.75;
    Offset at(double a, double rad) => pivot + Offset(sin(a) * rad, -cos(a) * rad);
    // Stupnice, posledni ctvrtina cervene.
    for (var i = 0; i <= 12; i++) {
      final f = i / 12;
      final a = a0 + (a1 - a0) * f;
      final red = f > 0.75;
      final long = i % 3 == 0;
      canvas.drawLine(
        at(a, radius - (long ? 7 : 4)),
        at(a, radius),
        Paint()
          ..color = red ? _red : RetroColors.textDim
          ..strokeWidth = long ? 1.4 : 1,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: pivot, radius: radius),
      -pi / 2 + a0 + (a1 - a0) * 0.75,
      (a1 - a0) * 0.25,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = _red,
    );
    _text(canvas, 'VU $label', Offset(r.center.dx, r.bottom - 8), RetroColors.textFaint, 7, center: true);
    // Rucicka.
    final a = a0 + (a1 - a0) * value.clamp(0.0, 1.05);
    canvas.drawLine(
      at(a, radius * 0.55),
      at(a, radius + 2),
      Paint()
        ..color = value > 0.75 ? _red : RetroColors.text
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  // ---- Matice: 16 sloupcu LED bloku zelena / zluta / cervena ----
  void _matrix(Canvas canvas, Size size) {
    const cols = _Values.bands;
    final rows = max(4, (size.height / 4.5).floor());
    final cw = size.width / cols;
    final rh = size.height / rows;
    for (var c = 0; c < cols; c++) {
      final scanning = v.scan != null;
      final glow = scanning ? v.scanAt((c + 0.5) / cols) : 0.0;
      final val = scanning ? glow : v.band(c);
      final pk = scanning ? 0.0 : v.bandPeak(c);
      final peakRow = (pk * rows).ceil() - 1;
      for (var r = 0; r < rows; r++) {
        final f = (r + 1) / rows;
        final lit = f <= val + 0.5 / rows || (r == peakRow && pk > 0.05);
        final rect = Rect.fromLTWH(c * cw + 1, size.height - (r + 1) * rh + 0.8, cw - 2.5, rh - 1.6);
        final off = RetroColors.borderDim.withValues(alpha: 0.6);
        final color = scanning ? (lit ? Color.lerp(off, sc.scan, glow)! : off) : (lit ? sc.zone(f) : off);
        canvas.drawRect(rect, Paint()..color = color);
      }
    }
  }

  // ---- Zrcadlo: spektrum od stredu nahoru i dolu ----
  void _mirror(Canvas canvas, Size size) {
    final count = max(16, (size.width / 5).floor());
    final w = size.width / count;
    final mid = size.height / 2;
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), Paint()..color = RetroColors.borderDim);
    for (var i = 0; i < count; i++) {
      // Basy uprostred, vysky do stran.
      final x = (2 * i / (count - 1) - 1).abs();
      final val = v.scan != null ? 0.05 + 0.85 * v.scanAt(i / (count - 1)) : v.bandAt(x);
      final hgt = max(1.0, val * mid);
      final color = sc.zone(val);
      final left = i * w;
      final bw = max(1.5, w * 0.6);
      canvas.drawRect(Rect.fromLTWH(left, mid - hgt, bw, hgt), Paint()..color = color);
      canvas.drawRect(Rect.fromLTWH(left, mid, bw, hgt), Paint()..color = color.withValues(alpha: 0.35));
    }
  }

  // ---- Elektrika: vyboj mezi dvema elektrodami, sila podle hudby ----
  void _electric(Canvas canvas, Size size) {
    final rnd = Random((v.phase * 30).floor());
    final mid = size.height / 2;
    const pad = 6.0;
    final x0 = pad;
    final scan = v.scan;
    final x1 = scan != null ? pad + (size.width - 2 * pad) * scan : size.width - pad;
    final level = scan != null ? 0.55 : max(v.cur[0], v.cur[1]);
    final bass = scan != null ? 0.4 : (v.band(0) + v.band(1) + v.band(2)) / 3;
    final blue = sc.line ?? const Color(0xFF7FD8FF);

    // Elektrody.
    for (final x in [pad, size.width - pad]) {
      canvas.drawCircle(Offset(x, mid), 3.2, Paint()..color = RetroColors.textDim);
    }
    if (level < 0.05) return;

    final amp = size.height * 0.48 * pow(level, 1.4);
    final bolts = 1 + (level > 0.75 ? 1 : 0) + (bass > 0.7 ? 1 : 0);
    for (var b = 0; b < bolts; b++) {
      final path = Path()..moveTo(x0, mid);
      const steps = 22;
      final pts = <Offset>[];
      for (var k = 1; k < steps; k++) {
        final t = k / steps;
        final env = sin(t * pi); // u elektrod klidnejsi
        final y = mid + (rnd.nextDouble() * 2 - 1) * amp * env;
        final p = Offset(x0 + (x1 - x0) * t, y.clamp(1.0, size.height - 1));
        pts.add(p);
        path.lineTo(p.dx, p.dy);
      }
      path.lineTo(x1, mid);
      final alpha = b == 0 ? 1.0 : 0.55;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = blue.withValues(alpha: 0.35 * alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = b == 0 ? 1.6 : 1
          ..color = Color.lerp(blue, const Color(0xFFFFFFFF), 0.6)!.withValues(alpha: alpha),
      );
      // Odbocky pri silnych basech.
      if (bass > 0.55 && pts.length > 4) {
        final from = pts[2 + rnd.nextInt(pts.length - 4)];
        final branch = Path()..moveTo(from.dx, from.dy);
        var p = from;
        for (var k = 0; k < 4; k++) {
          p = p + Offset(4 + rnd.nextDouble() * 8, (rnd.nextDouble() * 2 - 1) * amp * 0.6);
          branch.lineTo(p.dx, p.dy.clamp(1.0, size.height - 1));
        }
        canvas.drawPath(
          branch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = blue.withValues(alpha: 0.7),
        );
      }
    }
    // Jiskra na konci.
    canvas.drawCircle(
      Offset(x1, mid),
      4 + 4 * level,
      Paint()
        ..color = blue.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  // ---- Osciloskop: zelena stopa slozena z pasem spektra ----
  void _scope(Canvas canvas, Size size) {
    final phosphor = sc.line ?? const Color(0xFF3DFF8E);
    final mid = size.height / 2;
    // Mrizka.
    final grid = Paint()
      ..color = phosphor.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 1; i < 8; i++) {
      final x = size.width * i / 8;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), grid);

    final path = Path();
    final n = max(40, (size.width / 2).floor());
    final scan = v.scan;
    for (var i = 0; i <= n; i++) {
      final x = i / n;
      double y;
      if (scan != null) {
        // Bez rozboru jezdi po stope jeden impuls tam a zpet.
        final d = x - scan;
        y = exp(-d * d / 0.0012) * sin(d * 120) * 0.8;
      } else {
        y = 0;
        var norm = 0.0;
        for (var b = 0; b < _Values.bands; b++) {
          final a = v.band(b);
          final f = 1.5 + b * 1.7; // pocet kmitu na sirku displeje
          y += a * sin(2 * pi * f * x + v.phase * (2 + b * 0.6) + b);
          norm += 0.55;
        }
        y = y / norm * 2.2;
      }
      final py = mid - y.clamp(-1.0, 1.0) * mid * 0.92;
      final px = x * size.width;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = phosphor.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = phosphor,
    );
  }

  // ---- Historie: posledni vteriny hlasitosti, nejnovejsi vpravo ----
  void _history(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final count = v.hist.length;
    final w = size.width / count;
    final scan = v.scan;
    for (var i = 0; i < count; i++) {
      final double val;
      if (scan != null) {
        val = 0.05 + 0.85 * v.scanAt(i / (count - 1));
      } else {
        val = v.hist[(v.histPos + i) % count];
      }
      final h = max(0.8, val * mid);
      final age = i / count; // 0 nejstarsi, 1 nejnovejsi
      final color = (scan != null ? sc.scan : sc.zone(val)).withValues(alpha: 0.35 + 0.65 * age);
      canvas.drawRect(Rect.fromLTWH(i * w, mid - h, max(1.0, w * 0.7), h * 2), Paint()..color = color);
    }
  }

  // ---- Vodopad: spektrum v case, nejnovejsi vpravo, basy dole ----
  void _waterfall(Canvas canvas, Size size) {
    const bands = _Values.bands;
    const len = _Values.spectroLen;
    final cw = size.width / len;
    final rh = size.height / bands;
    final paint = Paint();
    for (var i = 0; i < len; i++) {
      final col = (v.spectroPos + i) % len;
      for (var b = 0; b < bands; b++) {
        final val = v.spectro[col * bands + b];
        if (val < 0.06) continue;
        paint.color = sc.zone(sc.rainbow ? b / (bands - 1) : val).withValues(alpha: (0.25 + 0.75 * val).clamp(0.0, 1.0));
        canvas.drawRect(Rect.fromLTWH(i * cw, size.height - (b + 1) * rh, cw + 0.6, rh + 0.6), paint);
      }
    }
  }

  // ---- Vlna: tri prekryvajici se vlny podle spektra ----
  void _wave(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final n = max(48, (size.width / 4).floor());
    final scan = v.scan;
    for (var layer = 0; layer < 3; layer++) {
      final path = Path()..moveTo(0, mid);
      final freq = 1.2 + layer * 0.9;
      final speed = 2.2 + layer * 1.3;
      for (var i = 0; i <= n; i++) {
        final x = i / n;
        final env = sin(pi * x);
        final amp = scan != null ? v.scanAt(x) : v.bandAt(x);
        final y = mid - sin(2 * pi * freq * x + v.phase * speed + layer * 2) * amp * mid * 0.95 * env;
        path.lineTo(x * size.width, y);
      }
      final color = sc.zone(0.35 + layer * 0.3);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = color.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: 0.9 - layer * 0.2),
      );
    }
  }

  // ---- Kazeta: civky se toci podle hlasitosti, pasek se navijí ----
  void _cassette(Canvas canvas, Size size) {
    final h = size.height;
    final w = min(size.width, h * 2.6);
    final body = Rect.fromCenter(center: size.center(Offset.zero), width: w, height: h);
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(5)), Paint()..color = RetroColors.panelHi);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = RetroColors.border,
    );
    // Stitek s barevnym pruhem.
    final label = Rect.fromLTWH(body.left + w * 0.06, body.top + h * 0.1, w * 0.88, h * 0.62);
    canvas.drawRRect(RRect.fromRectAndRadius(label, const Radius.circular(3)), Paint()..color = RetroColors.panel);
    canvas.drawRect(
      Rect.fromLTWH(label.left, label.top + label.height * 0.12, label.width, label.height * 0.16),
      Paint()..shader = LinearGradient(colors: [sc.zone(0.2), sc.zone(0.6), sc.zone(0.95)]).createShader(label),
    );
    // Okenko s civkami.
    final win = Rect.fromCenter(
      center: Offset(body.center.dx, label.top + label.height * 0.62),
      width: w * 0.56,
      height: h * 0.34,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(win, Radius.circular(win.height / 2)), Paint()..color = const Color(0xFF0B0B0B));
    final r = win.height * 0.42;
    final level = v.scan != null ? 0.5 : max(v.cur[0], v.cur[1]);
    for (var side = 0; side < 2; side++) {
      final c = Offset(win.left + win.height / 2 + side * (win.width - win.height), win.center.dy);
      // Navinuty pasek: vlevo ubyva, vpravo pribyva (jen pro dojem).
      canvas.drawCircle(c, r * (side == 0 ? 0.95 : 0.8), Paint()..color = const Color(0xFF3A2A20));
      canvas.drawCircle(c, r * 0.45, Paint()..color = RetroColors.text);
      final rot = v.reel * (side == 0 ? 1 : 1.15);
      final spoke = Paint()
        ..color = const Color(0xFF0B0B0B)
        ..strokeWidth = 1.6;
      for (var k = 0; k < 6; k++) {
        final a = rot + k * pi / 3;
        canvas.drawLine(c, c + Offset(cos(a), sin(a)) * r * 0.4, spoke);
      }
    }
    // Svitici pasek pri hlasite hudbe.
    canvas.drawLine(
      Offset(win.left + win.height / 2, win.bottom - 1),
      Offset(win.right - win.height / 2, win.bottom - 1),
      Paint()
        ..color = sc.zone(level).withValues(alpha: 0.4 + 0.6 * level)
        ..strokeWidth = 1.5,
    );
  }

  // ---- Castice: jiskry vyletujici do rytmu ----
  void _particles(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in v.particles) {
      final life = p[4].clamp(0.0, 1.0);
      final c = sc.zone(sc.rainbow ? p[5] : 0.3 + p[5] * 0.7);
      final pos = Offset(p[0] * size.width, p[1] * size.height);
      paint
        ..color = c.withValues(alpha: 0.25 * life)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(pos, 3.5, paint);
      paint
        ..color = c.withValues(alpha: life)
        ..maskFilter = null;
      canvas.drawCircle(pos, 1.4 + life, paint);
    }
    // Zem, ze ktere jiskry vyletuji.
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()..color = RetroColors.borderDim,
    );
  }

  // ---- Plameny: ohen, ktery slehá podle spektra ----
  void _flames(Canvas canvas, Size size) {
    final rnd = Random((v.phase * 20).floor());
    final n = max(24, (size.width / 6).floor());
    final scan = v.scan;
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i <= n; i++) {
      final x = i / n;
      final base = scan != null ? 0.05 + 0.85 * v.scanAt(x) : v.bandAt(x);
      final flick = 0.75 + 0.35 * rnd.nextDouble();
      final y = size.height - (base * flick).clamp(0.02, 1.0) * size.height;
      // Spicate plameny: mezi body jeste nizsi "zub".
      path.lineTo(x * size.width, y);
      if (i < n) {
        path.lineTo((x + 0.5 / n) * size.width, size.height - (base * 0.55) * size.height);
      }
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [sc.zone(0.05), sc.zone(0.55), sc.zone(1.0).withValues(alpha: 0.8)],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
  }

  void _label(Canvas canvas, Size size, String text) {
    _text(canvas, text, Offset(size.width / 2, size.height / 2), RetroColors.textDim, 8, center: true, bg: true);
  }

  void _text(Canvas canvas, String text, Offset at, Color color, double fs, {bool center = false, bool bg = false}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: RetroText.tiny(fs, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = center ? at.dx - tp.width / 2 : at.dx;
    final pos = Offset(dx, at.dy - tp.height / 2);
    if (bg) {
      canvas.drawRect(
        Rect.fromLTWH(pos.dx - 4, pos.dy - 2, tp.width + 8, tp.height + 4),
        Paint()..color = RetroColors.panel.withValues(alpha: 0.85),
      );
    }
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant _VisPainter old) => old.mode != mode || old.v != v || old.sc != sc;
}


/// Zivy nahled vizualizeru v nastaveni (hraje ukazkova "hudba").
class VisualizerPreview extends StatefulWidget {
  const VisualizerPreview({super.key, required this.mode, this.colors = 0, this.dynamics = 0.5});
  final int mode;
  final int colors;
  final double dynamics;

  @override
  State<VisualizerPreview> createState() => _VisualizerPreviewState();
}

class _VisualizerPreviewState extends State<VisualizerPreview> with SingleTickerProviderStateMixin {
  final _values = _Values();
  final _target = List<double>.filled(_Values.n, 0);
  final _repaint = ValueNotifier<int>(0);
  final _rnd = Random();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    if (_last != Duration.zero && elapsed - _last < const Duration(milliseconds: 33)) return;
    final dt = _last == Duration.zero ? 1 / 30 : min(0.1, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    final t = elapsed.inMicroseconds / 1e6;
    // Ukazkovy rytmus: buben kazdych 0,5 s, k tomu melodie ve stredech.
    final beat = exp(-((t * 2) % 1) * 6);
    _target[0] = 0.62 + 0.22 * beat + 0.05 * sin(t * 3.1);
    _target[1] = 0.6 + 0.2 * beat + 0.06 * sin(t * 2.3 + 1);
    for (var b = 0; b < _Values.bands; b++) {
      final f = b / (_Values.bands - 1);
      final v = 0.28 + 0.18 * sin(t * (1.7 + f * 2) + b * 0.8) + beat * 0.45 * (1 - f) + 0.08 * _rnd.nextDouble();
      _target[2 + b] = v * (1 - 0.35 * f);
    }
    _values.update(_target, dt, dyn: widget.dynamics);
    _repaint.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _VisPainter(widget.mode, _values, _repaint, VisScheme.of(widget.colors)),
        size: Size.infinite,
      ),
    );
  }
}


/// Barevne schema vizualizeru.
class VisScheme {
  const VisScheme(this.name, this.stops, {this.stepped = false, this.rainbow = false, this.lineColor, this.baseColor, this.themed = false});

  final String name;
  final List<Color> stops;

  /// LED styl: ostre zony (zelena / zluta / cervena) misto prechodu.
  final bool stepped;

  /// Duha: barva podle vysky tonu, ne podle hlasitosti.
  final bool rainbow;

  /// Bere barvy z prave zvoleneho tematu aplikace.
  final bool themed;
  final Color? lineColor;
  final Color? baseColor;

  List<Color> get _stops => themed ? [RetroColors.teal, RetroColors.amber, RetroColors.red] : stops;

  /// Barva pro hodnotu 0..1 (hlasitost, vyska).
  Color zone(double f) {
    final st = _stops;
    if (rainbow) return HSVColor.fromAHSV(1, (f.clamp(0.0, 1.0) * 300 + 200) % 360, 0.75, 1).toColor();
    if (stepped) return f > 0.9 ? st[2] : (f > 0.75 ? st[1] : st[0]);
    final x = f.clamp(0.0, 1.0) * (st.length - 1);
    final i = x.floor().clamp(0, st.length - 2);
    return Color.lerp(st[i], st[i + 1], x - i)!;
  }

  /// Barva sloupcu.
  Color get base => baseColor ?? (themed ? RetroColors.teal : (stepped ? RetroColors.text : zone(0.55)));

  /// Barva vyboje a stopy osciloskopu (null = puvodni modra / zelena).
  Color? get line => lineColor ?? (themed ? RetroColors.teal : (stepped ? null : zone(0.6)));

  /// Barva svetla jezdiciho tam a zpet.
  Color get scan => stepped && !themed ? const Color(0xFFFF4A4A) : zone(0.95);

  static const all = [
    VisScheme('Klasická', [Color(0xFF38E07B), Color(0xFFF6D33C), Color(0xFFFF4A4A)], stepped: true),
    VisScheme('Podle tématu', [], stepped: true, themed: true),
    VisScheme('Neon', [Color(0xFF00E5FF), Color(0xFF7C4DFF), Color(0xFFFF2BD6)]),
    VisScheme('Oheň', [Color(0xFFB31217), Color(0xFFFF6A00), Color(0xFFFFD200)]),
    VisScheme('Led', [Color(0xFF1E4C9A), Color(0xFF2A9DF4), Color(0xFFE0F7FF)]),
    VisScheme('Fosfor', [Color(0xFF0B5D1E), Color(0xFF2EE65A), Color(0xFFB6FFB0)]),
    VisScheme('Jantar', [Color(0xFF7A4A00), Color(0xFFFFB000), Color(0xFFFFE29A)]),
    VisScheme('Synthwave', [Color(0xFF5B2BD9), Color(0xFFF72585), Color(0xFFFFB703)]),
    VisScheme('Vaporwave', [Color(0xFF01CDFE), Color(0xFFB967FF), Color(0xFFFF71CE)]),
    VisScheme('Duha', [Color(0xFFFF0000), Color(0xFF00FF00), Color(0xFF0000FF)], rainbow: true),
    VisScheme('Bílá', [Color(0xFF8A8A8A), Color(0xFFDADADA), Color(0xFFFFFFFF)]),
  ];

  static VisScheme of(int i) => all[i.clamp(0, all.length - 1)];
}


/// Posledni hodnoty hudby (hlasitost L, R a 16 pasem) pro dalsi efekty,
/// napr. vizualizaci jako ve Windows Media Playeru na displeji.
class VisLevels {
  static final cur = Float64List(_Values.n);
  static int _stamp = 0;

  /// Hodnoty jsou cerstve (hlavni vizualizer prave bezi).
  static bool get fresh => DateTime.now().millisecondsSinceEpoch - _stamp < 400;

  /// Hudba hraje, ale rozbor zvuku pisnicky jeste neni (jezdi Knight Rider).
  static bool waiting = false;

  static void publish(Float64List values, {bool waiting = false}) {
    cur.setAll(0, values);
    VisLevels.waiting = waiting;
    _stamp = DateTime.now().millisecondsSinceEpoch;
  }
}
