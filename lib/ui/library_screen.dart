import 'dart:io';

import 'package:audio_analyzer/audio_analyzer.dart';
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/app_controller.dart';
import '../core/library.dart';
import '../core/models.dart';
import '../core/plat.dart';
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
  const LibraryScreen({super.key, required this.app, this.books = false, this.onClose});

  /// Zavrit okno nastaveni (jen na sirku, kde je nastaveni samostatne okno).
  final VoidCallback? onClose;
  final AppController app;

  /// True: sprava audioknih, false: sprava radii.
  final bool books;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: retroAppBar(context, onClose != null ? tr('NASTAVENÍ') : (books ? tr('AUDIOKNIHY') : tr('RÁDIA')),
          onClose: onClose),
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
                        ? tr('Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.')
                        : tr('Zatím tu nic není. Založ první složku a nahraj do ní rádia.'),
                    textAlign: TextAlign.center, style: RetroText.mono(21, color: RetroColors.textDim)),
              ),
            const SizedBox(height: 16),
            RetroButton(
              height: 58,
              onTap: () => createCollection(context, app, books: books),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(books ? Icons.menu_book_rounded : Icons.create_new_folder_outlined, size: 22),
                  const SizedBox(width: 8),
                  Text(books ? tr('Nová audiokniha') : tr('Nová složka'), style: RetroText.mono(22)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (Plat.desktop) ...[
              RetroButton(
                height: 58,
                onTap: () => Plat.openFolder(app.library.root.path),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.folder_open_rounded, size: 22),
                    const SizedBox(width: 8),
                    Text(tr('Otevřít složku Nightwave'), style: RetroText.mono(22)),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],
            if (Plat.android && app.library.needsStorageAccess) ...[
              RetroButton(
                height: 58,
                onTap: () => askForStorage(context),
                child: Text(tr('Povolit složku Nightwave v telefonu'), style: RetroText.mono(20)),
              ),
              const SizedBox(height: 22),
            ],
            _InfoBox(root: app.library.root.path, books: books),
          ],
        );
        },
      ),
    );
  }
}

// ---------- akce s knihovnou (telefon i okno na pocitaci) ----------

Future<void> createCollection(BuildContext context, AppController app, {required bool books}) async {
  final name = await askName(
    context,
    title: books ? tr('Nová audiokniha') : tr('Nová složka'),
    hint: books ? tr('Název knihy') : tr('Třeba Itálie nebo Noc'),
    validate: app.library.validateName,
  );
  if (name == null) return;
  try {
    await app.library.createFolder(name, book: books);
    await app.refresh();
  } catch (e) {
    if (context.mounted) _toast(context, tr('Složku nelze vytvořit: {0}', [_msg(e)]));
  }
}

void _imported(BuildContext context, AppController app, int n, bool books) {
  if (!app.pop('import')) return;
  _toast(
    context,
    books
        ? (n == 1 ? tr('Přidána 1 kapitola') : tr('Přidáno kapitol: {0}', [n]))
        : (n == 1 ? tr('Přidáno 1 rádio') : tr('Přidáno rádií: {0}', [n])),
  );
}

/// Vybere soubory a prida je do slozky.
Future<void> importFiles(BuildContext context, AppController app, RadioFolder f, {required bool books}) async {
  try {
    final n = await app.library.importInto(f);
    if (n == 0) return;
    await app.refresh();
    if (context.mounted) _imported(context, app, n, books);
  } catch (e) {
    if (context.mounted) _toast(context, tr('Import selhal: {0}', [_msg(e)]));
  }
}

