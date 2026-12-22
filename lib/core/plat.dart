import 'dart:io';

/// Na cem aplikace bezi a co tam jde.
class Plat {
  static final ios = Platform.isIOS;
  static final android = Platform.isAndroid;
  static final mac = Platform.isMacOS;
  static final windows = Platform.isWindows;
  static final phone = ios || android;
  static final desktop = !phone;

  /// Zive aktivity a Dynamic Island ma jen iPhone. Na Androidu je totez
  /// v oznameni s prehravacem.
  static final liveActivities = ios;

  /// Otevre slozku v Finderu / Pruzkumniku.
  static Future<void> openFolder(String path) =>
      Process.run(windows ? 'explorer' : (mac ? 'open' : 'xdg-open'), [path]);

  /// Ukaze soubor ve Finderu / Pruzkumniku.
  static Future<void> reveal(String path) => windows
      ? Process.run('explorer', ['/select,$path'])
      : Process.run('open', ['-R', path]);
}
