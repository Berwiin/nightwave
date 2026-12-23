import 'dart:io';
import 'dart:ui' as ui;

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nightwave/core/app_controller.dart';
import 'package:nightwave/core/l10n.dart';
import 'package:nightwave/core/library.dart';
import 'package:nightwave/core/plat.dart';
import 'package:nightwave/core/shrink.dart';
import 'package:nightwave/core/visual_data.dart';
import 'package:nightwave/main.dart' as nw;
import 'package:nightwave/ui/app_icons.dart';
import 'package:nightwave/ui/desktop.dart';
import 'package:nightwave/ui/frame.dart';
import 'package:nightwave/ui/home_screen.dart';
import 'package:nightwave/ui/library_screen.dart';
import 'package:nightwave/ui/theme.dart';
import 'package:nightwave/ui/widgets/wmp_visual.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Cela aplikace na skutecnem systemu: knihovna, prehravani, rozbor zvuku,
/// audioknihy, zmenseni, jazyky. Skladby vyrobi scripts/test_fixtures.sh.
const shots = String.fromEnvironment('SHOTS');

Future<void> expectWide(AppController app, bool Function() ok, Future<bool> Function(bool Function(), {int seconds}) wait,
    String what) async {
  expect(await wait(ok, seconds: 15), isTrue, reason: what);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Nightwave', (tester) async {
    void log(String s) => debugPrint('NW ${DateTime.now().toIso8601String().substring(11, 19)} $s');

    Future<void> run(int ms) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<bool> waitFor(bool Function() ok, {int seconds = 30}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (!ok()) {
        if (DateTime.now().isAfter(end)) return false;
        await tester.pump(const Duration(milliseconds: 50));
      }
      return true;
    }

    Future<void> shot(String name) async {
      if (shots.isEmpty) return;
      await tester.runAsync(() async {
        final view = tester.binding.renderViews.first;
        // ignore: invalid_use_of_protected_member
        final layer = view.debugLayer! as OffsetLayer;
        final img = await layer.toImage(view.paintBounds);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        final f = File(p.join(shots, 'nw_$name.png'));
        await f.parent.create(recursive: true);
        await f.writeAsBytes(png!.buffer.asUint8List());
      });
      log('snimek $name');
    }

    // Knihovna ze zkusebnich skladeb.
    final base = Plat.android ? (await getExternalStorageDirectory())! : await getTemporaryDirectory();
    final root = Directory(p.join(base.path, 'nw test'));
    if (root.existsSync()) root.deleteSync(recursive: true);
    Future<void> put(String asset, List<String> to) async {
      final f = File(p.joinAll([root.path, ...to]));
      f.parent.createSync(recursive: true);
      f.writeAsBytesSync((await rootBundle.load('assets/test/$asset')).buffer.asUint8List());
    }

    await put('a.mp3', ['Rádia', 'Itálie', 'a.mp3']);
    await put('b.flac', ['Rádia', 'Itálie', 'b.flac']);
    await put('c.m4a', ['Rádia', 'Itálie', 'c.m4a']);
    await put('song1.mp3', ['Rádia', 'Itálie', 'Vice FM', '001 - Kapela - První.mp3']);
    await put('song2.mp3', ['Rádia', 'Itálie', 'Vice FM', '002 - Kapela - Druhá.mp3']);
    await put('cover.jpg', ['Rádia', 'Itálie', 'Vice FM', 'cover.jpg']);
    await put('ident.mp3', ['Rádia', 'Itálie', 'Vice FM', 'DJ & Idents', 'Ident 1.mp3']);
    const kniha = 'Autor Ch. - 1. Dlouhý název - Starší vydání série';
    await put('k1.mp3', ['Audioknihy', kniha, 'Kapitola 1.mp3']);
    await put('k2.m4b', ['Audioknihy', kniha, 'Kapitola 2 s opravdu hodně dlouhým názvem.m4b']);
    LibraryService.rootOverride = root;

    final AppController app = await nw.start();
    await L.set('cs');
    await run(1500);
    log('start hotovy');

    // 1. Knihovna.
    expect(app.folders.single.name, 'Itálie');
    expect(app.stations.map((s) => s.title).toSet(), {'Ranní vlna', 'Noční FLAC', 'Odpolední M4A', 'Vice FM'});
    expect(app.stations.where((s) => s.artPath != null).length, greaterThanOrEqualTo(3));
    expect(app.books.single.stations, hasLength(2));

    // Presune test do rozlozeni z telefonu (na pocitaci uzke okno).
    Future<void> phoneLayout() async {
      AppFrame.forcePhone = true;
      AppFrame.full.value = true;
      await run(100);
      AppFrame.full.value = false;
      await app.refresh();
      await run(700);
    }

    // 1b. Okno na sirku: klikani v seznamech, nastaveni, pretazene soubory.
    if (Plat.desktop) {
      expect(find.byType(DeskSidebar), findsOneWidget);
      await tester.tap(find.text('Noční FLAC'));
      await expectWide(app, () => app.station?.title == 'Noční FLAC' && app.isOn, waitFor, 'klik na stanici');
      await run(1500);
      await shot('w1_radio');
      await tester.tap(find.text('Knihy'));
      expect(await waitFor(() => app.isBooks && app.episodeIndex >= 0, seconds: 10), isTrue, reason: 'prepnuti na knihy');
      await run(900);
      await tester.tap(find.text('Kapitola první').first);
      expect(await waitFor(() => app.isOn, seconds: 10), isTrue, reason: 'klik na kapitolu');
      await run(1500);
      await shot('w2_knihy');
      await tester.tap(find.text('Rádia'));
      expect(await waitFor(() => !app.isBooks, seconds: 10), isTrue, reason: 'prepnuti na radia');
      await run(900);
      await tester.tap(find.text('Nastavení'));
      await run(900);
      expect(find.text('NASTAVENÍ'), findsOneWidget);
      await shot('w3_nastaveni');
      await tester.tap(find.text('Vizualizér'));
      await run(900);
      await shot('w4_vizualizer');
      await tester.pageBack();
      await run(700);
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await run(700);
      expect(find.text('NASTAVENÍ'), findsNothing);

      final drop = Directory(p.join(base.path, 'Přetažená'))..createSync();
      File(p.join(drop.path, 'x.mp3')).writeAsBytesSync(
          (await rootBundle.load('assets/test/song1.mp3')).buffer.asUint8List());
      await importDropped(tester.element(find.byType(DeskSidebar)), app, [drop.path]);
      await run(600);
      expect(app.folders.map((f) => f.name), contains('Přetažená'));
      expect(File(p.join(drop.path, 'x.mp3')).existsSync(), isTrue, reason: 'original musi zustat');
      await app.library.deleteFolder(app.folders.firstWhere((f) => f.name == 'Přetažená'));
      await app.refresh();
      await run(400);

      if (!app.wmpOn) app.toggleWmp();
      await run(1200);
      await tester.tap(find.byIcon(Icons.open_in_full_rounded).first);
      await run(1500);
      await shot('w5_vizualizace');
      await tester.tap(find.byIcon(Icons.fullscreen_rounded).first);
      await run(1800);
      await shot('w6_cela_obrazovka');
      await tester.tap(find.byIcon(Icons.close_fullscreen_rounded).last);
      await run(1500);
      await tester.tap(find.byIcon(Icons.close_fullscreen_rounded).first);
      await run(900);
      app.toggleWmp();
      await Skin.setFollowSystem(false);
      for (final id in ['dark', 'vapor', 'chrome', 'win95', 'glass']) {
        await Skin.setFixed(RetroPalette.all.firstWhere((x) => x.id == id));
        await run(1200);
        await shot('w7_$id');
      }
      await L.set('en');
      await run(900);
      expect(find.text('Settings'), findsOneWidget);
      await shot('w8_english');
      await L.set('cs');
      await Skin.setFixed(RetroPalette.all.firstWhere((x) => x.id == 'dark'));
      await phoneLayout();
    }
    expect(find.text('Kanál: '), findsOneWidget);
    await shot('01_domu');

    // 2. Delky souboru z nativniho kodu.
    final ds = await AudioAnalyzer.durations([for (final e in app.stations.where((s) => !s.isMix)) e.path]);
    log('delky $ds');
    for (final d in ds) {
      expect(d, closeTo(24, 0.3));
    }

    // 3. Kazda stanice opravdu hraje a poloha bezi.
    Future<void> expectPlaying(String what) async {
      expect(await waitFor(() => !app.isTuning && app.audio.position > Duration.zero), isTrue, reason: '$what se nenaladi');
      await run(700);
      final a = app.audio.position;
      final dur0 = app.audio.duration?.inMilliseconds ?? 0;
      final at = DateTime.now();
      await run(1500);
      var moved = (app.audio.position - a).inMilliseconds;
      final real = DateTime.now().difference(at).inMilliseconds;
      // Skladba mezitim zacala znovu, nebo mix presel na dalsi.
      if (moved < 0) moved += dur0;
      log('$what: $a -> ${app.audio.position} z ${app.audio.duration}');
      expect(moved, inInclusiveRange(real - 900, real + 900), reason: '$what neposouva polohu');
    }

    for (var i = 0; i < app.stations.length; i++) {
      await app.selectStation(i);
      await expectPlaying(app.stations[i].title);
      if (app.stations[i].isMix) expect(app.mixNowPlaying, isNotNull);
    }
    await shot('02_hraje');

    // 3b. Vypnuty sum: prepnuti je rychle a sum se neozve. Zapnuty se ozve.
    Future<(double, int)> tuneOnce(int i) async {
      var top = 0.0;
      final t = Stopwatch()..start();
      final done = app.selectStation(i);
      while (t.elapsedMilliseconds < 8000 && (app.isTuning || t.elapsedMilliseconds < 400)) {
        await run(30);
        if (app.audio.noiseLevel > top) top = app.audio.noiseLevel;
      }
      final ms = t.elapsedMilliseconds;
      await done;
      await run(300);
      return (top, ms);
    }

    app.setNoiseOn(false);
    final quiet = await tuneOnce(0);
    app.setNoiseOn(true);
    app.setNoiseVolume(0.3);
    final loud = await tuneOnce(1);
    log('sum vypnuty $quiet, zapnuty $loud');
    expect(quiet.$1, 0);
    expect(loud.$1, greaterThan(0.3));
    app.setNoiseVolume(0.6);

    // 4. Rozbor zvuku pro vizualizer.
    app.analyzeAllVisuals();
    expect(await waitFor(() => app.visualTargets.every(VisualAnalyzer.instance.isDone), seconds: 90), isTrue,
        reason: 'rozbor nedobehl');
    for (final s in app.visualTargets) {
      final b = VisualAnalyzer.instance.fileFor(s)!.readAsBytesSync();
      expect(VisualData.valid(b), isTrue);
      final frames = (b.length - 8) ~/ 18;
      final top = b.skip(8).reduce((x, y) => x > y ? x : y);
      log('rozbor ${s.title}: $frames snimku, maximum $top');
      expect(frames, greaterThan(40));
      expect(top, greaterThan(60));
    }
    final frames = (VisualAnalyzer.instance.fileFor(app.stations.firstWhere((s) => s.title == 'Ranní vlna'))!.lengthSync() - 8) / 18;
    expect(frames, closeTo(600, 25));

    // 5. Efekty Windows Media Player a cela obrazovka.
    await app.selectStation(0);
    if (!app.wmpOn) app.toggleWmp();
    app.setWmpRandom(false);
    await run(2500);
    await shot('03_efekt');
    await tester.tap(find.byIcon(Icons.fullscreen_rounded).first);
    await run(1500);
    for (var i = 0; i < WmpVisual.presetCount; i += 4) {
      app.setWmpPreset(i);
      await run(500);
    }
    await shot('04_cela_obrazovka');
    await tester.tap(find.byIcon(Icons.close_fullscreen_rounded).last);
    await run(1200);
    for (var i = 0; i < 14; i++) {
      app.setVisMode(i);
      await run(150);
    }
    app.setVisMode(0);
    app.toggleWmp();

    // 6. Pauza a pokracovani.
    await app.togglePlay();
    await run(1500);
    expect(app.audio.radioPlaying, isFalse);
    await app.togglePlay();
    await expectPlaying('po pauze');

    // 7. Audiokniha: posun, dalsi kapitola, dohrana kapitola.
    await app.setMode(AppMode.books);
    await run(500);
    await app.selectEpisode(0);
    await expectPlaying('kapitola 1');
    await app.seek(const Duration(seconds: 12));
    await run(600);
    expect(app.audio.position.inSeconds, inInclusiveRange(11, 15));
    await shot('05_audiokniha');
    // Rychlost posuvnikem.
    await tester.tap(find.text('1,0×').first);
    await run(700);
    expect(find.text('RYCHLOST ČTENÍ'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(400, 0));
    await run(300);
    expect(app.bookSpeed, 3.0);
    // Pomaly emulator posun dokonci az za chvili, proto az tri mereni.
    // Emulator Androidu bez zvukove karty plne 3x nestiha.
    final least = Plat.android ? 1.3 : 2.2;
    var fast = 0.0;
    for (var i = 0; i < (Plat.android ? 6 : 3) && (fast < least || fast > 3.8); i++) {
      await app.seek(const Duration(seconds: 1));
      await run(1200);
      final p0 = app.audio.position;
      final clock = Stopwatch()..start();
      await run(1800);
      fast = (app.audio.position - p0).inMilliseconds / clock.elapsedMilliseconds;
      log('rychlost 3x: namereno $fast');
    }
    expect(fast, inInclusiveRange(least, 3.8));
    app.setBookSpeed(1.25);
    await run(300);
    expect(find.text('1,25×'), findsWidgets);
    await shot('05b_rychlost');
    await tester.tap(find.text('Normální rychlost'));
    await run(300);
    expect(app.bookSpeed, 1.0);
    await tester.tapAt(tester.getTopLeft(find.byType(HomeScreen)) + const Offset(30, 60));
    await run(700);
    expect(find.text('RYCHLOST ČTENÍ'), findsNothing);
    await app.seek(const Duration(seconds: 18));
    expect(await waitFor(() => app.episodeIndex == 1, seconds: 15), isTrue, reason: 'po kapitole nejde dalsi');
    expect(app.chapterState(app.episodes[0]), -1);
    await expectPlaying('kapitola 2');
    await run(3500);
    await shot('05c_jezdici_nazev');
    await app.audio.pause();

    // 8. Zmenseni: mensi soubory, nazvy a obrazky zustanou, jde je prehrat.
    await app.setMode(AppMode.radio);
    await app.audio.pause();
    await run(800);
    final before = app.bytesOf(false);
    await app.startShrink(ShrinkQuality.all.last, ofBooks: false);
    await run(500);
    log('zmenseno ${app.shrink.converted}, usetreno ${app.shrink.savedBytes}, bylo $before, je ${app.bytesOf(false)}');
    expect(app.shrink.converted, greaterThanOrEqualTo(4));
    expect(app.bytesOf(false), lessThan(before * 0.6));
    final titles = app.stations.map((s) => s.title).toSet();
    expect(titles, {'Ranní vlna', 'Noční FLAC', 'Odpolední M4A', 'Vice FM'});
    final small = app.stations.firstWhere((s) => s.title == 'Ranní vlna');
    expect(small.path, endsWith('.m4a'));
    expect(small.artist, 'Test FM');
    expect(small.artPath, isNotNull);
    expect((await AudioAnalyzer.durations([small.path])).single, closeTo(24, 0.4));
    await app.selectStation(app.stations.indexOf(small));
    await expectPlaying('zmensena stanice');

    log('novy rozbor');
    // Zmensene soubory se rozeberou znovu, i kdyz nazev zustal (M4A).
    app.analyzeAllVisuals();
    expect(await waitFor(() => app.visualTargets.every(VisualAnalyzer.instance.isDone), seconds: 60), isTrue,
        reason: 'zmensene soubory se znovu nerozebraly');

    // Vsechny vzhledy.
    await Skin.setFollowSystem(false);
    // Leskle vzhledy na Androidu az na konci, softwarova grafika emulatoru
    // je nemusi ustat.
    bool shiny(RetroPalette x) => Plat.android && const ['chrome', 'glass'].contains(x.id);
    for (final skin in RetroPalette.all.where((x) => !shiny(x))) {
      log('vzhled ${skin.id}');
      await Skin.setFixed(skin);
      await run(900);
      if (const ['chrome', 'glass', 'dark'].any(skin.id.contains)) await shot('10_vzhled_${skin.id}');
    }
    await Skin.setFixed(RetroPalette.all.first);
    await run(600);

    // 9. Jazyky a obrazovky nastaveni.
    for (final lang in L.texts.keys) {
      await L.set(lang);
      await run(1200);
      expect(find.text(tr('Kanál: ')), findsOneWidget);
      await shot('06_domu_$lang');
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await run(900);
      expect(find.text(tr('RÁDIA')), findsWidgets);
      await shot('07_nastaveni_$lang');
      final list = find.byType(Scrollable).last;
      for (var i = 0; i < 6; i++) {
        await tester.drag(list, const Offset(0, -500));
        await run(250);
        if (i == 1) await shot('08_nastaveni2_$lang');
      }
      await shot('09_nastaveni3_$lang');
      for (final (row, name) in [('Šum při ladění', 'sum'), ('Jazyk', 'jazyk')]) {
        for (var i = 0; i < 12 && find.text(tr(row)).hitTestable().evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
          await run(250);
        }
        await tester.tap(find.text(tr(row)).hitTestable().first);
        await run(800);
        if (name == 'sum' || lang == 'de') await shot('09_${name}_$lang');
        await tester.pageBack();
        await run(700);
      }
      await tester.pageBack();
      await run(900);
    }

    // 10. Ikona aplikace.
    if (!Plat.ios) {
      for (final o in AppIcons.all) {
        expect(await AppIcons.set(o), isTrue, reason: 'ikona ${o.id}');
        await run(150);
      }
      await AppIcons.set(AppIcons.all.first);
    }

    // 11. Slozky: nova, prejmenovani, smazani.
    await app.library.createFolder('Noc');
    await app.refresh();
    final noc = app.folders.firstWhere((f) => f.name == 'Noc');
    await app.library.renameFolder(noc, 'Den');
    await app.refresh();
    expect(app.folders.map((f) => f.name), containsAll(['Itálie', 'Den']));
    await app.library.deleteFolder(app.folders.firstWhere((f) => f.name == 'Den'));
    await app.refresh();
    expect(app.folders, hasLength(1));

    await app.audio.pause();
    await L.set('system');
    log('VSE V PORADKU');
    for (final skin in RetroPalette.all.where(shiny)) {
      log('leskly vzhled ${skin.id}');
      await Skin.setFixed(skin);
      await run(1500);
      await shot('11_${skin.id}');
    }
    log('LESKLE V PORADKU');
  }, timeout: const Timeout(Duration(minutes: 12)));
}