/// Soubory a slozky pretazene do okna.
Future<void> importDropped(BuildContext context, AppController app, List<String> paths) async {
  final books = app.isBooks;
  try {
    var n = 0;
    final files = <String>[];
    for (final path in paths) {
      if (Directory(path).existsSync()) {
        n += await app.library.importDirectory(path, book: books);
      } else {
        files.add(path);
      }
    }
    if (files.isNotEmpty) {
      var f = books ? app.book : app.folder;
      if (f == null) {
        // Prvni soubory do prazdne knihovny: slozku zalozit samo.
        await app.library.createFolder('Nightwave', book: books);
        await app.refresh();
        f = books ? app.book : app.folder;
      }
      if (f != null) n += await app.library.importPaths(f.path, files);
    }
    if (n == 0) return;
    await app.refresh();
    if (context.mounted) _imported(context, app, n, books);
  } catch (e) {
    if (context.mounted) _toast(context, tr('Import selhal: {0}', [_msg(e)]));
  }
}

Future<void> renameCollection(BuildContext context, AppController app, RadioFolder f,
    {void Function(String name)? onRenamed}) async {
  final name =
      await askName(context, title: tr('Přejmenovat složku'), initial: f.name, validate: app.library.validateName);
  if (name == null || name == f.name) return;
  try {
    await app.library.renameFolder(f, name);
    onRenamed?.call(name);
    await app.refresh();
  } catch (e) {
    if (context.mounted) _toast(context, tr('Nelze přejmenovat: {0}', [_msg(e)]));
  }
}

Future<bool> deleteCollection(BuildContext context, AppController app, RadioFolder f, {required bool books}) async {
  final ok = await confirm(
      context,
      books ? tr('Smazat knihu „{0}“?', [f.name]) : tr('Smazat složku „{0}“?', [f.name]),
      books
          ? tr('Smažou se všechny kapitoly ({0}). Tohle nejde vrátit.', [f.chapterLabel])
          : tr('Smažou se i všechna rádia v ní ({0}). Tohle nejde vrátit.', [f.countLabel]));
  if (!ok) return false;
  await app.library.deleteFolder(f);
  await app.refresh();
  return true;
}

