import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_controller.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/plat.dart';
import 'home_screen.dart' show NightwaveLogo;
import 'library_screen.dart';
import 'sheets.dart';
import 'speed_sheet.dart';
import 'theme.dart';
import 'widgets/controls.dart';
import 'widgets/marquee.dart';
import 'widgets/retro_button.dart';
import 'widgets/surface.dart';

// Casti okna na sirku (Mac, Windows a tablet s Androidem): postranni panel
// se slozkami, seznam skladeb, rychlost knihy a okno nastaveni.

/// Sloupec, ktery se plynule zasune doleva (rezim "jen vizualizace").
class SideFold extends StatelessWidget {
  const SideFold({super.key, required this.open, required this.width, required this.child});
  final bool open;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: open ? 1 : 0),
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubic,
        child: child,
        builder: (context, t, child) => t == 0
            ? const SizedBox.shrink()
            : ClipRect(
                clipper: t == 1 ? const _NoClip() : null,
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: t,
                  child: Opacity(opacity: t, child: SizedBox(width: width, child: child)),
                ),
              ),
      );
}

/// Rozbaleny sloupec se nesmi oriznout o stin tlacitek.
class _NoClip extends CustomClipper<Rect> {
  const _NoClip();
  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(20);
  @override
  bool shouldReclip(covariant CustomClipper<Rect> old) => false;
}

/// Radek seznamu pro mys: zvyrazni se pod kurzorem, pravym tlacitkem nabidka.
class DeskRow extends StatefulWidget {
  const DeskRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.trailing,
    this.titleLines = 1,
    this.menu = const {},
  });

  final String title;
  final String? subtitle;
  final Widget Function(Color fg)? leading;
  final Widget Function(Color fg)? trailing;
  final bool selected;
  final int titleLines;
  final VoidCallback onTap;

  /// Nabidka pod pravym tlacitkem: text a akce.
  final Map<String, VoidCallback> menu;

  @override
  State<DeskRow> createState() => _DeskRowState();
}

class _DeskRowState extends State<DeskRow> {
  bool _hover = false;

