import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/services/core/period.dart';
import '../../app/theme/app_theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Row(children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
          ?trailing,
        ]),
      );
}

class CategoryAvatar extends StatelessWidget {
  final LedgerCategory? category;
  final double size;
  final bool isTransfer;
  const CategoryAvatar(this.category, {super.key, this.size = 40, this.isTransfer = false});

  @override
  Widget build(BuildContext context) {
    final color = isTransfer
        ? AppColors.transfer
        : category == null
            ? Theme.of(context).colorScheme.outline
            : Color(category!.color);
    final icon = isTransfer
        ? Icons.swap_horiz
        : category == null
            ? Icons.help_outline
            : categoryIcon(category!.icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

class PeriodSelector extends StatelessWidget {
  final Period value;
  final ValueChanged<Period> onChanged;
  const PeriodSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SegmentedButton<Period>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: Period.values
            .map((p) => ButtonSegment(value: p, label: Text(p.labelKey.tr)))
            .toList(),
        selected: {value},
        onSelectionChanged: (s) => onChanged(s.first),
      );
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const StatTile(
      {super.key, required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700, color: color)),
                ),
              ]),
            ),
          ]),
        ),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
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
  Widget build(BuildContext context) => Card(
        color: color.withValues(alpha: 0.12),
        child: ListTile(
          leading: Icon(icon, color: color),
          title: Text(text),
          trailing: TextButton(onPressed: onTap, child: Text(action)),
        ),
      );
}
