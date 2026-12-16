import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/transaction_detail_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';

class TransactionDetailView extends GetView<TransactionDetailController> {
  const TransactionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return Scaffold(
      appBar: AppBar(
        title: Text('transaction'.tr),
        actions: [
          IconButton(icon: const Icon(Icons.delete_outline), onPressed: controller.delete),
        ],
      ),
      body: Obx(() {
        controller.ledger.transactions.length;
        final t = controller.txn;
        if (t == null) return const SizedBox.shrink();
        final account = controller.ledger.accounts[t.accountId];
        final color = t.isTransfer
            ? AppColors.transfer
            : t.isDebit
                ? AppColors.debit
                : AppColors.credit;
        Widget row(String k, String? v) => v == null || v.isEmpty
            ? const SizedBox.shrink()
            : ListTile(dense: true, title: Text(k.tr), trailing: Text(v, textAlign: TextAlign.end));
        return ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: Column(children: [
              CategoryAvatar(controller.categories.byId(t.categoryId), size: 64, isTransfer: t.isTransfer),
              const SizedBox(height: 12),
              Text(Fmt.signed(t.amount, t.isDebit, t.currency),
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w800)),
              Text(t.counterparty ?? account?.name ?? t.sender),
            ]),
          ),
          const SizedBox(height: 16),
          SectionHeader('category'.tr),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in controller.categories.forType(t.type))
              ChoiceChip(
                avatar: Icon(categoryIcon(c.icon), size: 18, color: Color(c.color)),
                label: Text(c.label(lang)),
                selected: t.categoryId == c.id,
                onSelected: (_) => controller.setCategory(c.id),
              ),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('internal_transfer'.tr),
            subtitle: Text('internal_transfer_hint'.tr),
            value: t.isTransfer,
            onChanged: controller.setTransfer,
          ),
          SectionHeader('details'.tr),
          Card(
            child: Column(children: [
              row('account', account?.name),
              row('date', Fmt.dateTime(t.timestamp)),
              row('balance_after', t.balanceAfter == null ? null : Fmt.money(t.balanceAfter!, t.currency)),
              row('reference', t.reference),
              row('source', 'source_${t.source.name}'.tr),
              row('template', t.templateId),
            ]),
          ),
          SectionHeader('note'.tr),
          TextField(
            controller: controller.noteCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'note_hint'.tr,
              suffixIcon: IconButton(icon: const Icon(Icons.check), onPressed: controller.saveNote),
            ),
          ),
          if (t.rawText != null) ...[
            SectionHeader('raw_sms'.tr,
                trailing: TextButton(onPressed: controller.openInSimulator, child: Text('test'.tr))),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SelectableText(t.rawText!, style: Theme.of(context).textTheme.bodySmall),
              ),
            ),
          ],
        ]);
      }),
    );
  }
}
