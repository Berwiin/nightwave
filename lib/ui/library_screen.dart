import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/shrink.dart';
import '../core/visual_data.dart';
import 'sheets.dart';
import 'theme.dart';
import 'widgets/retro_button.dart';
import 'widgets/visualizer.dart';
import 'widgets/wmp_visual.dart';
import 'app_icons.dart';

/// Sprava knihovny: slozky a jejich radia.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.app, this.books = false});
  final AppController app;

  /// True: sprava audioknih, false: sprava radii.
  final bool books;

  Future<void> _newFolder(BuildContext context) async {
    final name = await askName(
      context,
      title: books ? 'Nová audiokniha' : 'Nová složka',
      hint: books ? 'Název knihy' : 'Třeba Itálie nebo Noc',
      validate: app.library.validateName,
    );
    if (name == null) return;
    try {
      await app.library.createFolder(name, book: books);
      await app.refresh();
    } catch (e) {
      if (context.mounted) _toast(context, 'Složku nelze vytvořit: ${_msg(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: retroAppBar(context, books ? 'AUDIOKNIHY' : 'RÁDIA'),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final list = books ? app.books : app.folders;
          return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 40),
          children: [
            _AppearanceGroup(app: app),
            const SizedBox(height: 22),
            _VisualSettings(app: app, picker: false),
            const SizedBox(height: 22),
            _ShrinkSettings(app: app),
            const SizedBox(height: 18),
            for (final f in list)
              RetroListTile(
                title: f.name,
                subtitle: books ? f.chapterLabel : f.countLabel,
                numbers: books,
                selected: false,
                leading: books ? StationThumb(path: f.artPath, size: 46) : null,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => FolderScreen(app: app, folderName: f.name, books: books),
                )),
              ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                    books
                        ? 'Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.'
                        : 'Zatím tu nic není. Založ první složku a nahraj do ní rádia.',
                    textAlign: TextAlign.center, style: RetroText.mono(21, color: RetroColors.textDim)),
              ),
            const SizedBox(height: 16),
            RetroButton(
              height: 58,
              onTap: () => _newFolder(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(books ? Icons.menu_book_rounded : Icons.create_new_folder_outlined, size: 22),
                  const SizedBox(width: 8),
                  Text(books ? 'Nová audiokniha' : 'Nová složka', style: RetroText.mono(22)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _InfoBox(books: books),
          ],
        );
        },
      ),
    );
  }
}

