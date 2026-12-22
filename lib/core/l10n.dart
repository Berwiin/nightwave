import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n_en.dart';

/// Jazyk aplikace. Texty jsou v kodu cesky, anglicky preklad je v
/// l10n_en.dart. Vychozi je jazyk systemu: cestina a slovencina cesky,
/// vsechno ostatni anglicky.
class L {
  /// 'system', 'cs' nebo 'en'.
  static final ValueNotifier<String> mode = ValueNotifier('system');
  static final ValueNotifier<bool> en = ValueNotifier(false);

  static const modes = {'system': 'Podle systému', 'cs': 'Čeština', 'en': 'English'};

  static Future<void> load() async {
    mode.value = (await SharedPreferences.getInstance()).getString('lang') ?? 'system';
    apply();
  }

  static Future<void> set(String m) async {
    mode.value = m;
    apply();
    await (await SharedPreferences.getInstance()).setString('lang', m);
  }

  static void apply() {
    final sys = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    en.value = mode.value == 'system' ? sys != 'cs' && sys != 'sk' : mode.value == 'en';
  }
}

/// Text v jazyku aplikace. {0}, {1}... se nahradi hodnotami z [args].
String tr(String cs, [List<Object?> args = const []]) {
  var s = L.en.value ? (enTexts[cs] ?? cs) : cs;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}
