import 'package:flutter/material.dart';

/// Pomalu blikajici prvek (kontrolka ON AIR, tecka u stanice).
class Blink extends StatefulWidget {
  const Blink({super.key, required this.child, this.enabled = true, this.period = const Duration(milliseconds: 1100)});

  final Widget child;
  final bool enabled;
  final Duration period;

  @override
  State<Blink> createState() => _BlinkState();
}

class _BlinkState extends State<Blink> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic).drive(Tween(begin: 0.25, end: 1.0));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant Blink oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.enabled && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.enabled && _c.isAnimating) {
      _c.stop();
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: widget.child,
    );
  }
}
