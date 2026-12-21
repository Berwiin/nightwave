import 'package:flutter/services.dart';

/// Stav hovoru z iOS: incoming, outgoing, connected, ended.
class CallObserver {
  static const _channel = EventChannel('nightwave/calls');

  /// Proud zmen hovoru. Na platformach bez podpory nic nevysle.
  static Stream<String> get events => _channel
      .receiveBroadcastStream()
      .map((e) => e.toString())
      .handleError((Object _) {});
}
