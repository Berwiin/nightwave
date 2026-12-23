import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/l10n.dart';
import '../../core/models.dart';
import '../theme.dart';
import 'glass.dart';

/// Velka "obrazovka" uprostred: cerny ramecek, napisy, miniatura stanice
/// pres bodovou masku jako stara LCD / CRT obrazovka.
class ScreenPanel extends StatelessWidget {
  const ScreenPanel({
    super.key,
    required this.station,
    required this.tuning,
    required this.onAir,
    this.emptyAction,
    this.bookMode = false,
    this.chapterTag,
    this.artOverride,
    this.emptyTitle = 'NO SIGNAL',
    this.emptyHint,
    this.nonStop,
    this.onNonStop,
    this.tuneProfile = TuneProfile.none,
    this.signal,
    this.altVisual,
    this.showAlt = false,
    this.onToggleAlt,
    this.cornerAction,
  });

  /// Tlacitka vpravo dole na vizualizaci (zvetseni).
  final Widget? cornerAction;

  /// Vizualizace misto obrazku (jako ve Windows Media Playeru).
  final Widget? altVisual;

  /// Ukazuje se vizualizace misto obrazku alba.
  final bool showAlt;

  /// Prepinac obrazek / vizualizace vlevo nahore (null = skryty).
  final VoidCallback? onToggleAlt;

  /// Prubeh aktualniho ladeni: druh ruseni a jak dlouho sum mizi.
  final TuneProfile tuneProfile;

  /// Sila zachyceneho signalu behem ladeni (0 cisty sum).
  final ValueListenable<double>? signal;

  /// Rezim NORMAL / NONSTOP (jen u radia, u knih null = skryto).
  final bool? nonStop;
  final VoidCallback? onNonStop;

  final Station? station;
  final bool tuning;
  final bool onAir;
  final VoidCallback? emptyAction;

  /// Rezim audioknih: misto LIVE a frekvence ukazuje kapitolu.
  final bool bookMode;
  final String? chapterTag;

