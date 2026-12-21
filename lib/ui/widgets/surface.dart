import 'package:flutter/material.dart';

import '../theme.dart';
import '../tilt.dart';
import 'glass.dart';

/// Povrch tlacitka nebo panelu podle skinu:
/// * plochy: barva, okraj a tvrdy stin,
/// * chrom: lesteny kov, odlesky se pri naklonu telefonu plynule posouvaji,
/// * Liquid Glass: sklo s lomem svetla na okraji (shader).
///
/// U chromu a skla se pri naklonu prekresluje jen pozadi plochy ve vlastni
/// vrstve (RepaintBoundary), ne text a ikony nad nim.
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.color,
    this.radius = 8,
    this.borderWidth = 2,
    this.depth = 4,
    this.padding,
    this.width,
    this.height,
    this.glow,
  });

  final Widget child;

  /// Rozsvicena barva (akcent). Bez ni je to bezny povrch skinu.
  final Color? color;
  final double radius;
  final double borderWidth;

  /// Vyska tvrdeho stinu pod tlacitkem.
  final double depth;
  final EdgeInsets? padding;
  final double? width;
  final double? height;

  /// Barevna zare kolem (napr. rozsvicene tlacitko).
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final finish = RetroColors.finish;
    if (finish == Finish.chrome) {
      return _layered(
        CustomPaint(painter: _ChromePainter(radius: radius, accent: color)),
        radius,
        [
          if (depth > 0) BoxShadow(color: const Color(0xFF2A2E34), offset: Offset(0, depth)),
          if (glow != null) BoxShadow(color: glow!.withValues(alpha: 0.35), blurRadius: 12),
        ],
      );
    }
    if (finish == Finish.glass) {
      // Apple pouziva vyrazne zaoblene tvary, proto vetsi polomer.
      final r = radius + 8;
      return _layered(
        GlassPane(
          radius: r,
          tint: color != null ? color!.withValues(alpha: 0.42) : const Color(0x0DFFFFFF),
        ),
        r,
        [
          const BoxShadow(color: Color(0x3D000000), blurRadius: 18, offset: Offset(0, 6)),
          if (glow != null) BoxShadow(color: glow!.withValues(alpha: 0.45), blurRadius: 18),
        ],
      );
    }
    return _flat();
  }

  Widget _flat() {
    final r = BorderRadius.circular(radius);
    return Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? RetroColors.panel,
        borderRadius: r,
        boxShadow: [
          if (depth > 0) BoxShadow(color: RetroColors.edge, offset: Offset(0, depth)),
          if (glow != null) BoxShadow(color: glow!.withValues(alpha: 0.25), blurRadius: 14),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: RetroColors.border, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  /// Stin (staticky), pozadi ve vlastni vrstve (prekresluje se pri naklonu)
  /// a obsah nad nim, orezany do tvaru plochy.
  Widget _layered(Widget background, double r, List<BoxShadow> shadows) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (shadows.isNotEmpty)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(r), boxShadow: shadows),
              ),
            ),
          Positioned.fill(child: RepaintBoundary(child: background)),
          ClipRRect(
            borderRadius: BorderRadius.circular(r),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ],
      ),
    );
  }
}

/// Chrom: zakladni kovovy prechod, pres nej svetle pruhy odlesku, ktere
/// se posouvaji s naklonem, a lisovana hrana (svetla nahore, tmava dole).
/// Prekresluje se primo z [Tilt.value] bez prestavby widgetu.
class _ChromePainter extends CustomPainter {
  _ChromePainter({required this.radius, required this.accent}) : super(repaint: Tilt.value);

  final double radius;
  final Color? accent;

  static const _steel = [Color(0xFFF2F5F9), Color(0xFFC3C9D2), Color(0xFF8A929D), Color(0xFFB9C0C9), Color(0xFFE3E7ED)];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final t = Tilt.value.value;

    // Zaklad: svisly kovovy prechod (u akcentu barevny eloxovany kov).
    final a = accent;
    final base = a == null
        ? _steel
        : [
            Color.lerp(a, Colors.white, 0.55)!,
            a,
            Color.lerp(a, Colors.black, 0.35)!,
            Color.lerp(a, Colors.black, 0.1)!,
            Color.lerp(a, Colors.white, 0.35)!,
          ];
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: base,
          stops: const [0.0, 0.42, 0.52, 0.62, 1.0],
        ).createShader(rect),
    );

    // Odlesky: dva sikme svetle pruhy, posouvaji se s naklonem telefonu.
    final shift = t.dx * 0.9 + t.dy * 0.45;
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment(-1.6 + shift, -1.0),
          end: Alignment(1.6 + shift, 1.0),
          colors: const [
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x8CFFFFFF),
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x47FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: const [0.0, 0.30, 0.36, 0.43, 0.56, 0.61, 0.68],
        ).createShader(rect),
    );
    canvas.restore();

    // Lisovana hrana: svetla vlevo nahore, tmava vpravo dole.
    final edge = rrect.deflate(1.0);
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE6FFFFFF), Color(0x40FFFFFF), Color(0x662A2E34), Color(0xCC2A2E34)],
          stops: [0.0, 0.45, 0.55, 1.0],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFF3B4048),
    );
  }

  @override
  bool shouldRepaint(covariant _ChromePainter old) => old.radius != radius || old.accent != accent;
}