Future<void> deleteTrack(BuildContext context, AppController app, Station s, {required bool books}) async {
  final ok = await confirm(
      context,
      books ? tr('Smazat kapitolu „{0}“?', [s.title]) : tr('Smazat rádio „{0}“?', [s.title]),
      Plat.desktop
          ? tr('Soubor se smaže z počítače. Tohle nejde vrátit.')
          : tr('Soubor se smaže z telefonu. Tohle nejde vrátit.'));
  if (!ok) return;
  await app.library.deleteStation(s);
  await app.refresh();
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
    await importFiles(context, app, f, books: widget.books);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _rename() async {
    final f = folder;
    if (f == null) return;
    await renameCollection(context, app, f, onRenamed: (n) => _name = n);
  }

  Future<void> _deleteFolder() async {
    final f = folder;
    if (f == null) return;
    if (await deleteCollection(context, app, f, books: widget.books) && mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteStation(Station s) => deleteTrack(context, app, s, books: widget.books);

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
                PopupMenuItem(value: 'rename', child: Text(tr('Přejmenovat'), style: RetroText.mono(21))),
                PopupMenuItem(value: 'delete', child: Text(tr('Smazat složku'), style: RetroText.mono(21, color: RetroColors.red))),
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
                                ? tr('Kniha je prázdná. Přidej kapitoly (MP3, M4B, M4A). Seřadí se podle názvu a čísel.')
                                : tr('Složka je prázdná. Přidej MP3 nebo FLAC soubory, každý soubor bude jedno rádio.'),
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
                                Text(widget.books ? tr('Přidat kapitoly') : tr('Přidat rádia (MP3, FLAC)'), style: RetroText.mono(22, color: RetroColors.onAccent)),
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
  const _InfoBox({required this.root, this.books = false});
  final String root;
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
            ? '${Plat.ios ? tr('Tip: audioknihy jsou v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.', [LibraryService.booksFolderName]) : tr('Tip: všechno je ve složce {0}.', [root])} '
                '${tr('Každá podsložka v {0} je jedna kniha, kapitoly se řadí podle názvu a čísel (2 je před 10). Aplikace si u každé knihy pamatuje kapitolu a místo, kde jsi skončil.', [LibraryService.booksFolderName])}'
            : '${Plat.ios ? tr('Tip: rádia jsou vidět i v aplikaci Soubory v části Na mém iPhonu > NIGHTWAVE > {0}.', [LibraryService.radioFolderName]) : tr('Tip: všechno je ve složce {0}.', [root])} '
                '${tr('Složky a soubory můžeš do {0} kopírovat ve velkém. Název a obrázek rádia se berou z tagů souboru.', [LibraryService.radioFolderName])}',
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
            child: Text(tr('ÚSPORA MÍSTA'), style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
          ),
          _ShrinkCard(app: app, books: false),
          const SizedBox(height: 10),
          _ShrinkCard(app: app, books: true),
          if (Plat.liveActivities) _ToggleRow(
            label: tr('Živá aktivita'),
            note: tr('Průběh převodu i na zamčené obrazovce a v Dynamic Islandu.'),
            value: app.liveActivity,
            onChanged: app.setLiveActivity,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              Plat.desktop
                  ? tr('Převod běží v počítači. Nech aplikaci otevřenou. Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.')
                  : tr('Převod běží v telefonu, hodina zvuku trvá zhruba minutu. Nech aplikaci otevřenou '
                      '(nebo ať hraje rádio). Názvy, obrázky, frekvence, předvolby i rozehrané kapitoly zůstanou.'),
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
        title: Text(books ? tr('Zmenšit audioknihy?') : tr('Zmenšit rádia?'), style: RetroText.title(22)),
        content: Text(
          tr(
            books
                ? tr('Všechny audioknihy se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.')
                : tr('Všechna rádia se převedou do {0}. Původní soubory se po úspěšném převodu smažou, vrátit to nejde. Soubory, které už jsou úsporné, se přeskočí.'),
            [tr(q.note).split(',').first],
          ),
          style: RetroText.mono(19, color: RetroColors.textDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Zrušit'), style: RetroText.mono(20, color: RetroColors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Zmenšit'), style: RetroText.mono(20, color: RetroColors.teal)),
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
            Text(tr(q.label), style: RetroText.mono(17, color: selected ? RetroColors.onAccent : RetroColors.text)),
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
              Text(books ? tr('AUDIOKNIHY') : tr('RÁDIA'), style: RetroText.mono(20, color: RetroColors.text, spacing: 1.5)),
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
              child: Text(tr(q.noteFor(books)), style: RetroText.mono(17, color: RetroColors.textDim)),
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
                      ? (books ? tr('Počkej, převádí se rádia') : tr('Počkej, převádí se audioknihy'))
                      : empty
                          ? (books ? tr('Žádné audioknihy') : tr('Žádná rádia'))
                          : (books ? tr('Zmenšit audioknihy') : tr('Zmenšit rádia')),
                  style: RetroText.mono(20, color: canStart ? RetroColors.onAccent : RetroColors.textDim),
                ),
              ),
            ),
            if (!sh.running && sh.books == books && sh.converted > 0) ...[
              const SizedBox(height: 8),
              Text(tr('Naposledy ušetřeno {0} ({1} souborů).', [formatBytes(sh.savedBytes), sh.converted]),
                  style: RetroText.mono(17, color: RetroColors.textDim)),
            ],
          ] else ...[
            Text(
                tr('Převádím {0} z {1}: {2} ({3})',
                    [sh.done + 1, sh.total, sh.current ?? '', formatBytes(sh.currentBytes)]),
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
                tr('Zatím ušetřeno {0}. Velké soubory trvají déle, malé a už úsporné se přeskočí hned.',
                    [formatBytes(sh.savedBytes)]),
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
                child: Text(tr('Zastavit po tomto souboru'), style: RetroText.mono(19, color: RetroColors.textDim)),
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
                            tr(Visualizer.modeNames[i]),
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
        _heading(tr('DYNAMIKA')),
        Row(
          children: [
            Text(tr('Klidná'), style: RetroText.mono(18, color: RetroColors.textDim)),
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
            Text(tr('Divoká'), style: RetroText.mono(18, color: RetroColors.textDim)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            app.visDyn < 0.35
                ? tr('Plynulý, klidný pohyb.')
                : (app.visDyn < 0.65
                    ? tr('Normální reakce na hudbu.')
                    : tr('Využije celý rozsah, rychle poskakuje do rytmu.')),
            style: RetroText.mono(17, color: RetroColors.textFaint),
          ),
        ),
        const SizedBox(height: 22),
        _heading(tr('BARVY')),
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
                          tr(VisScheme.all[i].name),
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
        _heading(tr('ROZBOR ZVUKU')),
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
              status = tr('Zatím žádná rádia.');
            } else if (missing == 0) {
              status = tr('Hotovo: všech {0} skladeb je rozebraných.', [all.length]);
            } else if (busy) {
              status = tr('Rozebírám na pozadí: {0} z {1} hotovo…', [done, all.length]);
            } else {
              status = tr('Rozebráno {0} z {1}. Zbytek se nepovedl.', [done, all.length]);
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
                    tr('Každé rádio se rozebere jen jednou, výsledek zůstane ve složce {0}. Když rádio smažeš nebo nahradíš, jeho rozbor se smaže sám.', [VisualAnalyzer.folderName]),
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
                      child: Text(tr('Rozebrat chybějící'), style: RetroText.mono(20, color: RetroColors.onAccent)),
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
          tab((Plat.desktop ? tr('Podle systému') : tr('Podle telefonu')), system, () => Skin.setFollowSystem(true)),
          const SizedBox(width: 2),
          tab(tr('Natrvalo'), !system, () => Skin.setFollowSystem(false)),
        ],
      ),
    );
  }
}