  Future<void> _menu(Offset at) async {
    if (widget.menu.isEmpty) return;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final p = overlay.globalToLocal(at);
    final pick = await showMenu<String>(
      context: context,
      color: RetroColors.panel,
      position: RelativeRect.fromLTRB(p.dx, p.dy, overlay.size.width - p.dx, overlay.size.height - p.dy),
      items: [
        for (final label in widget.menu.keys)
          PopupMenuItem(value: label, height: 40, child: Text(label, style: RetroText.mono(20))),
      ],
    );
    if (pick != null) widget.menu[pick]!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.selected;
    final fg = on ? RetroColors.onText : RetroColors.text;
    final style = RetroText.mono(21, color: fg, spacing: 0.6);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onSecondaryTapUp: (d) => _menu(d.globalPosition),
        onLongPressStart: Plat.desktop ? null : (d) => _menu(d.globalPosition),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          margin: const EdgeInsets.symmetric(vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: on ? RetroColors.text : (_hover ? RetroColors.text.withValues(alpha: 0.10) : Colors.transparent),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              if (widget.leading != null) ...[widget.leading!(fg), const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Vybrany nazev jezdi, ostatni se ukazou cele po najeti mysi.
                    if (widget.titleLines == 1 && (on || _hover))
                      MarqueeText(widget.title, style: style)
                    else
                      Text(widget.title, maxLines: widget.titleLines, overflow: TextOverflow.ellipsis, style: style),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: RetroText.mono(16, color: on ? fg.withValues(alpha: 0.7) : RetroColors.textDim, spacing: 0.4)),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null) ...[const SizedBox(width: 8), widget.trailing!(fg)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Male ctvercove tlacitko s napovedou po najeti mysi.
class DeskIcon extends StatelessWidget {
  const DeskIcon({super.key, required this.icon, required this.tip, required this.onTap});
  final IconData icon;
  final String tip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        waitDuration: const Duration(milliseconds: 500),
        child: RetroButton(width: 42, height: 42, onTap: onTap, child: Icon(icon, size: 21)),
      );
}

/// Levy panel: logo, prepinac rezimu, slozky nebo knihy, nastaveni.
class DeskSidebar extends StatelessWidget {
  const DeskSidebar({super.key, required this.app, required this.onSettings, required this.onMode});
  final AppController app;
  final VoidCallback onSettings;
  final VoidCallback onMode;

  @override
  Widget build(BuildContext context) {
    final books = app.isBooks;
    final list = books ? app.books : app.folders;
    final index = books ? app.bookIndex : app.folderIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Center(child: NightwaveLogo(books: books, width: 208)),
        const SizedBox(height: 14),
        Surface(
          height: 50,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _tab(tr('Rádia'), Icons.radio_rounded, !books, RetroColors.teal)),
              Container(width: 2, color: RetroColors.borderDim),
              Expanded(child: _tab(tr('Knihy'), Icons.menu_book_rounded, books, RetroColors.amber)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Surface(
            radius: 9,
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
                  child: Text(books ? tr('AUDIOKNIHY') : tr('SLOŽKY'),
                      style: RetroText.mono(17, color: RetroColors.textDim, spacing: 2)),
                ),
                Expanded(
                  child: list.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            books
                                ? tr('Zatím tu nic není. Založ první knihu a nahraj do ní kapitoly.')
                                : tr('Zatím tu nic není. Založ první složku a nahraj do ní rádia.'),
                            style: RetroText.mono(18, color: RetroColors.textDim),
                          ),
                        )
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (context, i) {
                            final f = list[i];
                            return DeskRow(
                              key: ValueKey(f.path),
                              title: f.name,
                              titleLines: 3,
                              subtitle: books ? app.bookProgressLabel(f) : f.countLabel,
                              leading: books
                                  ? (fg) => StationThumb(path: f.artPath, size: 38)
                                  : (fg) => Icon(Icons.folder_rounded, size: 22, color: i == index ? fg : RetroColors.pink),
                              selected: i == index,
                              onTap: () => books ? app.selectBook(i) : app.selectFolder(i),
                              menu: {
                                tr('Přidat soubory…'): () => importFiles(context, app, f, books: books),
                                tr('Otevřít složku'): () => Plat.openFolder(f.path),
                                tr('Přejmenovat'): () => renameCollection(context, app, f),
                                tr('Smazat'): () => deleteCollection(context, app, f, books: books),
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: RetroButton(
                height: 42,
                onTap: onSettings,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.settings_outlined, size: 20),
                    const SizedBox(width: 8),
                    Text(tr('Nastavení'), style: RetroText.mono(20)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            DeskIcon(
              icon: books ? Icons.library_add_rounded : Icons.create_new_folder_outlined,
              tip: books ? tr('Nová audiokniha') : tr('Nová složka'),
              onTap: () => createCollection(context, app, books: books),
            ),
            if (Plat.desktop) ...[
              const SizedBox(width: 8),
              DeskIcon(
                icon: Icons.folder_open_rounded,
                tip: tr('Otevřít složku Nightwave'),
                onTap: () => Plat.openFolder(app.library.root.path),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _tab(String label, IconData icon, bool on, Color accent) => MouseRegion(
        cursor: on ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: on ? null : onMode,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            color: on ? RetroColors.lit(accent) : RetroColors.cell,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: on ? RetroColors.onAccent : RetroColors.textDim),
                const SizedBox(width: 7),
                Text(label, style: RetroText.mono(20, color: on ? RetroColors.onAccent : RetroColors.textDim)),
              ],
            ),
          ),
        ),
      );
}

/// Prostredni sloupec: stanice vybrane slozky nebo kapitoly knihy.
class DeskList extends StatelessWidget {
  const DeskList({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final books = app.isBooks;
    final f = books ? app.book : app.folder;
    final list = books ? app.episodes : app.stations;
    final index = books ? app.episodeIndex : app.stationIndex;
    return Surface(
      radius: 9,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 4, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MarqueeText(f?.name ?? (books ? tr('Přidat knihy') : tr('Přidat rádia')), style: RetroText.mono(24)),
                      const SizedBox(height: 3),
                      Text(f == null ? '' : (books ? f.chapterLabel : f.countLabel),
                          style: RetroText.mono(16, color: RetroColors.textDim)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DeskIcon(
                  icon: Icons.add_rounded,
                  tip: books ? tr('Přidat kapitoly') : tr('Přidat rádia (MP3, FLAC)'),
                  onTap: f == null
                      ? () => createCollection(context, app, books: books)
                      : () => importFiles(context, app, f, books: books),
                ),
              ],
            ),
          ),
          Container(height: 1.5, color: RetroColors.borderDim),
          const SizedBox(height: 6),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        Plat.desktop ? tr('Přetáhni sem soubory nebo celou složku s hudbou.') : tr('Žádná stanice'),
                        textAlign: TextAlign.center,
                        style: RetroText.mono(20, color: RetroColors.textDim),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) => books ? _chapter(context, i, i == index) : _station(context, i, i == index),
                  ),
          ),
        ],
      ),
    );
  }

  Map<String, VoidCallback> _menu(BuildContext context, Station s, VoidCallback play) => {
        tr('Přehrát'): play,
        if (Plat.desktop) tr('Ukázat ve složce'): () => Plat.reveal(s.path),
        tr('Smazat'): () => deleteTrack(context, app, s, books: app.isBooks),
      };

  Widget _station(BuildContext context, int i, bool on) {
    final s = app.stations[i];
    // Stanici, ktera uz hraje, znovu neladit.
    void play() => on && app.isOn ? null : app.selectStation(i);

    return DeskRow(
      key: ValueKey(s.path),
      title: s.title,
      subtitle: s.subtitle,
      selected: on,
      leading: (fg) => StationThumb(path: s.artPath, size: 40),
      trailing: (fg) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(s.frequency, style: RetroText.mono(17, color: on ? fg : RetroColors.pink)),
          const SizedBox(height: 3),
          Text(on && app.isOn ? tr('Živě') : 'FM', style: RetroText.mono(15, color: on ? fg.withValues(alpha: 0.7) : RetroColors.textFaint)),
        ],
      ),
      onTap: play,
      menu: _menu(context, s, play),
    );
  }

  Widget _chapter(BuildContext context, int i, bool on) {
    final e = app.episodes[i];
    final state = app.chapterState(e);
    final mins = (state / 60000).floor();
    return DeskRow(
      key: ValueKey(e.path),
      title: e.title,
      subtitle: state == -1
          ? tr('Dohráno · {0}', [e.format])
          : state > 0
              ? (mins < 1 ? tr('Rozposloucháno · méně než minuta') : tr('Rozposloucháno · {0} min', [mins]))
              : null,
      selected: on,
      leading: (fg) => SizedBox(
        width: 34,
        child: Text((i + 1).toString().padLeft(2, '0'),
            style: RetroText.condensed(22, color: on ? fg : (state == -1 ? RetroColors.textFaint : RetroColors.amber))),
      ),
      trailing: state == 0
          ? null
          : (fg) => Icon(state == -1 ? Icons.check_circle_rounded : Icons.schedule_rounded,
              size: 19, color: on ? fg : (state == -1 ? RetroColors.teal : RetroColors.amber)),
      onTap: () => app.selectEpisode(i),
      menu: _menu(context, e, () => app.selectEpisode(i)),
    );
  }
}

