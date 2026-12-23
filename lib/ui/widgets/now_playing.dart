import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/l10n.dart';
import '../../core/models.dart';
import '../speed_sheet.dart';
import '../theme.dart';
import 'marquee.dart';
import 'surface.dart';

/// Panel s nazvem stanice, blikajici teckou, "zivym" casem a spektrem.
class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({
    super.key,
    required this.station,
    required this.folderName,
    required this.onAir,
    required this.tuning,
    this.visualizer,
    this.detail,
  });

  /// Co prave hraje (u mixovanych radii interpret a pisnicka).
  final String? detail;

  /// Vizualizer dole v panelu (kdyz chybi, ukaze se jednoduche spektrum).
  final Widget? visualizer;

  final Station? station;
  final String? folderName;
  final bool onAir;
  final bool tuning;

  @override
  Widget build(BuildContext context) {
    final String title;
    final String subtitle;
    if (tuning) {
      title = tr('Ladím…');
      subtitle = tr('Chvilku strpení');
    } else if (station == null) {
      title = tr('Ticho v éteru');
      subtitle = tr('Žádná stanice');
    } else {
      title = station!.title;
      subtitle = detail ?? station!.subtitle;
    }

    return Surface(
      radius: 9,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: MarqueeText(title, style: RetroText.title(24)),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: MarqueeText(subtitle, style: RetroText.mono(20, color: RetroColors.textDim)),
          ),
          const SizedBox(height: 5),
          _StatusLine(state: tuning ? tr('LADÍM') : (onAir ? tr('ŽIVĚ') : tr('VYPNUTO')), live: onAir && !tuning, folderName: folderName),
          const SizedBox(height: 6),
          Expanded(
            child: visualizer ??
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(height: 22, child: Spectrum(active: onAir && !tuning)),
                ),
          ),
        ],
      ),
    );
  }
}

/// Stav s pevnou sirkou (ZIVE / VYPNUTO / LADIM) a za nim skupina.
/// Skupina zacina vzdy na stejnem miste, at je stav jakkoli dlouhy.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state, required this.live, required this.folderName});
  final String state;
  final bool live;
  final String? folderName;

  @override
  Widget build(BuildContext context) {
    final color = live ? RetroColors.red : RetroColors.textDim;
    return Row(
      children: [
        Container(
          // V nekterych jazycich je stav delsi (IN DIRETTA), ramecek povoli.
          constraints: const BoxConstraints(minWidth: 84),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 1.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(state, style: RetroText.mono(17, color: color)),
        ),
        const SizedBox(width: 9),
        if (folderName != null)
          Expanded(
            child: Text(folderName!.toUpperCase(),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: RetroText.mono(18, color: RetroColors.textFaint)),
          ),
      ],
    );
  }
}

/// Fejkove spektrum jako na starem prehravaci. Pri pauze lezi na nule.
class Spectrum extends StatefulWidget {
  const Spectrum({super.key, required this.active});
  final bool active;

  @override
  State<Spectrum> createState() => _SpectrumState();
}

class _SpectrumState extends State<Spectrum> with SingleTickerProviderStateMixin {
  static const _bars = 56;
  final _rnd = Random();
  late final List<double> _h = List.filled(_bars, 0.08);
  late final List<double> _target = List.filled(_bars, 0.08);
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void didUpdateWidget(covariant Spectrum oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Po zapnuti radia se animace znovu rozbehne.
    if (widget.active && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    if (elapsed - _last < const Duration(milliseconds: 70)) return;
    _last = elapsed;
    var changed = false;
    for (var i = 0; i < _bars; i++) {
      if (widget.active) {
        if (_rnd.nextDouble() < 0.35) {
          // basy vlevo vyssi, vysky vpravo nizsi, obcas spicka
          final tilt = 1.0 - (i / _bars) * 0.55;
          final peak = _rnd.nextDouble() < 0.08 ? 0.35 : 0.0;
          _target[i] = (0.12 + _rnd.nextDouble() * 0.65 * tilt + peak).clamp(0.05, 1.0);
        }
      } else {
        _target[i] = 0.06;
      }
      final next = _h[i] + (_target[i] - _h[i]) * 0.45;
      if ((next - _h[i]).abs() > 0.002) changed = true;
      _h[i] = next;
    }
    if (changed) {
      setState(() {});
    } else if (!widget.active) {
      // Pri pauze se sloupce usadi a animace se uplne zastavi (setri baterii).
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: CustomPaint(painter: _SpectrumPainter(List.of(_h)), size: Size.infinite));
  }
}

class _SpectrumPainter extends CustomPainter {
  _SpectrumPainter(this.h);
  final List<double> h;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / h.length;
    final paint = Paint()..color = RetroColors.text;
    final faint = Paint()..color = RetroColors.textFaint;
    for (var i = 0; i < h.length; i++) {
      final bh = max(2.0, h[i] * size.height);
      final x = i * w;
      canvas.drawRect(Rect.fromLTWH(x, size.height - bh, max(1.5, w * 0.55), bh), h[i] > 0.1 ? paint : faint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumPainter old) => true;
}

/// Panel audioknihy: kapitola, kniha, rychlost a posuvnik s casy.
class BookPanel extends StatelessWidget {
  const BookPanel({
    super.key,
    required this.episode,
    required this.bookName,
    required this.chapterLabel,
    required this.playing,
    required this.positionStream,
    required this.duration,
    required this.speed,
    required this.onSeek,
    required this.onSpeed,
  });

