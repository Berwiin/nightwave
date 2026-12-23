import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'surface.dart';

/// Hranate retro tlacitko s "tlustou" spodni hranou, ktere se pri stisku propadne.
class RetroButton extends StatefulWidget {
  const RetroButton({
    super.key,
    required this.child,
    this.onTap,
    this.active = false,
    this.activeColor,
    this.width,
    this.height,
    this.padding = EdgeInsets.zero,
    this.radius = 7,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool active;
  final Color? activeColor;
  final double? width;
  final double? height;
  final EdgeInsets padding;
  final double radius;

  @override
  State<RetroButton> createState() => _RetroButtonState();
}

class _RetroButtonState extends State<RetroButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final depth = _down ? 1.0 : 4.0;
    final accent = widget.activeColor ?? RetroColors.teal;
    final bg = widget.active ? accent : RetroColors.panel;
    final fg = widget.active ? RetroColors.onAccent : (enabled ? RetroColors.text : RetroColors.textFaint);

    return ClickArea(
      enabled: enabled,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Padding(
          padding: EdgeInsets.only(top: 4 - depth, bottom: depth),
          child: Surface(
            color: widget.active ? bg : null,
            radius: widget.radius,
            depth: depth,
            padding: widget.padding,
            glow: widget.active ? accent : null,
            child: Center(
              child: IconTheme(
                data: IconThemeData(color: fg, size: 26),
                child: DefaultTextStyle(style: RetroText.mono(20, color: fg), child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Spojena skupina tlacitek (play/pauza, predchozi/dalsi) jako na Poolsuite.
class RetroSegment extends StatelessWidget {
  const RetroSegment({super.key, required this.children, this.height = 64});

  final List<Widget> children;
  final double height;

  @override
  Widget build(BuildContext context) {
    final divider = switch (RetroColors.finish) {
      Finish.flat => RetroColors.border,
      Finish.chrome => const Color(0x662A2E34),
      Finish.glass => const Color(0x33FFFFFF),
    };
    return Surface(
      height: height,
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Container(width: 2, color: divider),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Jedno policko uvnitr RetroSegment.
class SegmentCell extends StatefulWidget {
  const SegmentCell({super.key, required this.icon, this.onTap, this.active = false, this.size = 30});

  final IconData icon;
  final VoidCallback? onTap;
  final bool active;
  final double size;

  @override
  State<SegmentCell> createState() => _SegmentCellState();
}

class _SegmentCellState extends State<SegmentCell> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final bg = widget.active
        ? RetroColors.lit(RetroColors.teal)
        : _down
            ? RetroColors.cellPressed
            : RetroColors.cell;
    final fg = widget.active ? RetroColors.onAccent : (enabled ? RetroColors.text : RetroColors.textFaint);
    return ClickArea(
      enabled: enabled,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        color: bg,
        alignment: Alignment.center,
        child: Transform.translate(
          offset: Offset(0, _down ? 2 : 0),
          child: Icon(widget.icon, color: fg, size: widget.size),
        ),
      ),
    );
  }
}

/// Plocha na klepnuti, mys nad ni ukaze ruku.
class ClickArea extends StatelessWidget {
  const ClickArea({super.key, required this.enabled, this.onTapDown, this.onTapUp, this.onTapCancel, required this.child});
  final bool enabled;
  final GestureTapDownCallback? onTapDown;
  final GestureTapUpCallback? onTapUp;
  final VoidCallback? onTapCancel;
  final Widget child;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onTapDown,
          onTapUp: onTapUp,
          onTapCancel: onTapCancel,
          child: child,
        ),
      );
}