/// Obsah jedne slozky: stanice, import, prejmenovani, smazani.
class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.app, required this.folderName, this.books = false});
  final AppController app;
  final String folderName;
  final bool books;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> {
  late String _name = widget.folderName;
  bool _busy = false;

  AppController get app => widget.app;
  RadioFolder? get folder {
    for (final f in widget.books ? app.books : app.folders) {
      if (f.name == _name) return f;
    }
    return null;
  }

  Future<void> _import() async {
    final f = folder;
    if (f == null) return;
    setState(() => _busy = true);
    try {
      final n = await app.library.importInto(f);
      if (n > 0) {
        await app.refresh();
        if (mounted && app.pop('import')) {
          _toast(
            context,
            widget.books
                ? (n == 1 ? 'Přidána 1 kapitola' : 'Přidáno kapitol: $n')
                : (n == 1 ? 'Přidáno 1 rádio' : 'Přidáno rádií: $n'),
          );
        }
      }
    } catch (e) {
      if (mounted) _toast(context, 'Import selhal: ${_msg(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename() async {
    final f = folder;
    if (f == null) return;
    final name = await askName(context, title: 'Přejmenovat složku', initial: f.name, validate: app.library.validateName);
    if (name == null || name == f.name) return;
    try {
      await app.library.renameFolder(f, name);
      _name = name;
      await app.refresh();
    } catch (e) {
      if (mounted) _toast(context, 'Nelze přejmenovat: ${_msg(e)}');
    }
  }

  Future<void> _deleteFolder() async {
    final f = folder;
    if (f == null) return;
    final ok = await confirm(
        context,
        widget.books ? 'Smazat knihu „${f.name}“?' : 'Smazat složku „${f.name}“?',
        widget.books
            ? 'Smažou se všechny kapitoly (${f.chapterLabel}). Tohle nejde vrátit.'
            : 'Smažou se i všechna rádia v ní (${f.countLabel}). Tohle nejde vrátit.');
    if (!ok) return;
    await app.library.deleteFolder(f);
    await app.refresh();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteStation(Station s) async {
    final ok = await confirm(context, widget.books ? 'Smazat kapitolu „${s.title}“?' : 'Smazat rádio „${s.title}“?', 'Soubor se smaže z telefonu. Tohle nejde vrátit.');
    if (!ok) return;
    await app.library.deleteStation(s);
    await app.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final f = folder;
        return Scaffold(
          appBar: retroAppBar(context, _name.toUpperCase(), actions: [
            PopupMenuButton<String>(
              color: RetroColors.panel,
              icon: Icon(Icons.more_horiz_rounded, color: RetroColors.text),
              onSelected: (v) => v == 'rename' ? _rename() : _deleteFolder(),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'rename', child: Text('Přejmenovat', style: RetroText.mono(21))),
                PopupMenuItem(value: 'delete', child: Text('Smazat složku', style: RetroText.mono(21, color: RetroColors.red))),
              ],
            ),
          ]),
          body: f == null
              ? const SizedBox.shrink()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 40),
                  children: [
                    for (final s in f.stations)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
                        decoration: BoxDecoration(
                          color: RetroColors.panel,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: RetroColors.borderDim, width: 2),
                        ),
                        child: Row(
                          children: [
                            widget.books
                                ? SizedBox(
                                    width: 40,
                                    child: Text((f.stations.indexOf(s) + 1).toString().padLeft(2, '0'),
                                        style: RetroText.condensed(28, color: RetroColors.amber)),
                                  )
                                : StationThumb(path: s.artPath, size: 52),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: widget.books
                                          ? RetroText.mono(23, color: RetroColors.text)
                                          : RetroText.title(19)),
                                  const SizedBox(height: 4),
                                  Text(widget.books ? s.format : '${s.format} · FM ${s.frequency}',
                                      style: RetroText.mono(18, color: RetroColors.textDim)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline_rounded, color: RetroColors.textDim),
                              onPressed: () => _deleteStation(s),
                            ),
                          ],
                        ),
                      ),
                    if (f.stations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                            widget.books
                                ? 'Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.'
                                : 'Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.',
                            textAlign: TextAlign.center, style: RetroText.mono(21, color: RetroColors.textDim)),
                      ),
                    const SizedBox(height: 16),
                    RetroButton(
                      height: 58,
                      active: true,
                      onTap: _busy ? null : _import,
                      child: _busy
                          ? SizedBox(
                              width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: RetroColors.onAccent))
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.library_music_outlined, size: 22),
                                const SizedBox(width: 8),
                                Text(widget.books ? 'Přidat kapitoly' : 'Přidat rádia (MP3, FLAC)', style: RetroText.mono(22, color: RetroColors.onAccent)),
                              ],
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({this.books = false});
  final bool books;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: RetroColors.borderDim, width: 2),
      ),
      child: Text(
        books
            ? 'Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > $kAppName > Audioknihy. '
                'Každá podsložka je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). '
                'Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.'
            : 'Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > $kAppName > Rádia. '
                'Složky a soubory tam můžeš kopírovat ve velkém, třeba z Macu přes Finder. '
                'Název a obrázek rádia se berou z tagů souboru.',
        style: RetroText.mono(19, color: RetroColors.textDim),
      ),
    );
  }
}

/// Zmenseni hudby: prevod do usporneho AAC primo v telefonu. Radia
/// a audioknihy jsou zvlast: kazde ma svou kvalitu a vlastni tlacitko.
class _ShrinkSettings extends StatelessWidget {
  const _ShrinkSettings({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.shrink,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('ÚSPORA MÍSTA', style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
          ),
          _ShrinkCard(app: app, books: false),
          const SizedBox(height: 10),
          _ShrinkCard(app: app, books: true),
          _ToggleRow(
            label: 'Živá aktivita',
            note: 'Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.',
            value: app.liveActivity,
            onChanged: app.setLiveActivity,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              'Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou '
              '(nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.',
              style: RetroText.mono(17, color: RetroColors.textFaint),
            ),
          ),
        ],
      ),
    );
  }
}

/// Jedna kategorie zmenseni: bud radia, nebo audioknihy.
class _ShrinkCard extends StatelessWidget {
  const _ShrinkCard({required this.app, required this.books});
  final AppController app;
  final bool books;

