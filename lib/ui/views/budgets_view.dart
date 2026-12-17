import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/budgets_controller.dart';
import '../../app/models/transaction.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class BudgetsView extends GetView<BudgetsController> {
  const BudgetsView({super.key});

  void _edit({String? categoryId, double? limit}) {
    controller.startEdit(categoryId: categoryId, limit: limit);
    final lang = Get.find<SettingsService>().language.value;
    Get.dialog(AlertDialog(
      title: Text('set_budget'.tr),
      content: Obx(() => Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String?>(
              initialValue: controller.scope.value,
              isExpanded: true, // fill the dialog; long category names ellipsize
              decoration: InputDecoration(labelText: 'budget_scope'.tr),
              borderRadius: BorderRadius.circular(16),
              items: [
                DropdownMenuItem(value: null, child: Text('overall_budget'.tr, overflow: TextOverflow.ellipsis)),
                ...controller.categories.categories
                    .where((c) => c.appliesTo(TxnType.debit))
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.label(lang), overflow: TextOverflow.ellipsis))),
              ],
              onChanged: (v) => controller.scope.value = v,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller.limitCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: 'monthly_limit'.tr, suffixText: controller.settings.displayCurrency.value),
            ),
          ])),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
            onPressed: () {
              if (controller.save()) Get.back();
            },
            child: Text('save'.tr)),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      appBar: AppBar(title: Text('budgets'.tr)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add_rounded),
      ),
      bottomNavigationBar: const AdBanner(),
      body: Obx(() {
        final list = controller.progress;
        final cur = controller.settings.displayCurrency.value;
        if (list.isEmpty) {
          return EmptyState(icon: Icons.savings_rounded, title: 'no_budgets'.tr, message: 'budgets_hint'.tr);
        }
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('budgets_hint'.tr, style: t.bodySmall),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < list.length; i++)
            Builder(builder: (_) {
              final b = list[i];
              final color = b.over
                  ? AppColors.debit
                  : b.ratio > 0.8
                      ? AppColors.warning
                      : AppColors.credit;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FadeSlideIn(
                  index: i,
                  child: GlassCard(
                    onTap: () => _edit(categoryId: b.budget.categoryId, limit: b.budget.monthlyLimit),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        CategoryAvatar(controller.categories.byId(b.budget.categoryId), size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              b.budget.categoryId == null
                                  ? 'overall_budget'.tr
                                  : controller.categories.labelOf(b.budget.categoryId),
                              style: t.titleMedium,
                            ),
                            Text('${(b.ratio * 100).round()}%',
                                style: t.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          onPressed: () => controller.remove(b.budget.id),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      GlowBar(value: b.ratio, color: color, height: 12),
                      const SizedBox(height: 8),
                      Text(
                        b.over
                            ? 'over_by'.trParams({'v': Fmt.money(-b.remaining, cur)})
                            : 'left_of'.trParams(
                                {'v': Fmt.money(b.remaining, cur), 'of': Fmt.money(b.budget.monthlyLimit, cur)}),
                        style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                ),
              );
            }),
        ]);
      }),
    );
  }
}
