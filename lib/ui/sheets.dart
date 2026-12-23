import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n.dart';
import '../core/app_controller.dart';
import 'theme.dart';

Future<T?> showRetroSheet<T>(BuildContext context, {required String heading, required Widget Function(BuildContext) builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scroll) => Container(
        decoration: BoxDecoration(
          color: RetroColors.panel,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(top: BorderSide(color: RetroColors.border, width: 2)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(color: RetroColors.textFaint, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(height: 12),
            Text(heading, style: RetroText.mono(19, color: RetroColors.textDim, spacing: 2)),
            const SizedBox(height: 8),
            Expanded(
              child: PrimaryScrollController(controller: scroll, child: builder(ctx)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Radek seznamu ve stylu Poolsuite: tucny nazev, popisek, vybrany je inverzni.
class RetroListTile extends StatelessWidget {
  const RetroListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    String? selectedLabel,
    this.leading,
    this.live = false,
    this.numbers = false,
    this.badge,
  }) : _selectedLabel = selectedLabel;

  /// Znacka pred stavem vpravo (u kapitol fajfka nebo hodinky).
  final Widget? badge;

  final String title;
  final String subtitle;

  /// Podtitulek s cisly (kapitoly): citelnejsi pismo jako u predvoleb.
  final bool numbers;
  final bool selected;
  final VoidCallback onTap;
  final String? _selectedLabel;
  String get selectedLabel => _selectedLabel ?? tr('Hraje');
  final Widget? leading;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? RetroColors.onText : RetroColors.text;
    final dim = selected ? RetroColors.onText.withValues(alpha: 0.7) : RetroColors.textDim;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? RetroColors.text : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // U audioknih (cisla v nazvech) stejne pismo jako kanal u radia,
                  // v pixelovem pismu vypada 2 jako S.
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: numbers ? RetroText.mono(25, color: fg) : RetroText.title(21, color: fg)),
                  const SizedBox(height: 4),
                  Text(
                    numbers ? subtitle.toUpperCase() : subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: numbers ? RetroText.condensed(19, color: dim, spacing: 1.2) : RetroText.mono(19, color: dim),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (badge != null) ...[badge!, const SizedBox(width: 10)],
            if (selected)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (live)
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: RetroColors.red),
                    ),
                  Text(selectedLabel, style: RetroText.mono(19, color: fg)),
                ],
              )
            else
              Icon(Icons.play_arrow_rounded, color: fg, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Rozbalovaci okno z loga: vyber slozky (skupiny radii).
Future<void> showFolderSheet(BuildContext context, AppController app, {required VoidCallback onManage}) {
  return showRetroSheet(
    context,
    heading: tr('SLOŽKY S RÁDII'),
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) => ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          for (var i = 0; i < app.folders.length; i++)
            RetroListTile(
              title: app.folders[i].name,
              subtitle: app.folders[i].countLabel,
              selected: i == app.folderIndex,
              selectedLabel: app.isOn ? tr('Hraje') : tr('Vybráno'),
              live: app.isOn,
              onTap: () {
                app.selectFolder(i);
                Navigator.of(ctx).pop();
              },
            ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SheetAction(
              icon: Icons.tune_rounded,
              label: tr('Spravovat složky a rádia'),
              onTap: () {
                Navigator.of(ctx).pop();
                onManage();
              },
            ),
          ),
        ],
      ),
    ),
  );
}

/// Vyber stanice v aktualni slozce.
Future<void> showStationSheet(BuildContext context, AppController app) {
  return showRetroSheet(
    context,
    heading: tr('STANICE · {0}', [(app.folder?.name ?? '').toUpperCase()]),
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) => ListView.builder(
        padding: const EdgeInsets.only(bottom: 30),
        itemCount: app.stations.length,
        itemBuilder: (ctx, i) {
          final s = app.stations[i];
          return RetroListTile(
            title: s.title,
            subtitle: 'FM ${s.frequency} · ${s.subtitle}',
            selected: i == app.stationIndex,
            selectedLabel: app.isOn ? tr('Živě') : tr('Naladěno'),
            live: app.isOn,
            leading: StationThumb(path: s.artPath, size: 46),
            onTap: () {
              app.selectStation(i);
              Navigator.of(ctx).pop();
            },
          );
        },
      ),
    ),
  );
}

