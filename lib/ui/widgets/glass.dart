import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../theme.dart';
import '../tilt.dart';

/// Sdilene veci pro Liquid Glass: shader a obrazek pozadi.
///
/// Pozadi (rozmazany obal stanice) se jednou vykresli do obrazku. Ten se
/// zobrazi pres celou obrazovku a kazda sklenena plocha z nej v shaderu cte,
/// co je "za ni", vcetne lomu na okrajich. Je to levne a nepotrebuje to
/// drahy BackdropFilter.
class GlassBg {
  static final ValueNotifier<ui.Image?> image = ValueNotifier(null);

  /// Kotva: plocha, ve ktere lezi pozadi. Sklo pocita svou polohu vuci ni.
  static final GlobalKey anchorKey = GlobalKey(debugLabel: 'glassAnchor');

  static ui.FragmentProgram? program;
  static String? _key;

  /// Pozadavek na prekresleni skla (napr. po animaci prepnuti rezimu,
  /// kdy se plochy posunuly, ale jejich vrstvy se neprekreslily).
  static final ValueNotifier<int> repaint = ValueNotifier(0);
  static void nudge() => repaint.value++;

  static Future<void> loadShader() async {
    try {
      program = await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
    } catch (e) {
      debugPrint('Shader skla nelze nacist: $e');
    }
  }

  /// Vykresli pozadi pro danou stanici a velikost obrazovky (jen kdyz se zmenily).
  static Future<void> update(String? artPath, Size size) async {
    if (size.isEmpty || !size.isFinite) return;
    final w = size.width.round();
    final h = size.height.round();
    final key = '$artPath@${w}x$h';
    if (key == _key) return;
    _key = key;

    ui.Image? art;
    if (artPath != null) {
      try {
        final bytes = await File(artPath).readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);
        art = (await codec.getNextFrame()).image;
      } catch (_) {}
    }
    if (key != _key) {
      art?.dispose();
      return; // mezitim prisla novejsi stanice
    }

    final rect = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, const [
          Color(0xFF1B1446),
          Color(0xFF0E2A4A),
          Color(0xFF3A1240),
        ], const [
          0.0,
          0.5,
          1.0,
        ]),
    );
    // Barevne skvrny, aby sklo melo co lamat i bez obalu.
    const blobs = [
      (0.15, 0.20, 0.55, Color(0xFF6A3BFF)),
      (0.90, 0.35, 0.50, Color(0xFFFF5FA2)),
      (0.30, 0.85, 0.60, Color(0xFF00B7C7)),
      (0.85, 0.95, 0.45, Color(0xFFFF9A3C)),
    ];
    for (final (x, y, r, c) in blobs) {
      canvas.drawCircle(
        Offset(x * w, y * h),
        r * w,
        Paint()
          ..color = c.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 70),
      );
    }
    if (art != null) {
      final src = Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble());
      final scale = math.max(w / art.width, h / art.height) * 1.3;
      final dst = Rect.fromCenter(center: rect.center, width: art.width * scale, height: art.height * scale);
      canvas.drawImageRect(
        art,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.low
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40, tileMode: TileMode.clamp),
      );
    }
    canvas.drawRect(rect, Paint()..color = const Color(0x38000000));
    final picture = rec.endRecording();
    final img = await picture.toImage(w, h);
    picture.dispose();
    art?.dispose();
    if (key != _key) {
      img.dispose();
      return;
    }
    final old = image.value;
    image.value = img;
    // Stary obrazek uvolnit az po dalsim snimku, kdy ho uz nikdo nekresli.
    SchedulerBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }
}

