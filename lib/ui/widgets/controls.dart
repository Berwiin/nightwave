import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n.dart';
import '../../core/plat.dart';
import '../theme.dart';
import 'blink.dart';
import 'retro_button.dart';
import 'surface.dart';

/// Dve uzke stupnice hlasitosti vedle sebe: vlevo telefon, vpravo jen tahle
/// aplikace. Klepnuti na kteroukoli ikonku nahore prepne vyber (jako
/// play/pauza). Tahnuti po stupnici ovlada a vybere prave tu stupnici.
/// Hardwarova tlacitka vzdy meni telefon.
class VolumeBar extends StatelessWidget {
  const VolumeBar({
    super.key,
    required this.phone,
    required this.app,
    required this.appSelected,
    required this.onPhone,
    required this.onApp,
    required this.onSelect,
    this.segments = 16,
  });

  final double phone;
  final double app;
  final bool appSelected;
  final ValueChanged<double> onPhone;
  final ValueChanged<double> onApp;

  /// Vyber stupnice (true = aplikace).
  final ValueChanged<bool> onSelect;
  final int segments;

  @override
  Widget build(BuildContext context) {
    return Surface(
      radius: 9,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: _MiniBar(
              icon: Plat.desktop ? Icons.computer_rounded : Icons.phone_iphone_rounded,
              value: phone,
              selected: !appSelected,
              accent: null,
              segments: segments,
              onChanged: (v) {
                if (appSelected) onSelect(false);
                onPhone(v);
              },
              onSelect: () => onSelect(!appSelected),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _MiniBar(
              icon: Icons.radio_rounded,
              value: app,
              selected: appSelected,
              accent: RetroColors.pink,
              segments: segments,
              onChanged: (v) {
                if (!appSelected) onSelect(true);
                onApp(v);
              },
              onSelect: () => onSelect(!appSelected),
            ),
          ),
        ],
      ),
    );
  }
}

