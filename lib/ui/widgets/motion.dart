import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Fades and slides its child up once, when first built. [index] staggers
/// siblings; delays are capped so long lists don't wait.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double offset;
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 480),
    this.offset = 18,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 55 * widget.index.clamp(0, 9));
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _t.value,
          child: Transform.translate(offset: Offset(0, widget.offset * (1 - _t.value)), child: child),
        ),
      );
}

/// Shrinks slightly while pressed. Wrap tappable cards and buttons; the
/// child keeps handling the tap itself.
class Pressable extends StatefulWidget {
  final Widget child;
  final double scale;
  const Pressable({super.key, required this.child, this.scale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Money that counts up on first show and rolls to new values.
class AnimatedMoney extends StatelessWidget {
  final double value;
  final String currency;
  final TextStyle? style;
  final bool? signedDebit; // null = unsigned; true/false = −/+ prefix
  final Duration duration;
  const AnimatedMoney(
    this.value, {
    super.key,
    required this.currency,
    this.style,
    this.signedDebit,
    this.duration = const Duration(milliseconds: 900),
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => Text(
          signedDebit == null ? Fmt.money(v, currency) : Fmt.signed(v, signedDebit!, currency),
          style: (style ?? const TextStyle()).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
        ),
      );
}

/// Rounded progress bar that animates to [value] (0..1) with a gradient fill.
class GlowBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const GlowBar({super.key, required this.value, required this.color, this.height = 8});

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Container(
        height: height,
        decoration: BoxDecoration(color: g.fillStrong, borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height),
              gradient: LinearGradient(colors: [color.withValues(alpha: 0.75), color]),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.16), blurRadius: 4.8)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds with a 0→1 progress once (for charts that should grow in).
class GrowIn extends StatelessWidget {
  final Widget Function(BuildContext context, double t) builder;
  final Duration duration;
  const GrowIn({super.key, required this.builder, this.duration = const Duration(milliseconds: 1000)});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => builder(context, t),
      );
}