  Future<void> _start(BuildContext context, ShrinkQuality q) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RetroColors.panel,
        title: Text(books ? 'Zmenšit audioknihy?' : 'Zmenšit rádia?', style: RetroText.title(22)),
        content: Text(
          '${books ? 'Všechny audioknihy' : 'Všechna rádia'} se převedou do ${q.note.split(',').first}. '
          'Původní soubory se po úspěšném převodu smažou, vrátit to nejde. '
          'Soubory, které už jsou úsporné, se přeskočí.',
          style: RetroText.mono(19, color: RetroColors.textDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Zrušit', style: RetroText.mono(20, color: RetroColors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Zmenšit', style: RetroText.mono(20, color: RetroColors.teal)),
          ),
        ],
      ),
    );
    if (ok == true) app.startShrink(q, ofBooks: books);
  }

  Widget _qualityChip(int i, bool selected, Color accent) {
    final q = ShrinkQuality.all[i];
    return GestureDetector(
      onTap: () => app.setShrinkQuality(books, i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent : RetroColors.bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: selected ? accent : RetroColors.border, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(q.label, style: RetroText.mono(17, color: selected ? RetroColors.onAccent : RetroColors.text)),
            Text('${q.mbPerHour} MB/H',
                style: RetroText.condensed(15, color: selected ? RetroColors.onAccent : RetroColors.textDim)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sh = app.shrink;
    final mine = sh.running && sh.books == books;
    final other = sh.running && sh.books != books;
    final accent = books ? RetroColors.amber : RetroColors.teal;
    final qi = app.shrinkQualityIndex(books);
    final q = ShrinkQuality.all[qi];
    final empty = !mine && app.shrinkFiles(books).isEmpty;
    final canStart = !sh.running && !empty;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: RetroColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: mine ? accent : RetroColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(books ? Icons.menu_book_rounded : Icons.radio_rounded, size: 20, color: accent),
              const SizedBox(width: 8),
              Text(books ? 'AUDIOKNIHY' : 'RÁDIA', style: RetroText.mono(20, color: RetroColors.text, spacing: 1.5)),
              const Spacer(),
              // Behem prevodu je seznam souboru zastaraly, velikost by nesedela.
              if (!mine) Text(formatBytes(app.bytesOf(books)), style: RetroText.condensed(21, color: accent)),
            ],
          ),
          const SizedBox(height: 10),
          if (!mine) ...[
            Row(
              children: [
                for (var i = 0; i < ShrinkQuality.all.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _qualityChip(i, qi == i, accent)),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Text(q.noteFor(books), style: RetroText.mono(17, color: RetroColors.textDim)),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: canStart ? () => _start(context, q) : null,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: canStart ? accent : RetroColors.borderDim,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  other
                      ? (books ? 'Počkej, převádí se rádia' : 'Počkej, převádí se audioknihy')
                      : empty
                          ? (books ? 'Žádné audioknihy' : 'Žádná rádia')
                          : (books ? 'Zmenšit audioknihy' : 'Zmenšit rádia'),
                  style: RetroText.mono(20, color: canStart ? RetroColors.onAccent : RetroColors.textDim),
                ),
              ),
            ),
            if (!sh.running && sh.books == books && sh.converted > 0) ...[
              const SizedBox(height: 8),
              Text('Naposledy ušetřeno ${formatBytes(sh.savedBytes)} (${sh.converted} souborů).',
                  style: RetroText.mono(17, color: RetroColors.textDim)),
            ],
          ] else ...[
            Text('Převádím ${sh.done + 1} z ${sh.total}: ${sh.current ?? ''} (${formatBytes(sh.currentBytes)})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RetroText.mono(19, color: RetroColors.text)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: sh.total == 0 ? null : sh.done / sh.total,
                minHeight: 6,
                backgroundColor: RetroColors.borderDim,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
                'Zatím ušetřeno ${formatBytes(sh.savedBytes)}. Velké soubory trvají déle, '
                'malé a už úsporné se přeskočí hned.',
                style: RetroText.mono(17, color: RetroColors.textDim)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: sh.stop,
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: RetroColors.border, width: 2),
                ),
                child: Text('Zastavit po tomto souboru', style: RetroText.mono(19, color: RetroColors.textDim)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nastaveni vizualizeru: zive nahledy vsech druhu a stav rozboru zvuku.
class _VisualSettings extends StatelessWidget {
  const _VisualSettings({required this.app, this.picker = true, this.analysis = true});
  final AppController app;
  final bool picker;
  final bool analysis;

  Widget _heading(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(t, style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (picker) ...[
        LayoutBuilder(builder: (context, c) {
          final tileW = (c.maxWidth - 16) / 3;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < Visualizer.modeCount; i++)
                SizedBox(
                  width: tileW,
                  child: GestureDetector(
                    onTap: () => app.setVisMode(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 84,
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                      decoration: BoxDecoration(
                        color: RetroColors.panel,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: app.visMode == i ? RetroColors.teal : RetroColors.border,
                          width: app.visMode == i ? 3 : 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Expanded(child: VisualizerPreview(mode: i, colors: app.visColors, dynamics: app.visDyn)),
                          const SizedBox(height: 5),
                          Text(
                            Visualizer.modeNames[i],
                            style: RetroText.mono(17, color: app.visMode == i ? RetroColors.text : RetroColors.textDim),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 22),
        _heading('DYNAMIKA'),
        Row(
          children: [
            Text('Klidná', style: RetroText.mono(18, color: RetroColors.textDim)),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: RetroColors.teal,
                  inactiveTrackColor: RetroColors.borderDim,
                  thumbColor: RetroColors.text,
                  overlayColor: RetroColors.teal.withValues(alpha: 0.15),
                  trackHeight: 5,
                ),
                child: Slider(value: app.visDyn, onChanged: app.setVisDyn),
              ),
            ),
            Text('Divoká', style: RetroText.mono(18, color: RetroColors.textDim)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            app.visDyn < 0.35
                ? 'Plynulý, klidný pohyb.'
                : (app.visDyn < 0.65
                    ? 'Normální reakce na hudbu.'
                    : 'Využije celý rozsah, rychle poskakuje do rytmu.'),
            style: RetroText.mono(17, color: RetroColors.textFaint),
          ),
        ),
        const SizedBox(height: 22),
        _heading('BARVY'),
        LayoutBuilder(builder: (context, c) {
          final tileW = (c.maxWidth - 16) / 3;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < VisScheme.all.length; i++)
                GestureDetector(
                  onTap: () => app.setVisColors(i),
                  child: Container(
                    width: tileW,
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                    decoration: BoxDecoration(
                      color: RetroColors.panel,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: app.visColors == i ? RetroColors.teal : RetroColors.border,
                        width: app.visColors == i ? 3 : 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: 16,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [for (var k = 0; k <= 8; k++) VisScheme.all[i].zone(k / 8)],
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          VisScheme.all[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RetroText.mono(17, color: app.visColors == i ? RetroColors.text : RetroColors.textDim),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 18),
        ],
        if (analysis) ...[
        _heading('ROZBOR ZVUKU'),
        ValueListenableBuilder<int>(
          valueListenable: VisualAnalyzer.instance.changed,
          builder: (context, _, __) {
            final va = VisualAnalyzer.instance;
            final all = app.visualTargets;
            final done = all.where(va.isDone).length;
            final busy = va.busy;
            final missing = all.length - done;
            final String status;
            if (all.isEmpty) {
              status = 'Zatím žádná rádia.';
            } else if (missing == 0) {
              status = 'Hotovo: všech ${all.length} skladeb je rozebraných.';
            } else if (busy) {
              status = 'Rozebírám na pozadí: $done z ${all.length} hotovo…';
            } else {
              status = 'Rozebráno $done z ${all.length}. Zbytek se nepovedl.';
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(status, style: RetroText.mono(19, color: RetroColors.text)),
                ),
                if (all.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: done / all.length,
                      minHeight: 6,
                      backgroundColor: RetroColors.borderDim,
                      color: RetroColors.teal,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'Každé rádio se rozebere jen jednou, výsledek zůstane ve složce Vizualizace. '
                    'Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.',
                    style: RetroText.mono(17, color: RetroColors.textFaint),
                  ),
                ),
                if (!busy && missing > 0) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: app.analyzeAllVisuals,
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: RetroColors.teal,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('Rozebrat chybějící', style: RetroText.mono(20, color: RetroColors.onAccent)),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        ],
      ],
    );
  }
}

/// Vyber vzhledu: podle rezimu telefonu (zvlast skin pro svetly a tmavy rezim),
/// nebo jeden skin natrvalo.
class _SkinPicker extends StatelessWidget {
  const _SkinPicker();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Skin.settings,
      builder: (context, _, __) {
        final system = Skin.followSystem;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('VZHLED', style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
            ),
            _ModeTabs(system: system),
            const SizedBox(height: 14),
            if (system) ...[
              _label('Když má telefon světlý režim'),
              _SkinRow(selectedId: Skin.lightId, onPick: Skin.setForLight),
              const SizedBox(height: 12),
              _label('Když má telefon tmavý režim'),
              _SkinRow(selectedId: Skin.darkId, onPick: Skin.setForDark),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  Skin.systemIsDark ? 'Telefon má teď tmavý režim.' : 'Telefon má teď světlý režim.',
                  style: RetroText.mono(17, color: RetroColors.textFaint),
                ),
              ),
            ] else ...[
              _label('Vzhled natrvalo'),
              _SkinRow(selectedId: Skin.fixedId, onPick: Skin.setFixed),
            ],
          ],
        );
      },
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(t, style: RetroText.mono(19, color: RetroColors.text)),
      );
}

/// Prepinac PODLE TELEFONU / NATRVALO.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.system});
  final bool system;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool lit, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 42,
              alignment: Alignment.center,
              color: lit ? RetroColors.teal : RetroColors.panel,
              child: Text(label, style: RetroText.mono(19, color: lit ? RetroColors.onAccent : RetroColors.textDim)),
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: RetroColors.border,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: RetroColors.border, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          tab('Podle telefonu', system, () => Skin.setFollowSystem(true)),
          const SizedBox(width: 2),
          tab('Natrvalo', !system, () => Skin.setFollowSystem(false)),
        ],
      ),
    );
  }
}