// ---------- pomocne dialogy ----------

PreferredSizeWidget retroAppBar(BuildContext context, String title, {List<Widget>? actions, VoidCallback? onClose}) {
  return AppBar(
    leading: onClose == null ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: onClose),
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
              child: Text(tr('Zrušit'), style: RetroText.mono(21, color: RetroColors.textDim)),
            ),
            TextButton(onPressed: submit, child: Text(tr('Uložit'), style: RetroText.mono(21, color: RetroColors.teal))),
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
          child: Text(tr('Zrušit'), style: RetroText.mono(21, color: RetroColors.textDim)),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(tr('Smazat'), style: RetroText.mono(21, color: RetroColors.red)),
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
          child: Text(tr('VZHLED A IKONA'), style: RetroText.mono(18, color: RetroColors.textDim, spacing: 2)),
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
                  label: tr('Téma'),
                  value: Skin.followSystem ? (Plat.desktop ? tr('Podle systému') : tr('Podle telefonu')) : tr(Skin.byId(Skin.fixedId).name),
                  onTap: () => _open(tr('TÉMA'), () => const _ThemePage()),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              ValueListenableBuilder<String>(
                valueListenable: AppIcons.current,
                builder: (context, id, __) => _NavRow(
                  label: tr('Ikona aplikace'),
                  value: tr(AppIcons.byId(id).name),
                  onTap: () => _open(tr('IKONA APLIKACE'), () => const _IconPage()),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: tr('Video vizualizace'),
                value: app.wmpRandom ? tr('Náhodně') : tr(WmpVisual.presetNames[app.wmpPreset % WmpVisual.presetCount]),
                onTap: () => _open(
                  tr('VIDEO VIZUALIZACE'),
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _WmpPage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              ValueListenableBuilder<String>(
                valueListenable: L.mode,
                builder: (context, mode, _) => _NavRow(
                  label: tr('Jazyk'),
                  value: tr(L.modes[mode] ?? ''),
                  onTap: () => _open(tr('JAZYK'), () => const _LangPage()),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: tr('Šum při ladění'),
                value: app.noiseOn ? '${(app.noiseVolume * 100).round()} %' : tr('Vypnutý'),
                onTap: () => _open(
                  tr('ŠUM PŘI LADĚNÍ'),
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _NoisePage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: tr('Oznámení'),
                value: tr('{0} z {1}', [app.popsOn, AppController.popupKinds.length]),
                onTap: () => _open(
                  tr('OZNÁMENÍ'),
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _PopupsPage(app: app)),
                ),
              ),
              if (Plat.liveActivities) Container(height: 1.5, color: RetroColors.borderDim),
              if (Plat.liveActivities) _NavRow(
                label: tr('Živá aktivita'),
                value: app.livePlayer ? tr('Zapnutá') : tr('Vypnutá'),
                onTap: () => _open(
                  tr('ŽIVÁ AKTIVITA'),
                  () => ListenableBuilder(listenable: app, builder: (context, _) => _LivePage(app: app)),
                ),
              ),
              Container(height: 1.5, color: RetroColors.borderDim),
              _NavRow(
                label: tr('Vizualizér'),
                value: tr(Visualizer.modeNames[app.visMode]),
                onTap: () => _open(
                  tr('VIZUALIZÉR'),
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
                  _forDark ? tr('Vzhled v tmavém režimu.') : tr('Vzhled ve světlém režimu.'),
                  style: RetroText.mono(17, color: RetroColors.textFaint),
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (final p in RetroPalette.all)
              _PickRow(
                leading: _PaletteSwatch(p),
                title: tr(p.name),
                note: p.isLight ? tr('světlý') : tr('tmavý'),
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
        tab(tr('Světlý režim'), Icons.light_mode_rounded, !forDark, false),
        const SizedBox(width: 8),
        tab(tr('Tmavý režim'), Icons.dark_mode_rounded, forDark, true),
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
              title: tr(o.name),
              selected: o.id == current,
              onTap: () async {
                final ok = await AppIcons.set(o);
                if (!ok && context.mounted) _toast(context, tr('Ikonu se nepodařilo změnit'));
              },
            );
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
          children: [
            section(tr('NEON')),
            for (final o in AppIcons.all.where((o) => !o.container)) row(o),
            section(tr('KONTEJNER')),
            for (final o in AppIcons.all.where((o) => o.container)) row(o),
            const SizedBox(height: 14),
            Text(
              Plat.ios
                  ? tr('Po změně ikony iPhone ukáže krátké upozornění, to je normální.')
                  : Plat.android
                      ? tr('Ikona na ploše se může změnit až za pár vteřin.')
                      : Plat.mac
                          ? tr('Ikona se mění v Docku, dokud aplikace běží.')
                          : tr('Ikona se mění na hlavním panelu, dokud aplikace běží.'),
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
                  tr(e.key),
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
          tr('Efekt na displeji místo obrázku alba: ze starého Windows Media Playeru a z Winampu (Geiss). '
          'Zapíná se přepínačem vlevo nahoře na obrázku, klepnutím na efekt přepneš na další.'),
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: tr('Náhodně střídat a míchat'),
          note: tr('Jako originál: efekty se samy mění do rytmu a občas se dva smíchají dohromady.'),
          value: app.wmpRandom,
          onChanged: app.setWmpRandom,
        ),
        if (app.wmpRandom) ...[
          const SizedBox(height: 12),
          _caption(tr('Jak často')),
          _chips<double>(intervals, app.wmpInterval, app.setWmpInterval),
          const SizedBox(height: 14),
          _caption(tr('Které efekty')),
          _chips<int>(styles, app.wmpStyle, app.setWmpStyle),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 12),
        _caption(tr('Skládání efektů na sebe')),
        _chips<int>(stacks, app.wmpStack, app.setWmpStack),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Text(
            tr('Na hlavní efekt se pokládají další (Windows na Windows, Geiss na Geisse) a samy se '
            'střídají. Občas: nanejvýš jeden navíc. Často: jeden až dva.'),
            style: RetroText.mono(17, color: RetroColors.textFaint),
          ),
        ),
        _ToggleRow(
          label: tr('Ukazovat název efektu'),
          value: app.pop('wmp'),
          onChanged: (v) => app.setPop('wmp', v),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            app.wmpRandom ? tr('EFEKTY (ZAČÍNÁ SE VYBRANÝM)') : tr('EFEKT'),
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
                        Text(tr(WmpVisual.presetNames[i]), style: RetroText.mono(18, color: RetroColors.text)),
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
          tr('Nightwave na zamčené obrazovce a v Dynamic Islandu. Na iPhonu musí být živé aktivity '
          'povolené (Nastavení, Nightwave, Živé aktivity).'),
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        _ToggleRow(
          label: tr('Přehrávání a vizualizér'),
          note: tr('Co hraje a pod tím svítící sloupce vizualizéru do rytmu (iOS je obnovuje asi jednou '
              'za sekundu). U audioknihy postup kapitoly. Ovládání je v přehrávači na zamčené obrazovce.'),
          value: app.livePlayer,
          onChanged: app.setLivePlayer,
        ),
        _ToggleRow(
          label: tr('Zmenšování souborů'),
          note: tr('Průběh převodu v Úspoře místa.'),
          value: app.liveActivity,
          onChanged: app.setLiveActivity,
        ),
      ],
    );
  }
}

/// Vyber jazyka aplikace.
class _LangPage extends StatelessWidget {
  const _LangPage();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: L.mode,
        builder: (context, mode, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          for (final e in L.modes.entries)
            _PickRow(
              leading: const Icon(Icons.language_rounded, size: 30),
              title: tr(e.value),
              selected: e.key == mode,
              onTap: () => L.set(e.key),
            ),
        ],
        ),
      );
}

/// Android: vysvetli a otevre povoleni pristupu ke slozce Nightwave.
Future<void> askForStorage(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: RetroColors.panel,
      title: Text(tr('Složka Nightwave v telefonu'), style: RetroText.title(22)),
      content: Text(
        tr('Aby se rádia a audioknihy daly kopírovat ve velkém, může mít Nightwave vlastní složku přímo v úložišti telefonu. Android k tomu chce povolit přístup ke všem souborům. Bez toho aplikace funguje taky, jen se soubory přidávají po jednom.'),
        style: RetroText.mono(19, color: RetroColors.textDim),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr('Teď ne'), style: RetroText.mono(20, color: RetroColors.textDim)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr('Povolit'), style: RetroText.mono(20, color: RetroColors.teal)),
        ),
      ],
    ),
  );
  if (ok == true) await AudioAnalyzer.openStorageSettings();
}