/// Pozadi cele obrazovky u Liquid Glass. U ostatnich skinu jen barva.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.artPath, required this.child});
  final String? artPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (RetroColors.finish != Finish.glass) {
      return ColoredBox(color: RetroColors.bg, child: child);
    }
    return LayoutBuilder(builder: (context, c) {
      final size = c.biggest;
      SchedulerBinding.instance.addPostFrameCallback((_) => GlassBg.update(artPath, size));
      return Stack(
        key: GlassBg.anchorKey,
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder<ui.Image?>(
            valueListenable: GlassBg.image,
            builder: (context, img, _) => img == null
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1B1446), Color(0xFF0E2A4A), Color(0xFF3A1240)],
                      ),
                    ),
                  )
                : RawImage(image: img, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          ),
          child,
        ],
      );
    });
  }
}

/// Sklenena plocha (jen pozadi, obsah se kresli nad ni). Davejte ji do
/// RepaintBoundary, at se pri naklonu prekresluje jen ona. Stin se kresli
/// zvlast (staticky), aby se pri kazdem snimku nerozmazaval znovu.
class GlassPane extends LeafRenderObjectWidget {
  const GlassPane({super.key, required this.radius, required this.tint, this.bend = 12});

  final double radius;

  /// Barva zabarveni skla (alfa = sila).
  final Color tint;

  /// Sila lomu na okraji v px.
  final double bend;

  @override
  RenderGlassPane createRenderObject(BuildContext context) =>
      RenderGlassPane(radius: radius, tint: tint, bend: bend);

  @override
  void updateRenderObject(BuildContext context, RenderGlassPane renderObject) {
    renderObject
      ..radius = radius
      ..tint = tint
      ..bend = bend;
  }
}

class RenderGlassPane extends RenderBox {
  RenderGlassPane({required double radius, required Color tint, required double bend})
      : _radius = radius,
        _tint = tint,
        _bend = bend;

  double _radius;
  Color _tint;
  double _bend;

  set radius(double v) {
    if (v == _radius) return;
    _radius = v;
    markNeedsPaint();
  }

  set tint(Color v) {
    if (v == _tint) return;
    _tint = v;
    markNeedsPaint();
  }

  set bend(double v) {
    if (v == _bend) return;
    _bend = v;
    markNeedsPaint();
  }

  final Listenable _repaint = Listenable.merge([Tilt.value, GlassBg.image, GlassBg.repaint]);
  ui.FragmentShader? _shader;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _shader?.dispose();
    _shader = null;
    super.dispose();
  }

  /// Poloha plochy vuci pozadi (null, kdyz plocha neni nad sklenenym pozadim).
  Offset? _origin() {
    final anchor = GlassBg.anchorKey.currentContext?.findRenderObject();
    if (anchor is! RenderBox || !anchor.attached) return null;
    RenderObject? r = parent;
    while (r != null && !identical(r, anchor)) {
      r = r.parent;
    }
    if (r == null) return null;
    return localToGlobal(Offset.zero, ancestor: anchor);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final rect = offset & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(_radius));

    final img = GlassBg.image.value;
    final program = GlassBg.program;
    final origin = _origin();
    if (img == null || program == null || origin == null) {
      // Zalozni vzhled (napr. v nastaveni): prusvitna plocha se svetlym okrajem.
      canvas.drawRRect(rrect, Paint()..color = const Color(0x1FFFFFFF));
      canvas.drawRRect(
        rrect.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0x52FFFFFF),
      );
      return;
    }

    final t = Tilt.value.value;
    final sh = _shader ??= program.fragmentShader();
    sh
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, origin.dx)
      ..setFloat(3, origin.dy)
      ..setFloat(4, img.width.toDouble())
      ..setFloat(5, img.height.toDouble())
      ..setFloat(6, _radius)
      ..setFloat(7, t.dx)
      ..setFloat(8, t.dy)
      ..setFloat(9, _tint.r)
      ..setFloat(10, _tint.g)
      ..setFloat(11, _tint.b)
      ..setFloat(12, _tint.a)
      ..setFloat(13, _bend)
      ..setImageSampler(0, img);

    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.drawRect(Offset.zero & size, Paint()..shader = sh);
    canvas.restore();
  }
}