  /// Obal knihy, kdyz kapitola sama obrazek nema.
  final String? artOverride;
  final String emptyTitle;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    const pad = EdgeInsets.fromLTRB(12, 10, 12, 8);
    final content = _content(context);
    if (RetroColors.finish == Finish.glass) {
      // Koureve sklo s lomem na okraji, uvnitr tmavy displej.
      return Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: GlassPane(radius: 24, tint: Color(0x99000000), bend: 16),
            ),
          ),
          Padding(padding: pad, child: content),
        ],
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: RetroColors.bezel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RetroColors.border, width: 2),
        boxShadow: [BoxShadow(color: RetroColors.edge, offset: Offset(0, 4))],
      ),
      padding: pad,
      child: content,
    );
  }

  Widget _content(BuildContext context) {
    return Column(
        children: [
          _ChromeTitle(bookMode ? 'LONG PLAY SPOKEN WORD' : 'HIGH FIDELITY SOUND'),
          const SizedBox(height: 5),
          // Nalepky jako na prehravaci z 90. let. Stitek formatu ma pevnou
          // sirku (MP3 i FLAC), takze se rada neposouva.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _Badge('DIGITAL', outlined: true),
              const SizedBox(width: 7),
              _Badge(station?.format ?? 'HIFI', width: 50),
              const SizedBox(width: 7),
              Text(
                bookMode ? 'NWF Book' : 'NWF Pro',
                style: RetroText.sticker(12, color: RetroColors.screenDim, weight: FontWeight.w600, spacing: -0.1),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: [...previous, if (current != null) current],
                    ),
                    child: showAlt && altVisual != null
                        ? KeyedSubtree(key: const ValueKey('visual'), child: altVisual!)
                        : KeyedSubtree(
                            key: const ValueKey('art'),
                            child: _Artwork(art: station?.artPath ?? artOverride),
                          ),
                  ),
                  const IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _DotMaskPainter()))),
                  const IgnorePointer(child: _Vignette()),
                  // Sum naskoci okamzite (zakryje novou stanici), mizi stejne
                  // dlouho jako zvukovy sum, kdyz stanice vyplouva. Kazde ladeni
                  // ma vlastni profil, proto klic podle profilu.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 60),
                    reverseDuration: tuneProfile.noiseOut,
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: [...previous, if (current != null) current],
                    ),
                    child: tuning
                        ? _TuningNoise(key: ObjectKey(tuneProfile), variant: tuneProfile.variant, signal: signal)
                        // Vlastni klic: pri rychlem prepinani tu dva klidove stavy
                        // docasne byvaji najednou.
                        : SizedBox.expand(key: ValueKey(('klid', identityHashCode(tuneProfile)))),
                  ),
                  if (station == null) _NoSignal(onTap: emptyAction, title: emptyTitle, hint: emptyHint ?? tr('Klepni a přidej první rádia')),
                  // U radia je stav ZIVE v panelu dole a kontrolka ON AIR nahore,
                  // na obrazku zustava jen kapitola u audioknih.
                  if (station != null && bookMode)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _LiveTag(onAir: onAir, label: chapterTag),
                    ),
                  if (station != null && !bookMode)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: _InfoBox(
                        width: 96,
                        child: Text(
                          'FM ${station!.frequency}',
                          textAlign: TextAlign.center,
                          style: RetroText.mono(18, color: RetroColors.screenText),
                        ),
                      ),
                    ),
                  if (station != null && !bookMode && onToggleAlt != null)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _ArtToggle(visual: showAlt, onTap: onToggleAlt!),
                    ),
                  if (station != null && showAlt && cornerAction != null)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: cornerAction!,
                    ),
                  IgnorePointer(
                    child: Center(
                    child: AnimatedOpacity(
                      opacity: tuning ? 1 : 0,
                      duration: const Duration(milliseconds: 500),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        color: Colors.black.withValues(alpha: 0.7),
                        child: Text(tr('LADÍM STANICI…'), style: RetroText.mono(24, color: RetroColors.screenText)),
                      ),
                    ),
                  ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          // Spodni lista: vlevo prepinac NORMAL / NONSTOP, vpravo hodiny.
          SizedBox(
            height: 24,
            child: Row(
              children: [
                if (nonStop != null)
                  _NonStopSwitch(on: nonStop!, onTap: onNonStop)
                else
                  Text('BOOKMARK MEMORY', style: RetroText.condensed(13, color: RetroColors.screenDim, spacing: 1.2)),
                const SizedBox(width: 8),
                const Expanded(child: _Stripes()),
                const SizedBox(width: 8),
                const _Clock(),
              ],
            ),
          ),
        ],
    );
  }
}

/// Prepinac vlevo nahore na displeji: obrazek alba / vizualizace.
class _ArtToggle extends StatelessWidget {
  const _ArtToggle({required this.visual, required this.onTap});
  final bool visual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget half(IconData icon, bool lit) => AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 34,
          height: 23,
          alignment: Alignment.center,
          color: lit ? RetroColors.screenText : const Color(0x00000000),
          child: Icon(icon, size: 16, color: lit ? Colors.black : RetroColors.screenFaint),
        );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        height: 26,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          border: Border.all(color: RetroColors.screenFaint, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            half(Icons.image_rounded, !visual),
            half(Icons.auto_awesome_rounded, visual),
          ],
        ),
      ),
    );
  }
}

/// Maly ramecek s pevnou sirkou (frekvence, stav).
class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.width, required this.child, this.borderColor});
  final double width;
  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        border: Border.all(color: borderColor ?? RetroColors.screenFaint, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: child,
    );
  }
}