/// Jedna uzka stupnice s ikonkou nahore.
class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.icon,
    required this.value,
    required this.selected,
    required this.accent,
    required this.segments,
    required this.onChanged,
    required this.onSelect,
  });

  final IconData icon;
  final double value;
  final bool selected;

  /// Barva rozsvicenych dilku (null = zelena / zluta / cervena).
  final Color? accent;
  final int segments;
  final ValueChanged<double> onChanged;
  final VoidCallback onSelect;

  static const _head = 22.0;

  void _update(Offset local, Size size) {
    if (local.dy < _head) return;
    final v = 1.0 - ((local.dy - _head) / (size.height - _head)).clamp(0.0, 1.0);
    final snapped = (v * segments).round() / segments;
    if (snapped != value) {
      HapticFeedback.selectionClick();
      onChanged(snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final lit = (value * segments).round();
      final headColor = selected ? (accent ?? RetroColors.teal) : RetroColors.textFaint;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (d) => _update(d.localPosition, size),
        onVerticalDragUpdate: (d) => _update(d.localPosition, size),
        onTapDown: (d) {
          if (d.localPosition.dy < _head) {
            HapticFeedback.selectionClick();
            onSelect();
          } else {
            _update(d.localPosition, size);
          }
        },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: selected ? 1 : 0.45,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 16,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: selected ? headColor : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: headColor, width: 1.1),
                ),
                child: Icon(icon, size: 11, color: selected ? RetroColors.onAccent : headColor),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Column(
                  children: [
                    for (var i = segments; i >= 1; i--)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 1.1),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(1.5),
                            color: i <= lit ? _segColor(i) : RetroColors.borderDim,
                            boxShadow: i <= lit && selected
                                ? [BoxShadow(color: _segColor(i).withValues(alpha: 0.45), blurRadius: 4)]
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Color _segColor(int i) {
    final a = accent;
    if (a != null) return a;
    final f = i / segments;
    if (f > 0.84) return RetroColors.red;
    if (f > 0.66) return RetroColors.amber;
    return RetroColors.teal;
  }
}

/// Mrizka reproduktoru s napisem DYNAMIC STEREO jako na prehravacich z 90. let:
/// rada tecek, nahore uprostred vyrez, ve kterem je tucny napis. Velikost
/// vyrezu se pocita z napisu, takze se tecky nikdy neprekryvaji s textem.
/// Vzhled nezavisi na tom, jestli radio hraje.
class SpeakerGrille extends StatelessWidget {
  const SpeakerGrille({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: CustomPaint(
        size: Size.infinite,
        painter: _GrillePainter(color: RetroColors.text, text: RetroText.sticker(9.5, color: RetroColors.text)),
      ),
    );
  }
}

class _GrillePainter extends CustomPainter {
  _GrillePainter({required this.color, required this.text});
  final Color color;
  final TextStyle text;

  static const _pitch = 6.0;
  static const _dot = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = ((size.width.clamp(0.0, 128.0) - _dot * 2) / _pitch).floor() + 1;
    final rows = ((size.height - _dot * 2) / _pitch).floor() + 1;
    if (cols < 6 || rows < 4) return;
    final gridW = (cols - 1) * _pitch;
    final gridH = (rows - 1) * _pitch;
    final ox = (size.width - gridW) / 2;
    final oy = (size.height - gridH) / 2;

    // Napis na dva radky, vystredeny nahore.
    final tp = TextPainter(
      text: TextSpan(style: text.copyWith(height: 1.05), text: 'DYNAMIC\nSTEREO'),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();

    // Vyrez: kolik sloupcu a radku tecek zabere napis (plus okraj).
    final notchCols = ((tp.width + _pitch * 1.2) / _pitch).ceil();
    final firstNotchCol = ((cols - notchCols) / 2).floor();
    final lastNotchCol = firstNotchCol + notchCols;
    final notchRows = ((tp.height + 2) / _pitch).ceil();

    final paint = Paint()..color = color;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        // Zaoblene rohy celeho tvaru.
        final corner = (r == 0 || r == rows - 1) && (c == 0 || c == cols - 1);
        final inNotch = r < notchRows && c >= firstNotchCol && c <= lastNotchCol;
        if (corner || inNotch) continue;
        canvas.drawCircle(Offset(ox + c * _pitch, oy + r * _pitch), _dot, paint);
      }
    }
    final notchCenterX = ox + (firstNotchCol + lastNotchCol) / 2 * _pitch;
    tp.paint(canvas, Offset(notchCenterX - tp.width / 2, oy - _dot));
    tp.dispose();
  }

  @override
  bool shouldRepaint(covariant _GrillePainter old) => old.color != color || old.text != text;
}

/// Prepinac/kontrolka ON AIR vpravo nahore.
class OnAirLamp extends StatelessWidget {
  const OnAirLamp({super.key, required this.onAir, this.onTap});
  final bool onAir;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: RetroColors.bezel,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: RetroColors.border, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              alignment: Alignment.center,
              child: Blink(
                enabled: onAir,
                period: const Duration(milliseconds: 1400),
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: onAir ? RetroColors.red : const Color(0xFF3B1A16),
                    boxShadow: onAir
                        ? [BoxShadow(color: RetroColors.red, blurRadius: 10, spreadRadius: 1)]
                        : null,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: onAir ? RetroColors.text : RetroColors.panelHi,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('ON', style: RetroText.tiny(9, color: onAir ? RetroColors.bg : RetroColors.textFaint)),
                  Text('AIR', style: RetroText.tiny(9, color: onAir ? RetroColors.bg : RetroColors.textFaint)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Radek "Kanál: Nazev ▾" pod obrazovkou.
class ChannelSelector extends StatelessWidget {
  const ChannelSelector({super.key, required this.label, this.onTap, required this.prefix});
  final String label;
  final String prefix;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: Surface(
        height: 48,
        radius: 9,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Text(prefix, style: RetroText.mono(22, color: RetroColors.textDim)),
            Expanded(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: RetroText.mono(22)),
            ),
            Icon(Icons.arrow_drop_down_rounded, color: RetroColors.text, size: 30),
          ],
        ),
      ),
    );
  }
}

/// Jedno velke tlacitko: vidi se v nem play i pauza, klepnuti kamkoli prepne.
/// Rozsvicena je ta pulka, ktera odpovida aktualnimu stavu.
/// Ma stejny tvar a vysku jako ostatni skupiny tlacitek.
class PlayPauseToggle extends StatefulWidget {
  const PlayPauseToggle({super.key, required this.playing, this.onTap, this.locked = false});
  final bool playing;
  final VoidCallback? onTap;

