import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'src/windows.dart';

/// Rozbor zvukoveho souboru v nativnim kodu (iOS: AVAssetReader + vDSP,
/// Android: MediaCodec, Windows: Media Foundation). Vysledek se zapise do souboru [out]:
///
///   hlavicka 8 bajtu: 'NWV1', fps, pocet pasem, 0, 0
///   pak pro kazdy snimek: hlasitost L, hlasitost R, pasma spektra
///   (vse jako bajt 0..255).
class AudioAnalyzer {
  static const _channel = MethodChannel('nightwave/analyzer');

  static Future<bool> analyze({required String path, required String out, int fps = 25}) async {
    try {
      if (Platform.isWindows) return await WindowsNative.analyze(path, out, fps);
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
      if (Platform.isWindows) return await WindowsNative.convert(path, out, bitrate);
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
      if (Platform.isWindows) return await WindowsNative.durations(paths);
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

  /// Zmeni ikonu aplikace (null = vychozi). iPhone a Android ikonu na plose,
  /// Mac a Windows ikonu v Docku / na hlavnim panelu, dokud aplikace bezi
  /// (proto potrebuji primo obrazek [png] a po startu ho nastavit znovu).
  static Future<bool> setIcon(String? name, {Uint8List? png}) async {
    try {
      if (Platform.isWindows) return WindowsNative.setIcon(png);
      return await _channel.invokeMethod<bool>('setIcon', {'name': name, 'png': png}) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Mac a Windows: okno pres celou obrazovku a zpet.
  static Future<void> setFullScreen(bool on) async {
    try {
      if (Platform.isWindows) return WindowsNative.setFullScreen(on);
      if (Platform.isMacOS) await _channel.invokeMethod<void>('fullScreen', {'on': on});
    } catch (_) {}
  }

  /// Android: cesta ke slozce Nightwave v ulozisti telefonu, "" kdyz k ni
  /// aplikace jeste nema povoleny pristup, null kdyz to neni potreba.
  static Future<String?> storage() async {
    try {
      return await _channel.invokeMethod<String>('storage');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openStorageSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openStorageSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Windows: multimedialni klavesy ('play', 'pause', 'next', 'prev').
  static bool mediaKeysInit(void Function(String command) onCommand) {
    if (!Platform.isWindows) return false;
    try {
      return WindowsNative.mediaInit(onCommand);
    } catch (_) {
      return false;
    }
  }

  static void mediaKeysUpdate({required String title, required String artist, required bool playing}) {
    if (!Platform.isWindows) return;
    try {
      WindowsNative.mediaUpdate(title, artist, playing);
    } catch (_) {}
  }
}