/// Prepinac NORMAL / NONSTOP s pevnou sirkou obou polovin.
class _NonStopSwitch extends StatelessWidget {
  const _NonStopSwitch({required this.on, this.onTap});
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget half(String label, bool lit, Color color) => AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 70,
          alignment: Alignment.center,
          color: lit ? color : Colors.transparent,
          child: Text(label, style: RetroText.mono(16, color: lit ? RetroColors.bezel : RetroColors.screenFaint)),
        );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: RetroColors.screenDim, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            half(tr('NORMÁL'), !on, RetroColors.screenText),
            Container(width: 1, color: RetroColors.screenDim),
            half('NONSTOP', on, RetroColors.amber),
          ],
        ),
      ),
    );
  }
}

/// Mistni cas v ramecku vpravo dole na displeji.
class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late Timer _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      final n = DateTime.now();
      if (n.minute != _now.minute || n.second % 2 != _now.second % 2) setState(() => _now = n);
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = _now.hour.toString().padLeft(2, '0');
    final m = _now.minute.toString().padLeft(2, '0');
    // Dvojtecka jemne "dycha" jako na starem budiku, cisla stoji na miste.
    final colon = _now.second.isEven ? ':' : ' ';
    return Container(
      width: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: RetroColors.screenDim, width: 1), borderRadius: BorderRadius.circular(4)),
      child: Text('$h$colon$m', style: RetroText.mono(18, color: RetroColors.screenText)),
    );
  }
}

/// Nalepka jako na prehravaci z 90. let: obrysova "pilulka" nebo plny stitek.
/// Sirka podle textu (nic se neorizne), u stitku formatu pevna.
class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.outlined = false, this.width});
  final String label;
  final bool outlined;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final c = RetroColors.screenDim;
    return Container(
      width: width,
      height: 18,
      padding: EdgeInsets.symmetric(horizontal: width == null ? 8 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: outlined ? null : c,
        borderRadius: BorderRadius.circular(outlined ? 9 : 2.5),
        border: Border.all(color: c, width: 1.4),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: RetroText.sticker(11, color: outlined ? c : const Color(0xFF0A0A0A), spacing: 0.3),
      ),
    );
  }
}

/// Nadpis displeje: tucne sikme pismo s tmavym obrysem a lesklou
/// chromovou vyplni, jako potisk na prehravaci z 90. let.
class _ChromeTitle extends StatelessWidget {
  const _ChromeTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final base = RetroText.heavy(17, spacing: 1.4);
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(-0.22),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Stack(
          children: [
            // Obrys
            Text(
              text,
              style: base.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3.2
                  ..strokeJoin = StrokeJoin.round
                  ..color = const Color(0xFF000000),
              ),
            ),
            // Lesk: svetla nahore, tmavsi pruh uprostred, svetla dole
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  RetroColors.screenText,
                  Color.lerp(RetroColors.screenText, RetroColors.screenDim, 0.2)!,
                  RetroColors.screenDim,
                  RetroColors.screenText,
                ],
                stops: const [0.0, 0.45, 0.55, 1.0],
              ).createShader(r),
              child: Text(text, style: base.copyWith(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stripes extends StatelessWidget {
  const _Stripes();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        3,
        (_) => Container(height: 1.2, margin: const EdgeInsets.symmetric(vertical: 1.2), color: RetroColors.screenFaint),
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.art});
  final String? art;

  @override
  Widget build(BuildContext context) {
    final art = this.art;
    if (art == null) return const _ArtPlaceholder();
    final file = File(art);
    Widget errorBox(BuildContext _, Object __, StackTrace? ___) => const _ArtPlaceholder();

    // Cely obrazek se vejde (nic se neorizne). Prazdne misto kolem vyplni
    // rozmazana a ztmavena kopie tehoz obrazku, jako u prehravacu hudby.
    return Stack(
      key: ValueKey(art),
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28, tileMode: TileMode.clamp),
          child: Image.file(
            file,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: 240,
            errorBuilder: errorBox,
          ),
        ),
        Container(color: Colors.black.withValues(alpha: 0.35)),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Center(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 6))],
              ),
              child: Image.file(
                file,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                cacheWidth: 1000,
                filterQuality: FilterQuality.medium,
                errorBuilder: errorBox,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kdyz soubor nema obrazek: tlumena "reproduktorova" plocha s logem.
class _ArtPlaceholder extends StatelessWidget {
  const _ArtPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [Color(0xFF3A3431), Color(0xFF1C1918)],
          radius: 0.9,
        ),
      ),
      alignment: Alignment.center,
      child: Transform.rotate(
        angle: -0.12,
        child: Text(
          'Nightwave',
          style: RetroText.script(56, color: RetroColors.teal.withValues(alpha: 0.85)).copyWith(
            shadows: const [Shadow(color: Colors.black, offset: Offset(3, 3), blurRadius: 2)],
          ),
        ),
      ),
    );
  }
}

