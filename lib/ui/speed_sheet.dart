import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/l10n.dart';
import 'theme.dart';
import 'widgets/retro_button.dart';

/// Rychlost audioknihy jako text: 1,0× nebo 1,25×.
String speedLabel(double v) {
  var s = v.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  return '${L.en.value ? s : s.replaceAll('.', ',')}×';
}

/// Vyjizdejici nabidka s posuvnikem rychlosti. Zmena je hned slyset.
Future<void> showSpeedSheet(BuildContext context, AppController app) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (ctx) => ListenableBuilder(
        listenable: app,
        builder: (ctx, _) => _SpeedPanel(app: app),
      ),
    );

class _SpeedPanel extends StatelessWidget {
  const _SpeedPanel({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    const min = AppController.minSpeed;
    const max = AppController.maxSpeed;
    final v = app.bookSpeed;
    return Container(
      decoration: BoxDecoration(
        color: RetroColors.panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: RetroColors.border, width: 2)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(color: RetroColors.textFaint, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(height: 14),
          Text(tr('RYCHLOST ČTENÍ'), style: RetroText.mono(19, color: RetroColors.textDim, spacing: 2)),
          const SizedBox(height: 14),
          Text(speedLabel(v), style: RetroText.mono(58, color: RetroColors.amber)),
          const SizedBox(height: 12),
          SpeedSlider(app: app),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${speedLabel(min)} ${tr('pomalu')}', style: RetroText.mono(18, color: RetroColors.textDim)),
              Text('${tr('rychle')} ${speedLabel(max)}', style: RetroText.mono(18, color: RetroColors.textDim)),
            ],
          ),
          const SizedBox(height: 18),
          RetroButton(
            height: 54,
            onTap: v == 1.0 ? null : () => app.setBookSpeed(1),
            child: Text(tr('Normální rychlost'),
                style: RetroText.mono(21, color: v == 1.0 ? RetroColors.textFaint : RetroColors.text)),
          ),
        ],
      ),
    );
  }
}

/// Posuvnik s tlacitky minus a plus (v nabidce i v okne na pocitaci).
class SpeedSlider extends StatelessWidget {
  const SpeedSlider({super.key, required this.app, this.compact = false});
  final AppController app;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const min = AppController.minSpeed;
    const max = AppController.maxSpeed;
    final v = app.bookSpeed;
    final size = compact ? 40.0 : 54.0;
    Widget step(IconData icon, double by) => RetroButton(
          width: size,
          height: size,
          onTap: (by < 0 ? v > min + 0.001 : v < max - 0.001) ? () => app.setBookSpeed(v + by) : null,
          child: Icon(icon, size: compact ? 20 : 26),
        );
    return Row(
      children: [
        step(Icons.remove_rounded, -AppController.speedStep),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: RetroColors.amber,
              inactiveTrackColor: RetroColors.borderDim,
              activeTickMarkColor: Colors.transparent,
              inactiveTickMarkColor: Colors.transparent,
              thumbColor: RetroColors.text,
              overlayColor: RetroColors.amber.withValues(alpha: 0.15),
              trackHeight: compact ? 6 : 8,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: compact ? 9 : 13),
              overlayShape: compact ? const RoundSliderOverlayShape(overlayRadius: 16) : null,
            ),
            child: Slider(
              min: min,
              max: max,
              divisions: ((max - min) / AppController.speedStep).round(),
              value: v.clamp(min, max),
              semanticFormatterCallback: speedLabel,
              onChanged: app.setBookSpeed,
            ),
          ),
        ),
        step(Icons.add_rounded, AppController.speedStep),
      ],
    );
  }
}
