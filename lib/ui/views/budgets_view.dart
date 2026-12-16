import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/budgets_controller.dart';
import '../../app/models/transaction.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';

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
              decoration: InputDecoration(labelText: 'budget_scope'.tr),
              items: [
                DropdownMenuItem(value: null, child: Text('overall_budget'.tr)),
                ...controller.categories.categories
                    .where((c) => c.appliesTo(TxnType.debit))
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.label(lang)))),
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('budgets'.tr)),
        floatingActionButton: FloatingActionButton(onPressed: () => _edit(), child: const Icon(Icons.add)),
        bottomNavigationBar: const AdBanner(),
        body: Obx(() {
          final list = controller.progress;
          final cur = controller.settings.displayCurrency.value;
          if (list.isEmpty) {
            return EmptyState(icon: Icons.savings_outlined, title: 'no_budgets'.tr, message: 'budgets_hint'.tr);
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
            Text('budgets_hint'.tr, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            for (final b in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _edit(categoryId: b.budget.categoryId, limit: b.budget.monthlyLimit),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          CategoryAvatar(controller.categories.byId(b.budget.categoryId), size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                b.budget.categoryId == null
                                    ? 'overall_budget'.tr
                                    : controller.categories.labelOf(b.budget.categoryId),
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => controller.remove(b.budget.id)),
                        ]),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: b.ratio.clamp(0, 1).toDouble(),
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(5),
                          color: b.over ? AppColors.debit : b.ratio > 0.8 ? AppColors.warning : AppColors.credit,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          b.over
                              ? 'over_by'.trParams({'v': Fmt.money(-b.remaining, cur)})
                              : 'left_of'.trParams({'v': Fmt.money(b.remaining, cur), 'of': Fmt.money(b.budget.monthlyLimit, cur)}),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      );
}