/// Bodova maska: tmave tecky v mrizce, jako by se na obraz koukalo pres sitko.
class _DotMaskPainter extends CustomPainter {
  const _DotMaskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 3.4;
    final pts = <double>[];
    for (double y = 0; y < size.height; y += step) {
      final odd = ((y / step).round()).isOdd;
      for (double x = odd ? step / 2 : 0; x < size.width; x += step) {
        pts
          ..add(x)
          ..add(y);
      }
    }
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawRawPoints(ui.PointMode.points, Float32List.fromList(pts), paint);

    // Jemne vodorovne radky (scanlines).
    final line = Paint()..color = Colors.black.withValues(alpha: 0.12);
    for (double y = 0; y < size.height; y += 2.0) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 0.8), line);
    }
  }

  @override
  bool shouldRepaint(covariant _DotMaskPainter oldDelegate) => false;
}

class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.55)],
            stops: const [0.6, 1.0],
            radius: 0.95,
          ),
        ),
      ),
    );
  }
}

class _LiveTag extends StatelessWidget {
  const _LiveTag({required this.onAir, this.label});
  final bool onAir;

  /// Vlastni text (napr. "KAPITOLA 3/12"), jinak LIVE / OFF AIR.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = onAir ? RetroColors.red : RetroColors.screenDim;
    return _InfoBox(
      // Pevna sirka: LIVE i OFF AIR stoji porad na stejnem miste. U kapitoly
      // podle poctu znaku, aby se vesla i treba 61/63.
      // (cinske znaky jsou skoro dvakrat sirsi).
      width: label != null ? label!.runes.fold<double>(36, (w, r) => w + (r > 0x2e80 ? 17.5 : 9.7)) : 96,
      borderColor: onAir ? RetroColors.red : RetroColors.screenFaint,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: onAir ? RetroColors.red : RetroColors.screenFaint,
              boxShadow: onAir ? [BoxShadow(color: RetroColors.red, blurRadius: 6)] : null,
            ),
          ),
          const SizedBox(width: 7),
          Text(label ?? (onAir ? 'LIVE' : 'OFF AIR'), style: RetroText.mono(17, color: color)),
        ],
      ),
    );
  }
}

