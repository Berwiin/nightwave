import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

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

  static void setActive(bool on) {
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
    _target = Offset(
      (e.x / 5.5).clamp(-1.0, 1.0),
      ((e.y + 6.5) / 5.5).clamp(-1.0, 1.0),
    );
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
