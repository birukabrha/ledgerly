import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import 'motion.dart';

/// Soft colour blobs behind every screen. Drawn with radial gradients (no
/// blur filter), so it costs almost nothing even on low-end phones; the
/// translucent glass cards on top pick up its colour.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final a = dark ? 0.18 : 0.13;
    Widget blob(Alignment at, double size, Color c, double alpha) => Align(
          alignment: at,
          child: FractionalTranslation(
            translation: Offset(at.x * 0.35, at.y * 0.25),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  c.withValues(alpha: alpha),
                  c.withValues(alpha: alpha * 0.35),
                  c.withValues(alpha: 0),
                ], stops: const [0, 0.45, 1]),
              ),
            ),
          ),
        );
    return RepaintBoundary(
      child: ColoredBox(
        color: dark ? AppColors.canvasDark : AppColors.canvasLight,
        child: LayoutBuilder(builder: (_, c) {
          final w = c.maxWidth;
          return Stack(fit: StackFit.expand, children: [
            blob(const Alignment(-1.1, -1.05), w * 1.25, AppColors.indigo, a),
            blob(const Alignment(1.15, -0.55), w * 1.0, AppColors.aqua, a * 0.85),
            blob(const Alignment(-0.9, 0.55), w * 0.95, AppColors.blush, a * 0.55),
            blob(const Alignment(1.1, 1.1), w * 1.1, AppColors.violet, a * 0.75),
          ]);
        }),
      ),
    );
  }
}

/// A [Scaffold] that sits on the [AmbientBackdrop], with a transparent app
/// bar. Drop-in for the Scaffold parameters the app uses.
class GlassScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool extendBody;
  final bool? resizeToAvoidBottomInset;
  const GlassScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.extendBody = false,
    this.resizeToAvoidBottomInset,
  });

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(child: AmbientBackdrop()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: appBar,
          body: body,
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: floatingActionButtonLocation,
          bottomNavigationBar: bottomNavigationBar,
          extendBody: extendBody,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        ),
      ]);
}

/// Translucent card with a hairline highlight border and soft shadow.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? tint;
  final bool strong;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppTheme.radius,
    this.onTap,
    this.tint,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    final br = BorderRadius.circular(radius);
    final base = strong ? g.fillStrong : g.fill;
    final fill = tint == null ? base : Color.alphaBlend(tint!.withValues(alpha: 0.12), base);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: br, onTap: onTap, child: content),
      );
    }
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        border: Border.all(color: g.border),
        // Fill with a faint top-left sheen (a decoration takes a colour or a
        // gradient, not both).
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.alphaBlend(g.highlight, fill), fill],
          stops: const [0, 0.6],
        ),
        boxShadow: [BoxShadow(color: g.shadow, blurRadius: 30, offset: const Offset(0, 12))],
      ),
      child: ClipRRect(borderRadius: br, child: content),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}

/// A glass card holding a list of rows separated by hairlines (settings
/// style groups).
class GlassGroup extends StatelessWidget {
  final List<Widget> children;
  const GlassGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(const Divider(indent: 64, endIndent: 16));
      rows.add(children[i]);
    }
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        type: MaterialType.transparency,
        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );
  }
}

/// Real backdrop blur. Expensive: reserve for small floating surfaces (the
/// nav bar), never for scrolling lists of cards.
class FrostedPanel extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  const FrostedPanel({super.key, required this.child, this.radius = 28, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final g = Glass.of(context);
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : const Color(0xFF3B3F9E)).withValues(alpha: dark ? 0.45 : 0.14),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: br,
              color: dark ? const Color(0xB3151A2E) : const Color(0xB8FFFFFF),
              border: Border.all(color: g.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Rounded-square icon on a soft gradient (used in settings rows, stats,
/// nudges).
class IconBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBubble(this.icon, {super.key, required this.color, this.size = 38});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.34),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.withValues(alpha: 0.24), color.withValues(alpha: 0.10)],
          ),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Icon(icon, color: color, size: size * 0.52),
      );
}

/// Pill button filled with the brand gradient.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  const GradientButton({super.key, required this.label, this.icon, this.onPressed, this.height = 56});

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(100);
    return Pressable(
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: AppColors.heroGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.indigo.withValues(alpha: 0.16),
                blurRadius: 14.4,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: br,
              onTap: onPressed,
              child: SizedBox(
                height: height,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 8)],
                  Text(label,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a bottom sheet with the themed background, rounded top and drag
/// handle. Use instead of [Get.bottomSheet], which defaults to a fully
/// transparent background and ignores the bottom-sheet theme.
Future<T?> showGlassSheet<T>(Widget child, {bool isScrollControlled = true, bool enableDrag = true}) {
  final theme = Get.theme.bottomSheetTheme;
  return Get.bottomSheet<T>(
    // The bottom-sheet theme draws the drag handle.
    SafeArea(top: false, child: child),
    backgroundColor: theme.backgroundColor,
    shape: theme.shape,
    clipBehavior: Clip.antiAlias,
    barrierColor: theme.modalBarrierColor,
    isScrollControlled: isScrollControlled,
    enableDrag: enableDrag,
  );
}