class StationThumb extends StatelessWidget {
  const StationThumb({super.key, required this.path, this.size = 46});
  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: RetroColors.bezel,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: RetroColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: path == null
          ? Icon(Icons.radio_rounded, color: RetroColors.textFaint, size: 22)
          : Image.file(File(path!), fit: BoxFit.cover, cacheWidth: (size * 3).round(),
              errorBuilder: (_, __, ___) => Icon(Icons.radio_rounded, color: RetroColors.textFaint)),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: RetroColors.border, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: RetroColors.text, size: 20),
            const SizedBox(width: 8),
            Text(label, style: RetroText.mono(21)),
          ],
        ),
      ),
    );
  }
}

/// Rozbalovaci okno z loga v rezimu audioknih: seznam knih.
Future<void> showBookSheet(BuildContext context, AppController app, {required VoidCallback onManage}) {
  return showRetroSheet(
    context,
    heading: tr('AUDIOKNIHY'),
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) => ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          for (var i = 0; i < app.books.length; i++)
            RetroListTile(
              title: app.books[i].name,
              subtitle: app.bookProgressLabel(app.books[i]),
              numbers: true,
              selected: i == app.bookIndex,
              selectedLabel: app.isOn ? tr('Hraje') : tr('Vybráno'),
              live: app.isOn,
              leading: StationThumb(path: app.books[i].artPath, size: 46),
              onTap: () {
                app.selectBook(i);
                Navigator.of(ctx).pop();
              },
            ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SheetAction(
              icon: Icons.tune_rounded,
              label: tr('Spravovat audioknihy'),
              onTap: () {
                Navigator.of(ctx).pop();
                onManage();
              },
            ),
          ),
        ],
      ),
    ),
  );
}

/// Seznam kapitol aktualni knihy.
Future<void> showEpisodeSheet(BuildContext context, AppController app) {
  return showRetroSheet(
    context,
    heading: tr('KAPITOLY · {0}', [(app.book?.name ?? '').toUpperCase()]),
    builder: (ctx) => ListenableBuilder(
      listenable: app,
      builder: (ctx, _) {
        final current = app.episodeIndex;
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 30),
          itemCount: app.episodes.length,
          itemBuilder: (ctx, i) {
            final e = app.episodes[i];
            final state = app.chapterState(e);
            final done = state == -1;
            final started = state > 0;
            final mins = (state / 60000).floor();
            final fg = i == current ? RetroColors.onText : null;
            return RetroListTile(
              title: e.title,
              subtitle: done
                  ? tr('Dohráno · {0}', [e.format])
                  : started
                      ? (mins < 1 ? tr('Rozposloucháno · méně než minuta') : tr('Rozposloucháno · {0} min', [mins]))
                      : e.format,
              numbers: true,
              selected: i == current,
              // Fajfka = kapitola dohraná, hodinky = rozposlouchaná.
              badge: done
                  ? Icon(Icons.check_circle_rounded, size: 22, color: fg ?? RetroColors.teal)
                  : started
                      ? Icon(Icons.schedule_rounded, size: 22, color: fg ?? RetroColors.amber)
                      : null,
              selectedLabel: app.isOn ? tr('Posloucháš') : tr('Pozastaveno'),
              live: app.isOn,
              leading: SizedBox(
                width: 34,
                child: Text(
                  (i + 1).toString().padLeft(2, '0'),
                  style: RetroText.condensed(26,
                      color: i == current ? RetroColors.onText : (done ? RetroColors.textFaint : RetroColors.amber)),
                ),
              ),
              onTap: () {
                app.selectEpisode(i);
                Navigator.of(ctx).pop();
              },
            );
          },
        );
      },
    ),
  );
}
