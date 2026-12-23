import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Volani audio_analyzer.dll (Windows). Dlouhe operace bezi v jinem isolate.
class WindowsNative {
  static DynamicLibrary _open() => DynamicLibrary.open('audio_analyzer.dll');
  static final DynamicLibrary _lib = _open();

  static Future<bool> analyze(String path, String out, int fps) => Isolate.run(() => using((a) {
        final f = _open().lookupFunction<Int32 Function(Pointer<Utf16>, Pointer<Utf16>, Int32),
            int Function(Pointer<Utf16>, Pointer<Utf16>, int)>('nw_analyze');
        return f(path.toNativeUtf16(allocator: a), out.toNativeUtf16(allocator: a), fps) == 1;
      }));

  static Future<String> convert(String path, String out, int bitrate) => Isolate.run(() => using((a) {
        final f = _open().lookupFunction<Int32 Function(Pointer<Utf16>, Pointer<Utf16>, Int32),
            int Function(Pointer<Utf16>, Pointer<Utf16>, int)>('nw_convert');
        final r = f(path.toNativeUtf16(allocator: a), out.toNativeUtf16(allocator: a), bitrate);
        return const {1: 'ok', 2: 'skip'}[r] ?? 'fail';
      }));

  static Future<List<double>> durations(List<String> paths) => Isolate.run(() => using((a) {
        final f = _open()
            .lookupFunction<Double Function(Pointer<Utf16>), double Function(Pointer<Utf16>)>('nw_duration');
        return [for (final p in paths) f(p.toNativeUtf16(allocator: a))];
      }));

  static bool setIcon(Uint8List? png) => using((a) {
        final f = _lib.lookupFunction<Int32 Function(Pointer<Uint8>, Int32), int Function(Pointer<Uint8>, int)>(
            'nw_set_icon');
        if (png == null) return f(nullptr, 0) == 1;
        final p = a<Uint8>(png.length);
        p.asTypedList(png.length).setAll(0, png);
        return f(p, png.length) == 1;
      });

  static void setFullScreen(bool on) =>
      _lib.lookupFunction<Void Function(Int32), void Function(int)>('nw_full_screen')(on ? 1 : 0);

  static NativeCallable<Void Function(Int32)>? _keys;

  /// Multimedialni klavesy: 'play', 'pause', 'next', 'prev'.
  static bool mediaInit(void Function(String command) onCommand) {
    _keys ??= NativeCallable<Void Function(Int32)>.listener((int b) {
      final c = const {1: 'play', 2: 'pause', 3: 'next', 4: 'prev'}[b];
      if (c != null) onCommand(c);
    });
    final f = _lib.lookupFunction<Int32 Function(Pointer<NativeFunction<Void Function(Int32)>>),
        int Function(Pointer<NativeFunction<Void Function(Int32)>>)>('nw_media_init');
    return f(_keys!.nativeFunction) == 1;
  }

  static void mediaUpdate(String title, String artist, bool playing) => using((a) {
        final f = _lib.lookupFunction<Void Function(Pointer<Utf16>, Pointer<Utf16>, Int32),
            void Function(Pointer<Utf16>, Pointer<Utf16>, int)>('nw_media_update');
        f(title.toNativeUtf16(allocator: a), artist.toNativeUtf16(allocator: a), playing ? 1 : 0);
      });
}
