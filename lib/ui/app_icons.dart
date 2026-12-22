import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/plat.dart';

/// Jedna ikona aplikace. [iosName] je nazev sady ikon v Xcode
/// (null = vychozi ikona).
class AppIconOption {
  const AppIconOption(this.id, this.name, this.iosName, {this.container = false});
  final String id;
  final String name;
  final String? iosName;
  final bool container;

  String get asset => 'assets/icon/alt/$id.png';
}

/// Vyber ikony aplikace na plose telefonu.
class AppIcons {
  static const all = [
    AppIconOption('nightwave', 'Nightwave', null),
    AppIconOption('ember', 'Nightwave Žár', 'AppIcon-Ember'),
    AppIconOption('emerald', 'Nightwave Smaragd', 'AppIcon-Emerald'),
    AppIconOption('glacier', 'Nightwave Ledovec', 'AppIcon-Glacier'),
    AppIconOption('twilight', 'Nightwave Soumrak', 'AppIcon-Twilight'),
    AppIconOption('miami', 'Nightwave Miami', 'AppIcon-Miami'),
    AppIconOption('amber', 'Nightwave Jantar', 'AppIcon-Amber'),
    AppIconOption('chrome', 'Nightwave Chrom', 'AppIcon-Chrome'),
    AppIconOption('box_rust', 'Kontejner rezavý', 'AppIcon-BoxRust', container: true),
    AppIconOption('box_blue', 'Kontejner modrý', 'AppIcon-BoxBlue', container: true),
    AppIconOption('box_orange', 'Kontejner oranžový', 'AppIcon-BoxOrange', container: true),
    AppIconOption('box_green', 'Kontejner zelený', 'AppIcon-BoxGreen', container: true),
  ];

  static final ValueNotifier<String> current = ValueNotifier('nightwave');

  static AppIconOption byId(String id) => all.firstWhere((o) => o.id == id, orElse: () => all.first);

  /// Zjisti, jaka ikona je prave nastavena.
  static Future<void> load() async {
    if (Plat.desktop) {
      // Pocitac si ikonu nepamatuje, po startu se nastavi znovu.
      final o = byId((await SharedPreferences.getInstance()).getString('appIcon') ?? 'nightwave');
      if (o.id != current.value) await set(o);
      return;
    }
    final name = await AudioAnalyzer.getIcon();
    current.value = all.firstWhere((o) => o.iosName == name, orElse: () => all.first).id;
  }

  static Future<bool> set(AppIconOption o) async {
    Uint8List? png;
    if (Plat.desktop && o.iosName != null) {
      png = (await rootBundle.load(o.asset)).buffer.asUint8List();
    }
    final ok = await AudioAnalyzer.setIcon(o.iosName, png: png);
    if (ok) {
      current.value = o.id;
      if (Plat.desktop) await (await SharedPreferences.getInstance()).setString('appIcon', o.id);
    }
    return ok;
  }
}
