import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n.dart';
import '../theme.dart';
import 'surface.dart';

/// Velke pole nad displejem: vybrana slozka s radii nebo audiokniha.
/// Dlouhy nazev se zmensi a zalomi na dva radky, aby byl videt cely.
class CollectionBar extends StatelessWidget {
  const CollectionBar({
    super.key,
    required this.name,
    required this.placeholder,
    required this.info,
    required this.books,
    required this.onTap,
  });

  final String? name;
  final String placeholder;

  /// Druhy radek u kratkeho nazvu (pocet stanic nebo kapitol).
  final String? info;
  final bool books;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = books ? RetroColors.amber : RetroColors.pink;
    final text = name ?? placeholder;
    final big = RetroText.mono(27, spacing: 1);
    final small = RetroText.mono(22, spacing: 0.4);
    return Semantics(
      button: true,
      label: books ? tr('Vybrat audioknihu') : tr('Vybrat složku s rádii'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Surface(
          height: 62,
          radius: 9,
          padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
          child: Row(
            children: [
              Icon(books ? Icons.menu_book_rounded : Icons.radio_rounded, color: accent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  final tp = TextPainter(
                    text: TextSpan(text: text, style: big),
                    textDirection: TextDirection.ltr,
                    textScaler: MediaQuery.textScalerOf(context),
                    maxLines: 1,
                  )..layout();
                  final fits = tp.width <= c.maxWidth;
                  tp.dispose();
                  if (!fits) return Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: small);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text, maxLines: 1, style: big),
                      if (name != null && info != null) ...[
                        const SizedBox(height: 2),
                        Text(info!, maxLines: 1, style: RetroText.mono(17, color: RetroColors.textDim)),
                      ],
                    ],
                  );
                }),
              ),
              Icon(Icons.arrow_drop_down_rounded, color: RetroColors.text, size: 34),
            ],
          ),
        ),
      ),
    );
  }
}