class _NoSignal extends StatelessWidget {
  const _NoSignal({this.onTap, required this.title, required this.hint});
  final VoidCallback? onTap;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _StaticNoise(opacity: 0.55),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.black.withValues(alpha: 0.8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: RetroText.title(26, color: RetroColors.screenText)),
                  const SizedBox(height: 6),
                  Text(hint, style: RetroText.mono(20, color: RetroColors.screenDim)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sum pri ladeni. Kdyz se na okamzik chyti signal stanice, sum zeslabne
/// a skrz nej prosvitne obraz, presne ve chvili, kdy probleskne i zvuk.
class _TuningNoise extends StatelessWidget {
  const _TuningNoise({super.key, required this.variant, this.signal});
  final int variant;
  final ValueListenable<double>? signal;

  @override
  Widget build(BuildContext context) {
    final noise = _StaticNoise(opacity: 1, variant: variant);
    final signal = this.signal;
    if (signal == null) return noise;
    return ValueListenableBuilder<double>(
      valueListenable: signal,
      child: noise,
      builder: (context, v, child) => AnimatedOpacity(
        opacity: 1 - 0.55 * v.clamp(0.0, 1.0),
        duration: const Duration(milliseconds: 90),
        child: child,
      ),
    );
  }
}

/// Animovany televizni sum. Varianty: 0 zrneni, 1 rolujici tmavy pruh
/// (ujizdejici obraz), 2 vodorovne cary ruseni.
class _StaticNoise extends StatefulWidget {
  const _StaticNoise({super.key, this.opacity = 0.9, this.variant = 0});
  final double opacity;
  final int variant;

  @override
  State<_StaticNoise> createState() => _StaticNoiseState();
}

class _StaticNoiseState extends State<_StaticNoise> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _rnd = Random();
  int _frame = 0;
  Duration _last = Duration.zero;

  // Rolujici pruh: rychlost a smer jsou pri kazdem ladeni jine.
  late final double _rollSpeed = (5 + _rnd.nextDouble() * 9) * (_rnd.nextDouble() < 0.75 ? 1 : -1);
  late final double _rollStart = _rnd.nextDouble();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      // cca 20 snimku za sekundu staci a setri baterii
      if (elapsed - _last > const Duration(milliseconds: 50)) {
        _last = elapsed;
        setState(() => _frame++);
      }
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: widget.opacity,
        child: CustomPaint(
          painter: _NoisePainter(
            _frame,
            variant: widget.variant,
            roll: _rollStart + _frame * _rollSpeed / 300,
          ),
        ),
      ),
    );
  }
}

class _NoisePainter extends CustomPainter {
  _NoisePainter(this.seed, {this.variant = 0, this.roll = 0});
  final int seed;
  final int variant;

  /// Poloha rolujiciho pruhu (cela cast = kolik obrazovek uz ujel).
  final double roll;

  static const _levels = [Color(0xFF111111), Color(0xFF555555), Color(0xFF999999), Color(0xFFDDDDDD)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF222222));
    final rnd = Random(seed);
    const cell = 4.0;
    final buckets = List.generate(_levels.length, (_) => <double>[]);
    for (double y = cell / 2; y < size.height; y += cell) {
      // obcas svetlejsi pruh jako u spatneho signalu
      final band = rnd.nextDouble() < 0.04 ? 1 : 0;
      for (double x = cell / 2; x < size.width; x += cell) {
        final lvl = min(_levels.length - 1, rnd.nextInt(_levels.length) + band);
        buckets[lvl]
          ..add(x)
          ..add(y);
      }
    }
    for (var i = 0; i < _levels.length; i++) {
      final paint = Paint()
        ..color = _levels[i]
        ..strokeWidth = cell
        ..strokeCap = StrokeCap.square;
      canvas.drawRawPoints(ui.PointMode.points, Float32List.fromList(buckets[i]), paint);
    }

    if (variant == 1) {
      // Tmavy pruh, ktery pomalu projizdi obrazem (ujizdejici synchronizace).
      final bandH = size.height * 0.22;
      final t = roll - roll.floorToDouble();
      final y = t * (size.height + bandH) - bandH;
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, bandH),
        Paint()..color = const Color(0x8C000000),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, y - 3, size.width, 3),
        Paint()..color = const Color(0x59FFFFFF),
      );
    } else if (variant == 2) {
      // Vodorovne cary ruseni na nahodnych radcich.
      final lines = 2 + rnd.nextInt(4);
      for (var k = 0; k < lines; k++) {
        final y = (rnd.nextDouble() * size.height / cell).floorToDouble() * cell;
        final h = cell * (1 + rnd.nextInt(3));
        final x0 = rnd.nextDouble() < 0.5 ? 0.0 : rnd.nextDouble() * size.width * 0.6;
        final a = 0.35 + rnd.nextDouble() * 0.45;
        canvas.drawRect(
          Rect.fromLTWH(x0, y, size.width - x0, h),
          Paint()..color = Color.fromRGBO(235, 235, 235, a),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NoisePainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.variant != variant || oldDelegate.roll != roll;
}
