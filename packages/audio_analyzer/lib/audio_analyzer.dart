import 'package:flutter/services.dart';

/// Rozbor zvukoveho souboru v nativnim kodu (iOS: AVAssetReader + vDSP,
/// Android: MediaCodec). Vysledek se zapise do souboru [out]:
///
///   hlavicka 8 bajtu: 'NWV1', fps, pocet pasem, 0, 0
///   pak pro kazdy snimek: hlasitost L, hlasitost R, pasma spektra
///   (vse jako bajt 0..255).
class AudioAnalyzer {
  static const _channel = MethodChannel('nightwave/analyzer');

  static Future<bool> analyze({required String path, required String out, int fps = 25}) async {
    try {
      final ok = await _channel.invokeMethod<bool>('analyze', {'path': path, 'out': out, 'fps': fps});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Prevede soubor do AAC (M4A). Vraci "ok", "skip" nebo "fail".
  static Future<String> convert({
    required String path,
    required String out,
    required int bitrate,
    bool he = false,
  }) async {
    try {
      final r = await _channel.invokeMethod<String>('convert', {'path': path, 'out': out, 'bitrate': bitrate, 'he': he});
      return r ?? 'fail';
    } catch (_) {
      return 'fail';
    }
  }

  /// Presne delky souboru v sekundach (0 = nejde precist).
  static Future<List<double>> durations(List<String> paths) async {
    if (paths.isEmpty) return const [];
    try {
      final r = await _channel.invokeListMethod<double>('durations', {'paths': paths});
      return r ?? List<double>.filled(paths.length, 0);
    } catch (_) {
      return List<double>.filled(paths.length, 0);
    }
  }

  /// Nazev alternativni ikony aplikace (null = vychozi).
  static Future<String?> getIcon() async {
    try {
      return await _channel.invokeMethod<String>('getIcon');
    } catch (_) {
      return null;
    }
  }

  /// Ziva aktivita (zamcena obrazovka, Dynamic Island) s prubehem prevodu.
  /// [state]: done, total, current, saved, finished. Vraci false, kdyz
  /// zive aktivity nejdou (vypnute v Nastaveni iPhonu, starsi iOS).
  static Future<bool> liveStart({required String kind, required Map<String, Object> state}) async {
    try {
      return await _channel.invokeMethod<bool>('liveStart', {...state, 'kind': kind}) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> liveUpdate(Map<String, Object> state) async {
    try {
      await _channel.invokeMethod<bool>('liveUpdate', state);
    } catch (_) {}
  }

  /// Ukonci zivou aktivitu. S [finalState] jeste chvili ukaze vysledek.
  static Future<void> liveEnd({Map<String, Object>? finalState}) async {
    try {
      await _channel.invokeMethod<bool>(
        'liveEnd',
        finalState == null ? <String, Object>{} : {...finalState, 'show': true},
      );
    } catch (_) {}
  }

  /// Ziva aktivita prehravani: zobrazi nebo aktualizuje. Vraci 1 zobrazeno,
  /// 0 ted nejde (napr. aplikace je na pozadi), -1 uzivatel ji zavrel.
  static Future<int> livePlayerUpdate(Map<String, Object> state) async {
    try {
      return await _channel.invokeMethod<int>('livePlayerUpdate', state) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> livePlayerEnd() async {
    try {
      await _channel.invokeMethod<bool>('livePlayerEnd');
    } catch (_) {}
  }

  /// Tlacitka v zive aktivite: 'toggle', 'next', 'prev'. Odpoved se posle
  /// az po dokonceni [handler], na to ceka akce v iOS.
  static set onLiveCommand(Future<void> Function(String command)? handler) {
    _channel.setMethodCallHandler(handler == null
        ? null
        : (call) async {
            if (call.method == 'liveCommand' && call.arguments is String) {
              await handler(call.arguments as String);
            }
            return null;
          });
  }

  /// Zmeni ikonu aplikace (null = vychozi). iOS pak ukaze kratke upozorneni.
  static Future<bool> setIcon(String? name) async {
    try {
      return await _channel.invokeMethod<bool>('setIcon', {'name': name}) ?? false;
    } catch (_) {
      return false;
    }
  }
}
