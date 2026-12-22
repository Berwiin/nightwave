import 'package:flutter/material.dart';

/// Jeden radek textu. Kdyz se nevejde, pomalu jede zprava doleva porad
/// dokola: chvili postoji na zacatku, projede cely a navaze znovu.
class MarqueeText extends StatefulWidget {
  const MarqueeText(this.text, {super.key, required this.style, this.speed = 42, this.gap = 56});

  final String text;
  final TextStyle style;

  /// Rychlost v bodech za sekundu (kolem 4 pismen, da se v klidu cist).
  final double speed;

  /// Mezera mezi koncem a dalsim opakovanim.
  final double gap;

  static const hold = Duration(milliseconds: 1800);

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  double _run = 0;

  /// Nastavi delku jednoho kola. Bezici animace se kvuli prekresleni
  /// (kazda zmena v aplikaci) nesmi vracet na zacatek.
  void _setup(double run) {
    if (run == _run) return;
    _run = run;
    if (run == 0) {
      _c.stop();
      _c.value = 0;
      return;
    }
    _c.duration = MarqueeText.hold + Duration(milliseconds: (run / widget.speed * 1000).round());
    _c.value = 0;
    _c.repeat();
  }

  @override
  void didUpdateWidget(covariant MarqueeText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _run = -1; // novy text od zacatku
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return LayoutBuilder(builder: (context, c) {
      final tp = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = tp.width.ceilToDouble();
      final h = tp.height;
      tp.dispose();
      final fits = w <= c.maxWidth + 0.5;
      _setup(fits || still ? 0 : w + widget.gap);
      final line = Text(widget.text, maxLines: 1, softWrap: false, overflow: TextOverflow.visible, style: widget.style);
      if (fits || still) {
        return Text(widget.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: widget.style);
      }
      final run = _run;
      final wait = MarqueeText.hold.inMilliseconds / _c.duration!.inMilliseconds;
      final edge = (14 / c.maxWidth).clamp(0.0, 0.2);
      return RepaintBoundary(
        child: SizedBox(
          width: c.maxWidth,
          height: h,
          child: AnimatedBuilder(
            animation: _c,
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: 0,
              maxWidth: double.infinity,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: w, child: line),
                  SizedBox(width: widget.gap),
                  ExcludeSemantics(child: SizedBox(width: w, child: line)),
                ],
              ),
            ),
            builder: (context, child) {
              final f = _c.value <= wait ? 0.0 : (_c.value - wait) / (1 - wait);
              final dx = f * run;
              // Okraje se do ztracena, vlevo jen kdyz text opravdu jede.
              final left = (dx / 14).clamp(0.0, 1.0) * ((run - dx) / 14).clamp(0.0, 1.0);
              return ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 1 - left),
                    Colors.white,
                    Colors.white,
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: [0, edge, 1 - edge, 1],
                ).createShader(r),
                child: ClipRect(child: Transform.translate(offset: Offset(-dx, 0), child: child)),
              );
            },
          ),
        ),
      );
    });
  }
}