  /// Nonstop: misto pauzy je zamek.
  final bool locked;

  @override
  State<PlayPauseToggle> createState() => _PlayPauseToggleState();
}

class _PlayPauseToggleState extends State<PlayPauseToggle> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;

    Widget half(IconData icon, bool lit, double size) => AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          color: lit
              ? RetroColors.lit(RetroColors.teal)
              : _down
                  ? RetroColors.cellPressed
                  : RetroColors.cell,
          alignment: Alignment.center,
          child: Transform.translate(
            offset: Offset(0, _down ? 2 : 0),
            child: Icon(
              icon,
              size: size,
              color: !enabled
                  ? RetroColors.textFaint
                  : lit
                      ? RetroColors.onAccent
                      : RetroColors.textDim,
            ),
          ),
        );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              HapticFeedback.mediumImpact();
              widget.onTap!();
            }
          : null,
      child: RetroSegment(children: [
        half(Icons.play_arrow_rounded, widget.playing, 34),
        half(widget.locked ? Icons.lock_rounded : Icons.pause_rounded, !widget.playing, widget.locked ? 24 : 30),
      ]),
    );
  }
}

/// Prepinac Radio / Audioknihy vedle nastaveni. Stejne tlacitko jako
/// ozubene kolo: nahore radio, dole kniha, aktivni rezim sviti barvou.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.books, required this.onTap});
  final bool books;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget icon(IconData data, bool lit, Color color) => AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 30,
          height: 20,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: lit ? color.withValues(alpha: 0.16) : Colors.transparent,
          ),
          alignment: Alignment.center,
          child: Icon(
            data,
            size: 17,
            color: lit ? color : RetroColors.textFaint,
            shadows: lit ? [Shadow(color: color.withValues(alpha: 0.7), blurRadius: 8)] : null,
          ),
        );

    return RetroButton(
      width: 46,
      height: 52,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon(Icons.radio_rounded, !books, RetroColors.teal),
          const SizedBox(height: 2),
          icon(Icons.menu_book_rounded, books, RetroColors.amber),
        ],
      ),
    );
  }
}

/// Jedna predvolba jako na autoradiu: cislo a nazev stanice.
class PresetButton extends StatefulWidget {
  const PresetButton({
    super.key,
    required this.number,
    required this.name,
    required this.active,
    required this.onTap,
    required this.onLongPress,
  });

  final int number;
  final String? name;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<PresetButton> createState() => _PresetButtonState();
}

class _PresetButtonState extends State<PresetButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final empty = widget.name == null;
    final numberColor = widget.active
        ? RetroColors.onAccent
        : empty
            ? RetroColors.textFaint
            : RetroColors.teal;
    final nameColor = widget.active ? RetroColors.onAccent : (empty ? RetroColors.textFaint : RetroColors.text);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onLongPress: () {
        setState(() => _down = false);
        HapticFeedback.heavyImpact();
        widget.onLongPress();
      },
      child: Transform.translate(
        offset: Offset(0, _down ? 2 : 0),
        child: Surface(
        height: 74,
        depth: _down ? 2 : 4,
        color: widget.active ? RetroColors.teal : null,
        glow: widget.active ? RetroColors.teal : null,
        // Pevne rozlozeni: cislo nahore, nazev ve vlastnim poli dole
        // (az na dva radky), nic se neposouva podle delky nazvu.
        child: Stack(
          children: [
            Positioned(
              top: 7,
              left: 0,
              right: 0,
              child: Text(
                '${widget.number}',
                textAlign: TextAlign.center,
                style: RetroText.condensed(23, color: numberColor, spacing: 0),
                textHeightBehavior: const TextHeightBehavior(
                  applyHeightToFirstAscent: false,
                  applyHeightToLastDescent: false,
                ),
              ),
            ),
            Positioned(
              left: 5,
              right: 5,
              bottom: 8,
              height: 34,
              child: Center(
                child: Text(
                  widget.name ?? tr('prázdná'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: RetroText.mono(14, color: nameColor, spacing: 0.3).copyWith(height: 1.1),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
