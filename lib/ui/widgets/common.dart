import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/services/core/period.dart';
import '../../app/theme/app_theme.dart';
import 'glass.dart';
import 'motion.dart';

/// Bottom padding for scrollables, so the last item clears the shell's
/// floating nav bar (the shell reports its height as bottom MediaQuery
/// padding) or the system gesture area on other screens.
double navClearance(BuildContext context) => MediaQuery.paddingOf(context).bottom + 20;

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 24, 2, 10),
        child: Row(children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3)),
          ),
          ?trailing,
        ]),
      );
}

class CategoryAvatar extends StatelessWidget {
  final LedgerCategory? category;
  final double size;
  final bool isTransfer;
  const CategoryAvatar(this.category, {super.key, this.size = 44, this.isTransfer = false});

  @override
  Widget build(BuildContext context) {
    final color = isTransfer
        ? AppColors.transfer
        : category == null
            ? Theme.of(context).colorScheme.outline
            : Color(category!.color);
    final icon = isTransfer
        ? Icons.swap_horiz_rounded
        : category == null
            ? Icons.help_outline_rounded
            : categoryIcon(category!.icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.12)],
        ),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Glass segmented control with a sliding gradient thumb.
class GlassSegmented<T> extends StatelessWidget {
  final List<T> values;
  final T value;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final bool dense;
  const GlassSegmented({
    super.key,
    required this.values,
    required this.value,
    required this.label,
    required this.onChanged,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    final scheme = Theme.of(context).colorScheme;
    final index = values.indexOf(value).clamp(0, values.length - 1);
    final h = dense ? 38.0 : 46.0;
    return Container(
      height: h,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: g.fill,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: g.border),
      ),
      child: LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth / values.length;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            left: w * index,
            top: 0,
            bottom: 0,
            width: w,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                gradient: AppColors.heroGradient,
                boxShadow: [
                  BoxShadow(color: AppColors.indigo.withValues(alpha: 0.16), blurRadius: 7.2, offset: const Offset(0, 4)),
                ],
              ),
            ),
          ),
          Row(children: [
            for (var i = 0; i < values.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(values[i]),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 220),
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                            fontSize: dense ? 12.5 : 13.5,
                            color: i == index ? Colors.white : scheme.onSurfaceVariant,
                            fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                          ),
                      child: Text(label(values[i]), maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
                    ),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

class PeriodSelector extends StatelessWidget {
  final Period value;
  final ValueChanged<Period> onChanged;
  const PeriodSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GlassSegmented<Period>(
        values: Period.values,
        value: value,
        label: (p) => p.labelKey.tr,
        onChanged: onChanged,
      );
}

/// Glass stat with icon bubble and an animated amount.
class StatTile extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final Color color;
  final IconData icon;
  const StatTile({
    super.key,
    required this.label,
    required this.amount,
    required this.currency,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBubble(icon, color: color, size: 34),
          const Spacer(),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.27), blurRadius: 4.8)],
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Text(label, style: t.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AnimatedMoney(amount,
              currency: currency, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20)),
        ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: FadeSlideIn(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary.withValues(alpha: 0.22), AppColors.aqua.withValues(alpha: 0.14)],
                ),
                border: Border.all(color: Glass.of(context).border),
                boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.08), blurRadius: 18)],
              ),
              child: Icon(icon, size: 40, color: scheme.primary),
            ),
            const SizedBox(height: 18),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      ),
    );
  }
}

/// Highlight card used for "Needs review" / "Uncategorized" nudges.
class NudgeCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;
  final Color color;
  const NudgeCard(
      {super.key, required this.icon, required this.text, required this.action, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) => GlassCard(
        tint: color,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(children: [
          IconBubble(icon, color: color, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(100)),
            child: Text(action,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}

/// Settings-style row: icon bubble, title/subtitle, trailing widget.
class GlassTile extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool chevron;
  const GlassTile({
    super.key,
    required this.icon,
    required this.title,
    this.color,
    this.subtitle,
    this.trailing,
    this.leading,
    this.onTap,
    this.chevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return ListTile(
      onTap: onTap,
      leading: leading ?? IconBubble(icon, color: c, size: 36),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ??
          (chevron
              ? Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant)
              : null),
    );
  }
}