/// Rada tri skinu s nahledem barev.
class _SkinRow extends StatelessWidget {
  const _SkinRow({required this.selectedId, required this.onPick});
  final String selectedId;
  final Future<void> Function(RetroPalette) onPick;

  @override
  Widget build(BuildContext context) {
    // Tri skiny na radek, dalsi pokracuji na dalsim radku.
    return LayoutBuilder(builder: (context, c) {
      final tileW = (c.maxWidth - 16) / 3;
      return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in RetroPalette.all) ...[
          SizedBox(
            width: tileW,
            child: GestureDetector(
              onTap: () => onPick(p),
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: p.id == selectedId ? RetroColors.teal : RetroColors.border,
                    width: p.id == selectedId ? 3 : 2,
                  ),
                ),
                padding: const EdgeInsets.all(7),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final c in [p.panel, p.teal, p.amber, p.red])
                          Container(
                            width: 13,
                            height: 13,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.border, width: 1),
                            ),
                          ),
                      ],
                    ),
                    Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: RetroText.mono(17, color: p.text)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
    });
  }
}

// ---------- pomocne dialogy ----------

PreferredSizeWidget retroAppBar(BuildContext context, String title, {List<Widget>? actions}) {
  return AppBar(
    backgroundColor: RetroColors.bg,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    centerTitle: true,
    iconTheme: IconThemeData(color: RetroColors.text),
    title: Text(title, style: RetroText.title(20)),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(2),
      child: Container(height: 2, color: RetroColors.borderDim),
    ),
  );
}