  final Station? episode;
  final String? bookName;
  final String chapterLabel;
  final bool playing;
  final Stream<Duration> positionStream;
  final Duration? duration;
  final double speed;
  final ValueChanged<Duration> onSeek;

  /// Null = stitek s rychlosti se neukaze (okno na sirku ma posuvnik v pultu).
  final VoidCallback? onSpeed;

  @override
  Widget build(BuildContext context) {
    return Surface(
      radius: 9,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  episode?.title ?? tr('Žádná kapitola'),
                  style: RetroText.mono(27, color: RetroColors.text),
                ),
              ),
              if (onSpeed != null) const SizedBox(width: 6),
              if (onSpeed != null) GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSpeed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    border: Border.all(color: RetroColors.amber, width: 1.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(speedLabel(speed), style: RetroText.mono(18, color: RetroColors.amber)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: MarqueeText(
              [if (bookName != null) bookName!, chapterLabel].join(' · '),
              style: RetroText.mono(19, color: RetroColors.textDim),
            ),
          ),
          const Spacer(),
          StreamBuilder<Duration>(
            stream: positionStream,
            builder: (context, snap) => _SeekBar(
              position: snap.data ?? Duration.zero,
              duration: duration ?? Duration.zero,
              onSeek: onSeek,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.position, required this.duration, required this.onSeek});
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _drag;

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.duration.inMilliseconds;
    final live = total > 0 ? (widget.position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0;
    final f = _drag ?? live;
    final shown = Duration(milliseconds: (f * total).round());
    final left = widget.duration - shown;

    return LayoutBuilder(builder: (context, c) {
      double at(Offset p) => (p.dx / c.maxWidth).clamp(0.0, 1.0);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: total > 0 ? (d) => setState(() => _drag = at(d.localPosition)) : null,
        onHorizontalDragUpdate: total > 0 ? (d) => setState(() => _drag = at(d.localPosition)) : null,
        onHorizontalDragEnd: total > 0
            ? (_) {
                final v = _drag ?? live;
                setState(() => _drag = null);
                widget.onSeek(Duration(milliseconds: (v * total).round()));
              }
            : null,
        onTapUp: total > 0 ? (d) => widget.onSeek(Duration(milliseconds: (at(d.localPosition) * total).round())) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 14,
              child: CustomPaint(size: Size.infinite, painter: _TickBarPainter(f, _drag != null)),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(_fmt(shown), style: RetroText.mono(17, color: RetroColors.text)),
                const Spacer(),
                Text(tr('zbývá {0}', [_fmt(left.isNegative ? Duration.zero : left)]),
                    style: RetroText.mono(17, color: RetroColors.textDim)),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// Posuvnik z drobnych LED dilku.
class _TickBarPainter extends CustomPainter {
  _TickBarPainter(this.fraction, this.dragging);
  final double fraction;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    const w = 3.0;
    final n = (size.width / (w + gap)).floor();
    final lit = (fraction * n).round();
    final on = Paint()..color = dragging ? RetroColors.text : RetroColors.amber;
    final off = Paint()..color = RetroColors.borderDim;
    for (var i = 0; i < n; i++) {
      final x = i * (w + gap);
      final h = i == lit ? size.height : size.height * 0.62;
      canvas.drawRect(Rect.fromLTWH(x, (size.height - h) / 2, w, h), i < lit ? on : (i == lit ? on : off));
    }
  }

  @override
  bool shouldRepaint(covariant _TickBarPainter old) => old.fraction != fraction || old.dragging != dragging;
}
