import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nightwave/core/app_controller.dart';
import 'package:nightwave/core/l10n.dart';
import 'package:nightwave/core/library.dart';
import 'package:nightwave/core/visual_data.dart';
import 'package:nightwave/main.dart' as nw;
import 'package:nightwave/ui/frame.dart';
import 'package:nightwave/ui/home_screen.dart';
import 'package:nightwave/ui/theme.dart';
import 'package:nightwave/ui/widgets/now_playing.dart';
import 'package:nightwave/ui/widgets/screen_panel.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Snimky do README. Knihovnu vyrobi scripts/demo_library.py.
const shots = String.fromEnvironment('SHOTS');

/// Jazyk snimku, cs nebo en (--dart-define=JAZYK=en).
const lang = String.fromEnvironment('JAZYK', defaultValue: 'cs');
String t(String cs, String en) => lang == 'cs' ? cs : en;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Ukazky', (tester) async {
    Future<void> run(int ms) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    Future<void> shot(String name, {Finder? of, Rect? rect, double width = 2000}) async {
      final r = rect ?? tester.getRect(of ?? find.byType(HomeScreen));
      await tester.runAsync(() async {
        // ignore: invalid_use_of_protected_member
        final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final img = await layer.toImage(r, pixelRatio: width / r.width);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final f = File(p.join(shots, '$name.png'));
        await f.parent.create(recursive: true);
        await f.writeAsBytes(png!.buffer.asUint8List());
      });
      debugPrint('NW ukazka $name $r');
    }

    /// Kratky zaznam: snimky se porizuji v realnem case a ukladaji az potom.
    Future<void> film(String name, {Finder? of, required double width, int frames = 42, int ms = 66}) async {
      final r = tester.getRect(of ?? find.byType(HomeScreen));
      final images = <ui.Image>[];
      final clock = Stopwatch()..start();
      for (var i = 0; i < frames; i++) {
        while (clock.elapsedMilliseconds < i * ms) {
          await tester.pump(const Duration(milliseconds: 8));
        }
        // ignore: invalid_use_of_protected_member
        final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        images.add(layer.toImageSync(r, pixelRatio: width / r.width));
      }
      debugPrint('NW film $name ${clock.elapsedMilliseconds} ms');
      await tester.runAsync(() async {
        await Directory(shots).create(recursive: true);
        for (final (i, img) in images.indexed) {
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          await File(p.join(shots, 'film_${name}_${i.toString().padLeft(2, '0')}.png'))
              .writeAsBytes(png!.buffer.asUint8List());
        }
      });
    }

    final root = Directory(p.join((await getTemporaryDirectory()).path, 'nw ukazky'));
    if (root.existsSync()) root.deleteSync(recursive: true);
    Future<void> put(String asset, List<String> to) async {
      final f = File(p.joinAll([root.path, ...to]));
      f.parent.createSync(recursive: true);
      f.writeAsBytesSync((await rootBundle.load('assets/test/$asset')).buffer.asUint8List());
    }

    final radio = t('Rádia', 'Radio');
    final books = t('Audioknihy', 'Audiobooks');
    final night = t('Noční jízda', 'Night Drive');
    final wave = t('Vlna FM', 'Wave FM');
    for (var i = 1; i <= 5; i++) {
      await put('${lang}_s$i.mp3', [radio, night, 'station $i.mp3']);
    }
    await put('${lang}_s2.mp3', [radio, night, wave, t('001 - Lucie Nova - Světla dálnice.mp3', '001 - Lucy Nova - Highway Lights.mp3')]);
    await put('${lang}_s4.mp3', [radio, night, wave, t('002 - Kapitán Synth - Kazeta z léta.mp3', '002 - Captain Synth - Summer Cassette.mp3')]);
    await put('${lang}_vlna_mix.jpg', [radio, night, wave, 'cover.jpg']);
    await put('ident.mp3', [radio, night, wave, 'DJ & Idents', 'Ident 1.mp3']);
    for (final (n, list) in [
      (t('Itálie', 'Italy'), [4, 1, 3]),
      (t('Na cestu', 'On the Road'), [1, 2, 5, 4]),
      (t('Práce a soustředění', 'Work and Focus'), [3, 5]),
    ]) {
      for (final i in list) {
        await put('${lang}_s$i.mp3', [radio, n, 'station $i.mp3']);
      }
    }
    final forest = t('Tichý les', 'The Quiet Forest');
    for (final (n, cover, ch) in [
      (forest, 'tichy_les', lang == 'cs'
          ? ['První stopa', 'Dům na mýtině', 'Co slyšely stromy', 'Kdo tu byl před námi', 'Mlha', 'Cesta zpátky vede přes most, který už dávno nestojí', 'Ohniště', 'Ráno']
          : ['The First Footprint', 'The House in the Clearing', 'What the Trees Heard', 'Who Was Here Before Us', 'Fog', 'The way back leads over a bridge that fell long ago', 'The Campfire', 'Morning']),
      (t('Cesta k Saturnu', 'Road to Saturn'), 'cesta_k_saturnu',
          lang == 'cs' ? ['Odlet', 'Ticho', 'Prstence', 'Signál', 'Návrat'] : ['Departure', 'Silence', 'Rings', 'Signal', 'Return']),
    ]) {
      await put('${lang}_$cover.jpg', [books, n, 'cover.jpg']);
      for (final (i, c) in ch.indexed) {
        await put('k.mp3', [books, n, '${(i + 1).toString().padLeft(2, '0')} $c.mp3']);
      }
    }
    LibraryService.rootOverride = root;

    final AppController app = await nw.start();
    await L.set(lang);
    await Skin.setFollowSystem(false);
    Future<void> skin(String id) async {
      await Skin.setFixed(RetroPalette.all.firstWhere((x) => x.id == id));
      await run(900);
    }

    Future<void> play(String title) async {
      await app.selectStation(app.stations.indexWhere((s) => s.title == title));
      await run(6500);
    }

    await run(1500);
    debugPrint('NW ukazky ${app.stations.map((s) => s.title).toList()} ${app.books.first.stations.map((s) => s.title).toList()}');
    await app.selectFolder(app.folders.indexWhere((f) => f.name == night));
    app.analyzeAllVisuals();
    for (var i = 0; i < 90 && !app.visualTargets.every(VisualAnalyzer.instance.isDone); i++) {
      await run(1000);
    }
    for (final (i, s) in [t('Neonové pobřeží', 'Neon Coast'), t('Noční město', 'Night City'), t('Disko 80', 'Disco 80'), wave].indexed) {
      await app.selectStation(app.stations.indexWhere((x) => x.title == s));
      await run(300);
      app.storePreset(i);
    }

    // Pocitac.
    await skin('dark');
    await play(t('Neonové pobřeží', 'Neon Coast'));
    await shot('pc_radio');
    app.setVisDyn(0.9);
    await run(1000);
    await film('pc', width: 860);
    // Vizualizery na panelu.
    for (final m in [0, 6, 7, 10, 3, 13, 4, 11, 9]) {
      app.setVisMode(m);
      await run(1500);
      await film('vis$m', of: find.byType(NowPlayingPanel), width: 380, frames: 30);
    }
    app.setVisMode(0);
    app.setWmpRandom(false);
    if (!app.wmpOn) app.toggleWmp();
    app.setWmpPreset(0);
    await run(3500);
    await shot('pc_efekt');
    final screen = find.byType(ScreenPanel);
    // Pohyblivy obrazek: ctyri efekty po dvanacti snimcich.
    for (final (k, preset) in [9, 13, 4, 17].indexed) {
      app.setWmpPreset(preset);
      await run(2200);
      for (var i = 0; i < 12; i++) {
        await run(90);
        await shot('gif_${k}_${i.toString().padLeft(2, '0')}', of: screen, width: 560);
      }
    }
    app.toggleWmp();
    await skin('chrome');
    await play(t('Noční město', 'Night City'));
    await shot('pc_chrom');
    await skin('glass');
    await play(t('Půlnoční moře', 'Midnight Sea'));
    await shot('pc_sklo');
    await skin('dark');
    await app.setMode(AppMode.books);
    await run(500);
    await app.selectBook(app.books.indexWhere((b) => b.name == forest));
    await app.selectEpisode(5);
    app.setBookSpeed(1.25);
    await run(3000);
    await app.seek(const Duration(seconds: 9));
    await run(1500);
    await shot('pc_knihy');
    await app.setMode(AppMode.radio);
    await run(800);

    // Telefon.
    AppFrame.forcePhone = true;
    AppFrame.full.value = true;
    await run(100);
    AppFrame.full.value = false;
    await app.refresh();
    await play(t('Neonové pobřeží', 'Neon Coast'));
    await shot('tel_radio', width: 860);
    app.toggleWmp();
    app.setWmpPreset(2);
    await run(3000);
    await shot('tel_efekt', width: 860);
    await film('tel', width: 300);
    app.toggleWmp();
    await app.setMode(AppMode.books);
    await run(700);
    await app.selectEpisode(5);
    await run(5200);
    await shot('tel_kniha', width: 860);
    final phone = tester.getRect(find.byType(HomeScreen));
    await tester.tap(find.text('${L.decimal('1.25')}×').first);
    await run(900);
    await shot('tel_rychlost', width: 860, rect: phone);
    await tester.tap(find.text(tr('Normální rychlost')));
    await tester.tapAt(phone.topLeft + const Offset(30, 60));
    await run(700);
    await app.setMode(AppMode.radio);
    for (final (id, s) in [('vapor', t('Disko 80', 'Disco 80')), ('miami', wave), ('sunset', t('Ranní hory', 'Morning Mountains')), ('glass', t('Noční město', 'Night City')), ('gameboy', t('Půlnoční moře', 'Midnight Sea')), ('win95', t('Disko 80', 'Disco 80'))]) {
      await skin(id);
      await play(s);
      await shot('tel_vzhled_$id', width: 640);
    }
    await skin('light');
    await run(2000);
    await shot('tel_svetly', width: 860);
    await app.audio.pause();
    await L.set('system');
    debugPrint('NW UKAZKY HOTOVE');
  }, timeout: const Timeout(Duration(minutes: 15)));
}