Future<String?> askName(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  String? Function(String)? validate,
}) {
  final ctrl = TextEditingController(text: initial);
  String? error;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void submit() {
          final e = validate?.call(ctrl.text);
          if (e != null) {
            setState(() => error = e);
            return;
          }
          Navigator.of(ctx).pop(ctrl.text.trim());
        }

        return AlertDialog(
          title: Text(title, style: RetroText.title(22)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            style: RetroText.mono(24),
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: RetroText.mono(22, color: RetroColors.textFaint),
              errorText: error,
              errorStyle: RetroText.mono(17, color: RetroColors.red),
              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: RetroColors.border, width: 2)),
              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: RetroColors.teal, width: 2)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Zrušit', style: RetroText.mono(21, color: RetroColors.textDim)),
            ),
            TextButton(onPressed: submit, child: Text('Uložit', style: RetroText.mono(21, color: RetroColors.teal))),
          ],
        );
      },
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String body) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: RetroText.title(21)),
      content: Text(body, style: RetroText.mono(20, color: RetroColors.textDim)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('Zrušit', style: RetroText.mono(21, color: RetroColors.textDim)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text('Smazat', style: RetroText.mono(21, color: RetroColors.red)),
        ),
      ],
    ),
  );
  return r ?? false;
}

void _toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