/// Rychlost knihy primo v ovladacim pultu.
class DeskSpeed extends StatelessWidget {
  const DeskSpeed({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return Surface(
      radius: 9,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(child: Text(tr('RYCHLOST ČTENÍ'), style: RetroText.mono(17, color: RetroColors.textDim))),
              Text(speedLabel(app.bookSpeed), style: RetroText.mono(28, color: RetroColors.amber)),
            ],
          ),
          SpeedSlider(app: app, compact: true),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => app.setBookSpeed(1),
              child: Text(tr('Normální rychlost'),
                  style: RetroText.mono(18, color: app.bookSpeed == 1 ? RetroColors.textFaint : RetroColors.text)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nastaveni jako samostatne okno uprostred (podstranky se otviraji v nem).
Future<void> showSettingsWindow(BuildContext context, AppController app) => showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660, maxHeight: 860),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: RetroColors.border, width: 2),
                boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 40, offset: Offset(0, 14))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ScaffoldMessenger(
                  child: Navigator(
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      builder: (_) => LibraryScreen(app: app, books: app.isBooks, onClose: () => Navigator.of(ctx).pop()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

/// Soubory a slozky pretazene do okna: soubory do vybrane slozky, cela
/// slozka se prida jako nova.
class DeskDrop extends StatefulWidget {
  const DeskDrop({super.key, required this.app, required this.child});
  final AppController app;
  final Widget child;

  @override
  State<DeskDrop> createState() => _DeskDropState();
}

class _DeskDropState extends State<DeskDrop> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    if (!Plat.desktop) return widget.child;
    return DropTarget(
      onDragEntered: (_) => setState(() => _over = true),
      onDragExited: (_) => setState(() => _over = false),
      onDragDone: (d) {
        setState(() => _over = false);
        importDropped(context, widget.app, [for (final f in d.files) f.path]);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_over)
            IgnorePointer(
              child: Container(
                margin: const EdgeInsets.all(12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: RetroColors.bg.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RetroColors.teal, width: 3),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.library_music_rounded, size: 72, color: RetroColors.teal),
                    const SizedBox(height: 14),
                    Text(widget.app.isBooks ? tr('Pusť a přidám do audioknih') : tr('Pusť a přidám do rádií'),
                        style: RetroText.mono(30)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
