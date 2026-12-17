import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/category_prompt_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/services/ledger_service.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';

/// Immediate category prompt for a newly parsed debit/credit.
/// Deliberately ad-free; large targets; suggested category pre-selected so
/// confirming is a single tap.
class CategoryPromptSheet extends GetView<CategoryPromptController> {
  const CategoryPromptSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    final ledger = Get.find<LedgerService>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Obx(() {
          final t = controller.current.value;
          if (t == null) return const SizedBox(height: 120);
          final color = t.isDebit ? AppColors.debit : AppColors.credit;
          final suggested = controller.suggestedId.value;
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(t.isDebit ? 'new_debit'.tr : 'new_credit'.tr,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color)),
              ),
              if (controller.remaining > 1)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text('n_left'.trParams({'n': '${controller.remaining - 1}'}),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800)),
                ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close_rounded),
                onPressed: controller.close,
              ),
            ]),
            Text(Fmt.signed(t.amount, t.isDebit, t.currency),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text(
              [t.counterparty, ledger.accounts[t.accountId]?.name, Fmt.dateTime(t.timestamp)]
                  .whereType<String>()
                  .join(' · '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text('choose_category'.tr, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.42),
              child: SingleChildScrollView(
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in controller.choices)
                    ChoiceChip(
                      avatar: Icon(categoryIcon(c.icon), size: 18, color: Color(c.color)),
                      label: Text(c.label(lang) +
                          (c.id == suggested ? ' ★' : '')),
                      selected: controller.selected.value == c.id,
                      onSelected: (_) => controller.select(c.id),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    ),
                ]),
              ),
            ),
            if (suggested != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.auto_awesome, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('suggested_hint'.tr,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ]),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: controller.selected.value == null ? null : controller.confirm,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text('save_category'.tr),
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              TextButton.icon(
                onPressed: controller.markTransfer,
                icon: const Icon(Icons.swap_horiz),
                label: Text('mark_transfer'.tr),
              ),
              const Spacer(),
              TextButton(
                onPressed: controller.skip,
                child: Text(controller.remaining > 1
                    ? 'skip_n'.trParams({'n': '${controller.remaining - 1}'})
                    : 'later'.tr),
              ),
            ]),
          ]);
        }),
      ),
    );
  }
}