String _msg(Object e) => e is Exception ? e.toString().replaceFirst(RegExp(r'^\w+: '), '') : '$e';


// ---------------------------------------------------------------------------
// Vzhled, ikona a vizualizer: rozklikavaci radky jako v nastaveni iPhonu.

class _AppearanceGroup extends StatefulWidget {
  const _AppearanceGroup({required this.app});
  final AppController app;

  @override
  State<_AppearanceGroup> createState() => _AppearanceGroupState();
}

class _AppearanceGroupState extends State<_AppearanceGroup> {
  @override
  void initState() {
    super.initState();
    AppIcons.load();
  }

  void _open(String title, Widget Function() body) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) => Scaffold(
        appBar: retroAppBar(ctx, title),
        body: SafeArea(child: body()),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text('VZHLED A IKONA', style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
        ),
        Container(
          decoration: BoxDecoration(
            color: RetroColors.panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RetroColors.border, width: 2),
          ),
          child: Column(
            children: [
              ValueListenableBuilder<int>(
                valueListenable: Skin.settings,
                builder: (context, _, __) => _NavRow(
                  label: 'Téma',
                  value: Skin.followSystem ? 'Podle telefonu' : Skin.byId(Skin.fixedId).name,
                  onTap: () => _open('TÉMA', () => const _ThemePage()),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              ValueListenableBuilder<String>(
                valueListenable: AppIcons.current,
                builder: (context, id, __) => _NavRow(
                  label: 'Ikona aplikace',
                  value: AppIcons.byId(id).name,
                  onTap: () => _open('IKONA APLIKACE', () => const _IconPage()),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: 'Video vizualizace',
                value: app.wmpRandom ? 'Náhodně' : WmpVisual.presetNames[app.wmpPreset % WmpVisual.presetCount],
                onTap: () => _open(
                  'VIDEO VIZUALIZACE',
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _WmpPage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: 'Oznámení',
                value: '${app.popsOn} z ${AppController.popupKinds.length}',
                onTap: () => _open(
                  'OZNÁMENÍ',
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _PopupsPage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: 'Živá aktivita',
                value: app.livePlayer ? 'Zapnutá' : 'Vypnutá',
                onTap: () => _open(
                  'ŽIVÁ AKTIVITA',
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _LivePage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: 'Vizualizér',
                value: Visualizer.modeNames[app.visMode],
                onTap: () => _open(
                  'VIZUALIZÉR',
                  () => ListenableBuilder(
                    listenable: app,
                    builder: (context, _) => ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                      children: [_VisualSettings(app: app, analysis: false)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Radek s nazvem, aktualni hodnotou a sipkou.
class _NavRow extends StatelessWidget {
  const _NavRow({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Text(label, style: RetroText.mono(22, color: RetroColors.text)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RetroText.mono(20, color: RetroColors.textDim),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: RetroColors.text, size: 26),
          ],
        ),
      ),
    );
  }
}

/// Polozka vyberu: nahled, nazev a fajfka u vybraneho.
class _PickRow extends StatelessWidget {
  const _PickRow({required this.leading, required this.title, required this.selected, required this.onTap, this.note});
  final Widget leading;
  final String title;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: RetroColors.borderDim, width: 1.2)),
        ),
        child: Row(
          children: [
            SizedBox(width: 60, height: 60, child: leading),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: RetroText.mono(23, color: RetroColors.text)),
                  if (note != null) Text(note!, style: RetroText.mono(17, color: RetroColors.textFaint)),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_rounded, color: RetroColors.teal, size: 30),
          ],
        ),
      ),
    );
  }
}

/// Nahled skinu jako mala "ikonka": pozadi, panel a barevne kontrolky.
class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch(this.p);
  final RetroPalette p;

  @override
  Widget build(BuildContext context) {
    final finish = switch (p.finish) {
      Finish.chrome => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF4F6F8), Color(0xFF9AA3AD), Color(0xFFE2E6EA)],
        ),
      Finish.glass => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.teal.withValues(alpha: 0.55), p.pink.withValues(alpha: 0.45)],
        ),
      _ => null,
    };
    return Container(
      decoration: BoxDecoration(
        color: p.bg,
        gradient: finish,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border, width: 1.5),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 18,
            decoration: BoxDecoration(
              color: p.panel,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: p.borderDim, width: 1),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 4),
            child: Container(width: 14, height: 4, color: p.text),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final c in [p.teal, p.amber, p.red])
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemePage extends StatefulWidget {
  const _ThemePage();

  @override
  State<_ThemePage> createState() => _ThemePageState();
}

