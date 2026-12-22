import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/plat.dart';

/// Naklon telefonu (-1 az 1 v obou osach) pro odlesky chromu a skla.
///
/// Snimac bezi 50x za vterinu a hodnota se dopocitava v kazdem snimku
/// obrazovky (60 nebo 120 Hz), takze odlesk plyne hladce a bez zpozdeni.
/// Bezi jen u skinu, ktere odlesky pouzivaji, at se setri baterie.
class Tilt {
  static final ValueNotifier<Offset> value = ValueNotifier(Offset.zero);
  static StreamSubscription<AccelerometerEvent>? _sub;
  static Ticker? _ticker;
  static Offset _target = Offset.zero;

  static bool _pointer = false;

  /// Mac a Windows: misto naklonu poloha mysi v okne (-1 az 1).
  static void point(double x, double y) {
    if (!_pointer) return;
    _aim(Offset(x.clamp(-1.0, 1.0), y.clamp(-1.0, 1.0)));
  }

  static void setActive(bool on) {
    if (Plat.desktop) {
      _pointer = on;
      if (!on) value.value = Offset.zero;
      return;
    }
    if (on && _sub == null) {
      try {
        _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen(_onEvent, onError: (Object _) {});
      } catch (_) {}
    } else if (!on && _sub != null) {
      _sub!.cancel();
      _sub = null;
      _ticker?.stop();
      _target = Offset.zero;
      value.value = Offset.zero;
    }
  }

  static void _onEvent(AccelerometerEvent e) {
    // Gravitace v m/s2: x doleva/doprava, y nahoru/dolu. Bezne drzeni
    // v ruce (y kolem -6.5) je stred.
    // Android ma opacna znamenka nez iPhone.
    final k = Plat.android ? -1.0 : 1.0;
    _aim(Offset(
      (k * e.x / 5.5).clamp(-1.0, 1.0),
      ((k * e.y + 6.5) / 5.5).clamp(-1.0, 1.0),
    ));
  }

  static void _aim(Offset to) {
    _target = to;
    final t = _ticker ??= Ticker(_tick, debugLabel: 'tilt');
    if (!t.isActive) t.start();
  }

  /// Kazdy snimek obrazovky: plynuly dojezd k posledni namerene hodnote.
  static void _tick(Duration _) {
    final cur = value.value;
    final diff = _target - cur;
    if (diff.distance < 0.0015) {
      value.value = _target;
      _ticker?.stop();
      return;
    }
    value.value = cur + diff * 0.32;
  }
}
