import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/manual_entry_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/models/transaction.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';

class ManualEntrySheet extends GetView<ManualEntryController> {
  const ManualEntrySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), // the sheet route already lifts it above the keyboard
      child: SingleChildScrollView(
        child: Obx(() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('add_manual'.tr, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              SegmentedButton<TxnType>(
                segments: [
                  ButtonSegment(value: TxnType.debit, label: Text('debit'.tr), icon: const Icon(Icons.north_east)),
                  ButtonSegment(value: TxnType.credit, label: Text('credit'.tr), icon: const Icon(Icons.south_west)),
                ],
                selected: {controller.type.value},
                onSelectionChanged: (s) {
                  controller.type.value = s.first;
                  controller.categoryId.value = null;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller.amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'amount'.tr),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: controller.accountId.value,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'account'.tr),
                items: [
                  if (!controller.ledger.accounts.containsKey(ManualEntryController.cashAccountId))
                    const DropdownMenuItem(
                        value: ManualEntryController.cashAccountId, child: Text('Cash')),
                  ...controller.ledger.accounts.values.map((a) => DropdownMenuItem(
                      value: a.id, child: Text(a.name, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (v) => controller.accountId.value = v ?? ManualEntryController.cashAccountId,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller.counterpartyCtrl,
                decoration: InputDecoration(labelText: 'counterparty'.tr),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(controller.type.value),
                initialValue: controller.categoryId.value,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'category'.tr),
                items: controller.categories
                    .forType(controller.type.value)
                    .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Row(children: [
                          Icon(categoryIcon(c.icon), size: 18, color: Color(c.color)),
                          const SizedBox(width: 8),
                          Flexible(child: Text(c.label(lang), overflow: TextOverflow.ellipsis)),
                        ])))
                    .toList(),
                onChanged: (v) => controller.categoryId.value = v,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller.noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: 'note'.tr),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(Fmt.date(controller.date.value)),
                onTap: () => controller.pickDate(context),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: controller.save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: Text('save'.tr),
              ),
            ])),
      ),
    );
  }
}
