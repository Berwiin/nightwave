import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n_de.dart';
import 'l10n_en.dart';
import 'l10n_es.dart';
import 'l10n_fr.dart';
import 'l10n_it.dart';
import 'l10n_pl.dart';
import 'l10n_sk.dart';
import 'l10n_zh.dart';

/// Jazyk aplikace. Texty jsou v kodu cesky, preklady v l10n_XX.dart.
/// Vychozi je jazyk systemu, a kdyz ho aplikace neumi, anglictina.
/// Novy jazyk: soubor s preklady, radek v [texts] a radek v [modes].
class L {
  /// 'system' nebo kod jazyka z [modes].
  static final ValueNotifier<String> mode = ValueNotifier('system');

  /// Jazyk, ktery je prave videt ('cs', 'en', 'de'...).
  static final ValueNotifier<String> lang = ValueNotifier('cs');

  static const texts = <String, Map<String, String>>{
    'cs': {},
    'en': enTexts,
    'de': deTexts,
    'es': esTexts,
    'fr': frTexts,
    'it': itTexts,
    'pl': plTexts,
    'sk': skTexts,
    'zh': zhTexts,
  };

  static const modes = {
    'system': 'Podle systému',
    'cs': 'Čeština',
    'en': 'English',
    'de': 'Deutsch',
    'es': 'Español',
    'fr': 'Français',
    'it': 'Italiano',
    'pl': 'Polski',
    'sk': 'Slovenčina',
    'zh': '简体中文',
  };

  /// Cesky a slovensky maji slozky ceske nazvy, ostatni anglicke.
  static bool get czech => lang.value == 'cs' || lang.value == 'sk';

  /// Desetinna carka (jinak tecka).
  static String decimal(String number) =>
      lang.value == 'en' || lang.value == 'zh' ? number : number.replaceAll('.', ',');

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
    var l = mode.value;
    if (l == 'system') l = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    lang.value = texts.containsKey(l) ? l : 'en';
  }
}

/// Text v jazyku aplikace. {0}, {1}... se nahradi hodnotami z [args].
String tr(String cs, [List<Object?> args = const []]) {
  final l = L.lang.value;
  var s = l == 'cs' ? cs : (L.texts[l]?[cs] ?? enTexts[cs] ?? cs);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}
