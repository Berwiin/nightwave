import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nightwave/core/app_controller.dart';
import 'package:nightwave/core/l10n.dart';
import 'package:nightwave/core/l10n_en.dart';
import 'package:nightwave/core/mix.dart';
import 'package:nightwave/core/mp4_tags.dart';
import 'package:nightwave/core/shrink.dart';
import 'package:nightwave/ui/app_icons.dart';
import 'package:nightwave/ui/theme.dart';
import 'package:nightwave/ui/widgets/visualizer.dart';
import 'package:nightwave/ui/widgets/wmp_visual.dart';

void main() {
  test('kazdy text ma preklad do vsech jazyku se stejnymi {0}', () {
    final missing = <String>{};
    // Vsechna tr('...') ve zdrojovem kodu, i rozdelena na vic radku.
    final lit = r"'((?:[^'\\\n]|\\.)*)'";
    final call = RegExp('\\btr\\(\\s*((?:$lit\\s*)+)');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.contains('l10n')) continue;
      for (final m in call.allMatches(f.readAsStringSync())) {
        final s = RegExp(lit).allMatches(m.group(1)!).map((x) => x.group(1)).join().replaceAll(r"\'", "'");
        if (!enTexts.containsKey(s)) missing.add(s);
      }
    }
    final lists = [
      ...Visualizer.modeNames,
      ...WmpVisual.presetNames,
      for (final v in VisScheme.all) v.name,
      for (final v in RetroPalette.all) v.name,
      for (final v in AppIcons.all) v.name,
      for (final q in ShrinkQuality.all) ...[q.label, q.noteFor(true), q.noteFor(false)],
      ...AppController.popupKinds.values,
    ];
    missing.addAll(lists.where((s) => !enTexts.containsKey(s)));
    expect(missing, isEmpty);
    final hole = RegExp(r'\{\d\}');
    List<String> holes(String s) => hole.allMatches(s).map((m) => m.group(0)!).toList()..sort();
    expect(L.modes.keys.toSet(), {'system', ...L.texts.keys});
    for (final l in L.texts.entries.where((e) => e.key != 'cs')) {
      expect(l.value.keys.toSet(), enTexts.keys.toSet(), reason: l.key);
      l.value.forEach((cs, t) {
        expect(t.trim(), isNotEmpty, reason: '${l.key}: $cs');
        expect(holes(t), holes(cs), reason: '${l.key}: $cs');
      });
    }
    L.lang.value = 'en';
    expect(tr('{0} stanic', [7]), '7 stations');
    L.lang.value = 'de';
    expect(tr('{0} stanic', [7]), '7 Sender');
    expect(L.decimal('1.25'), '1,25');
    L.lang.value = 'cs';
    expect(tr('{0} stanic', [7]), '7 stanic');
  });

  test('zadny cesky text neni mimo preklad', () {
    final cz = RegExp('[ěščřžýáíéůúťďňóĚŠČŘŽÝÁÍÉŮÚŤĎŇÓ]');
    final bare = <String>[];
    for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>()) {
      for (final (i, line) in f.readAsLinesSync().indexed) {
        final code = line.split('//').first;
        if (RegExp(r"(?:Text\(|label:|title:|note:|heading:)\s*'").hasMatch(code) && cz.hasMatch(code)) {
          bare.add('${f.path}:${i + 1} ${code.trim()}');
        }
      }
    }
    expect(bare, isEmpty);
  });

  test('Mp4Tags zapise nazev, interpreta a obrazek a zvuk zustane', () async {
    final src = File('assets/test/c.m4a');
    final f = File('${Directory.systemTemp.path}/nw_tags.m4a')..writeAsBytesSync(src.readAsBytesSync());
    final pic = File('assets/test/cover.jpg').readAsBytesSync();
    expect(await Mp4Tags.write(f.path, title: 'Žluťoučký kůň', artist: 'Kapela', album: 'Deska', picture: pic), isTrue);
    final m = readMetadata(f, getImage: true);
    expect(m.title, 'Žluťoučký kůň');
    expect(m.artist, 'Kapela');
    expect(m.album, 'Deska');
    expect(m.pictures.single.bytes, pic);
    final r = await Process.run('ffmpeg', ['-v', 'error', '-i', f.path, '-map', '0:a', '-f', 'md5', '-']);
    final o = await Process.run('ffmpeg', ['-v', 'error', '-i', src.path, '-map', '0:a', '-f', 'md5', '-']);
    expect(r.stderr, isEmpty);
    expect(r.stdout, o.stdout);
  });

  test('mixovane radio pozna pisnicky i na Windows', () {
    final spec = MixSpec.parse(
      songFiles: [(path: r'C:\Users\x\Music\Nightwave\Rádia\G\M\001 - Kapela - Song_s.mp3', rel: 'Rádia/G/M/001 - Kapela - Song_s.mp3')],
      extraFiles: [
        (path: r'C:\Users\x\Music\Nightwave\Rádia\G\M\DJ & Idents\DJ Intro - Kapela - Song_s 1.mp3', rel: 'Rádia/G/M/DJ & Idents/DJ Intro - Kapela - Song_s 1.mp3'),
        (path: r'C:\Users\x\Music\Nightwave\Rádia\G\M\DJ & Idents\Ident 1.mp3', rel: 'Rádia/G/M/DJ & Idents/Ident 1.mp3'),
      ],
      dur: (_) => 60,
    );
    expect(spec.songs.single.single.title, "Song's");
    expect(spec.songs.single.single.artist, 'Kapela');
    expect(spec.idents, hasLength(1));
    expect(spec.introsFor.keys, [spec.songs.single.single.key]);
  });
}