class _ThemePageState extends State<_ThemePage> {
  // Ktery rezim telefonu se prave nastavuje (kdyz se vzhled ridi telefonem).
  bool _forDark = true;

  @override
  void initState() {
    super.initState();
    _forDark = Skin.systemIsDark;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Skin.settings,
      builder: (context, _, __) {
        final system = Skin.followSystem;
        final selected = system ? (_forDark ? Skin.darkId : Skin.lightId) : Skin.fixedId;
        Future<void> pick(RetroPalette p) =>
            system ? (_forDark ? Skin.setForDark(p) : Skin.setForLight(p)) : Skin.setFixed(p);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            _ModeTabs(system: system),
            if (system) ...[
              const SizedBox(height: 10),
              _SlotTabs(forDark: _forDark, onChanged: (v) => setState(() => _forDark = v)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  _forDark ? 'Vzhled, když má telefon tmavý režim.' : 'Vzhled, když má telefon světlý režim.',
                  style: RetroText.mono(17, color: RetroColors.textFaint),
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (final p in RetroPalette.all)
              _PickRow(
                leading: _PaletteSwatch(p),
                title: p.name,
                note: p.isLight ? 'světlý' : 'tmavý',
                selected: p.id == selected,
                onTap: () => pick(p),
              ),
          ],
        );
      },
    );
  }
}

/// Prepinac SVETLY REZIM / TMAVY REZIM (pro ktery rezim telefonu se vybira).
class _SlotTabs extends StatelessWidget {
  const _SlotTabs({required this.forDark, required this.onChanged});
  final bool forDark;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, IconData icon, bool lit, bool value) => Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lit ? RetroColors.panelHi : RetroColors.panel,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: lit ? RetroColors.teal : RetroColors.border, width: lit ? 2.5 : 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: lit ? RetroColors.text : RetroColors.textDim),
                  const SizedBox(width: 6),
                  Text(label, style: RetroText.mono(19, color: lit ? RetroColors.text : RetroColors.textDim)),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        tab('Světlý režim', Icons.light_mode_rounded, !forDark, false),
        const SizedBox(width: 8),
        tab('Tmavý režim', Icons.dark_mode_rounded, forDark, true),
      ],
    );
  }
}

class _IconPage extends StatelessWidget {
  const _IconPage();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppIcons.current,
      builder: (context, current, _) {
        Widget section(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
              child: Text(t, style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
            );
        Widget row(AppIconOption o) => _PickRow(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(o.asset, width: 60, height: 60, fit: BoxFit.cover),
              ),
              title: o.name,
              selected: o.id == current,
              onTap: () async {
                final ok = await AppIcons.set(o);
                if (!ok && context.mounted) _toast(context, 'Ikonu se nepodařilo změnit');
              },
            );
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
          children: [
            section('NEON'),
            for (final o in AppIcons.all.where((o) => !o.container)) row(o),
            section('KONTEJNER'),
            for (final o in AppIcons.all.where((o) => o.container)) row(o),
            const SizedBox(height: 14),
            Text(
              'Po změně ikony iPhone ukáže krátké upozornění, to je normální.',
              style: RetroText.mono(17, color: RetroColors.textFaint),
            ),
          ],
        );
      },
    );
  }
}


