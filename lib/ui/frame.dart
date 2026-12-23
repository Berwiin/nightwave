import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/plat.dart';
import 'theme.dart';
import 'tilt.dart';

/// Aplikace je navrzena pro iPhone na vysku. Na mensich Androidech se cela
/// o kousek zmensi, na tabletu, Macu a Windows drzi pomer telefonu a roste
/// s oknem. Pri vizualizaci pres celou obrazovku zabere celou sirku.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});
  final Widget child;

  static final ValueNotifier<bool> full = ValueNotifier(false);

  /// Testy: true = vzdy rozlozeni z telefonu i v sirokem okne.
  static bool forcePhone = false;

  /// Okno na sirku (Mac, Windows, tablet lezici): postranni panel, seznam,
  /// velky displej a dole ovladaci pult. Uzke okno je kompaktni prehravac.
  static bool wideFor(double w, double h) =>
      !Plat.ios && !forcePhone && w >= 760 && w > h * 1.12 && (Plat.desktop || h >= 560);

  static bool isWide(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    return s.width >= 1000 && s.width > s.height * 1.12 && !Plat.ios && !forcePhone;
  }

  @override
  Widget build(BuildContext context) {
    if (Plat.ios) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: full,
      child: child,
      builder: (context, wide, child) => LayoutBuilder(builder: (context, c) {
        final mq = MediaQuery.of(context);
        final w = c.maxWidth;
        final h = c.maxHeight;
        if (w < 1 || h < 1) return const SizedBox.shrink();
        final double s;
        final land = wideFor(w, h);
        if (land) {
          // Obsah se nezvetsuje s oknem, jen se v nem rozlozi. Zmensi se
          // na malem displeji a trochu zvetsi na opravdu velkem.
          final fit = min(w / 1060, (h - mq.padding.vertical) / 640);
          s = fit < 1 ? fit : min(w / 1700, h / 1050).clamp(1.0, 1.7);
        } else if (Plat.phone && w < 600) {
          s = min(1.0, min(w / 360, (h - mq.padding.vertical) / 780));
        } else {
          s = min(w / 430, h / 915).clamp(0.4, 2.0);
        }
        final cw = wide || land ? w / s : min(w / s, forcePhone ? 430.0 : 600.0);
        final ch = h / s;
        EdgeInsets div(EdgeInsets e) => EdgeInsets.fromLTRB(0, e.top / s, 0, e.bottom / s);
        return Listener(
          behavior: HitTestBehavior.translucent,
          // Na pocitaci odlesky chromu a skla sleduji mys misto naklonu.
          onPointerHover:
              Plat.desktop ? (e) => Tilt.point(e.localPosition.dx / w * 2 - 1, e.localPosition.dy / h * 2 - 1) : null,
          child: ColoredBox(
            color: RetroColors.bg,
            child: Center(
              child: SizedBox(
                width: cw * s,
                height: h,
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: cw,
                    height: ch,
                    child: MediaQuery(
                      data: mq.copyWith(
                        size: Size(cw, ch),
                        padding: div(mq.padding) + EdgeInsets.only(top: Plat.desktop ? 8 : 0),
                        viewPadding: div(mq.viewPadding),
                        viewInsets: div(mq.viewInsets),
                      ),
                      child: child!,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Seznamy a posuvniky jdou tahat i mysi.
class AppScroll extends MaterialScrollBehavior {
  const AppScroll();
  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