/// Sum pri prepinani stanic: vypnout nebo zeslabit.
class _NoisePage extends StatelessWidget {
  const _NoisePage({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          Text(
            tr('Krátké zašumění jako u starého rádia. Když ho vypneš, stanice se přepnou rychle a potichu.'),
            style: RetroText.mono(17, color: RetroColors.textFaint),
          ),
          const SizedBox(height: 8),
          _ToggleRow(label: tr('Šum při přepínání stanic'), value: app.noiseOn, onChanged: app.setNoiseOn),
          const SizedBox(height: 14),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: app.noiseOn ? 1 : 0.35,
            child: IgnorePointer(
              ignoring: !app.noiseOn,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(tr('Hlasitost šumu'), style: RetroText.mono(21))),
                      Text('${(app.noiseVolume * 100).round()} %', style: RetroText.mono(21, color: RetroColors.amber)),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: RetroColors.amber,
                      inactiveTrackColor: RetroColors.borderDim,
                      thumbColor: RetroColors.text,
                      overlayColor: RetroColors.amber.withValues(alpha: 0.15),
                      trackHeight: 6,
                    ),
                    child: Slider(
                      min: 0.05,
                      value: app.noiseVolume.clamp(0.05, 1.0),
                      onChanged: app.setNoiseVolume,
                      onChangeEnd: (_) => app.audio.previewNoise(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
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
          tr('Která krátká oznámení se mají ukazovat. Chybová hlášení se ukážou vždy.'),
          style: RetroText.mono(17, color: RetroColors.textFaint),
        ),
        const SizedBox(height: 8),
        for (final e in AppController.popupKinds.entries)
          _ToggleRow(
            label: tr(e.value),
            value: app.pop(e.key),
            onChanged: (v) => app.setPop(e.key, v),
          ),
      ],
    );
  }
}