/// Vypinac v retro stylu.
class _RetroToggle extends StatelessWidget {
  const _RetroToggle({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 56,
        height: 32,
        padding: const EdgeInsets.all(3),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: value ? RetroColors.teal : RetroColors.panelHi,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: value ? RetroColors.teal : RetroColors.border, width: 2),
        ),
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: value ? RetroColors.onAccent : RetroColors.textDim,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Radek s textem a vypinacem.
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.label, required this.value, required this.onChanged, this.note});
  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: RetroColors.borderDim, width: 1.2)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: RetroText.mono(21, color: RetroColors.text)),
                  if (note != null) Text(note!, style: RetroText.mono(17, color: RetroColors.textFaint)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _RetroToggle(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _WmpPage extends StatelessWidget {
  const _WmpPage({required this.app});
  final AppController app;

  /// Rada stejne sirokych voleb (jako Jak casto).
  Widget _chips<T>(Map<String, T> options, T selected, ValueChanged<T> onTap) {
    return Row(
      children: [
        for (final e in options.entries) ...[
          if (e.key != options.keys.first) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => onTap(e.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == e.value ? RetroColors.teal : RetroColors.panel,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: RetroColors.border, width: 1.5),
                ),
                child: Text(
                  e.key,
                  style: RetroText.mono(19, color: selected == e.value ? RetroColors.onAccent : RetroColors.textDim),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _caption(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(text, style: RetroText.mono(19, color: RetroColors.text)),
      );

  @override
  Widget build(BuildContext context) {
    const intervals = {'Často': 12.0, 'Normálně': 25.0, 'Zřídka': 50.0};
    const styles = {'Všechny': 0, 'Windows': 1, 'Geiss': 2};
    const stacks = {'Ne': 0, 'Občas': 1, 'Často': 2};
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      children: [
        Text(
          'Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). '
          'Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.',
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Náhodně střídat a míchat',
          note: 'Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.',
          value: app.wmpRandom,
          onChanged: app.setWmpRandom,
        ),
        if (app.wmpRandom) ...[
          const SizedBox(height: 12),
          _caption('Jak často'),
          _chips<double>(intervals, app.wmpInterval, app.setWmpInterval),
          const SizedBox(height: 14),
          _caption('Které efekty'),
          _chips<int>(styles, app.wmpStyle, app.setWmpStyle),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 12),
        _caption('Skládání efektů na sebe'),
        _chips<int>(stacks, app.wmpStack, app.setWmpStack),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Text(
            'Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se '
            'střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.',
            style: RetroText.mono(17, color: RetroColors.textFaint),
          ),
        ),
        _ToggleRow(
          label: 'Ukazovat název efektu',
          value: app.pop('wmp'),
          onChanged: (v) => app.setPop('wmp', v),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            app.wmpRandom ? 'EFEKTY (ZAČÍNÁ SE VYBRANÝM)' : 'EFEKT',
            style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2),
          ),
        ),
        _caption('Windows Media Player'),
        _tiles([for (var i = 0; i < WmpVisual.presetCount; i++) if (!WmpVisual.isGeiss(i)) i]),
        const SizedBox(height: 16),
        _caption('Winamp Geiss'),
        _tiles([for (var i = 0; i < WmpVisual.presetCount; i++) if (WmpVisual.isGeiss(i)) i]),
      ],
    );
  }

  /// Dlazdice s zivym nahledem efektu, po dvou vedle sebe.
  Widget _tiles(List<int> presets) {
    return LayoutBuilder(builder: (context, c) {
          final tileW = (c.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in presets)
                GestureDetector(
                  onTap: () => app.setWmpPreset(i),
                  child: Container(
                    width: tileW,
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
                    decoration: BoxDecoration(
                      color: RetroColors.panel,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: app.wmpPreset % WmpVisual.presetCount == i ? RetroColors.teal : RetroColors.border,
                        width: app.wmpPreset % WmpVisual.presetCount == i ? 3 : 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          height: tileW * 0.62,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: IgnorePointer(
                              child: WmpVisual(preset: i, random: false, showName: false, interactive: false, preview: true),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(WmpVisual.presetNames[i], style: RetroText.mono(18, color: RetroColors.text)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        });
  }
}

/// Zive aktivity na zamcene obrazovce a v Dynamic Islandu.
class _LivePage extends StatelessWidget {
  const _LivePage({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      children: [
        Text(
          'Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity '
          'povolené (Nastavení, Nightwave, Živé aktivity).',
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: 'Přehrávání a vizualizér',
          note: 'Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou '
              'za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.',
          value: app.livePlayer,
          onChanged: app.setLivePlayer,
        ),
        _ToggleRow(
          label: 'Zmenšování souborů',
          note: 'Průběh převodu v Úspoře místa.',
          value: app.liveActivity,
          onChanged: app.setLiveActivity,
        ),
      ],
    );
  }
}

class _PopupsPage extends StatelessWidget {
  const _PopupsPage({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      children: [
        Text(
          'Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.',
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        for (final e in AppController.popupKinds.entries)
          _ToggleRow(
            label: e.value,
            value: app.pop(e.key),
            onChanged: (v) => app.setPop(e.key, v),
          ),
      ],
    );
  }
}
