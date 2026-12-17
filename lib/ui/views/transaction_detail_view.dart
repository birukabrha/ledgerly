import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/transaction_detail_controller.dart';
import '../../app/data/defaults.dart';
import '../../app/models/entities.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/category_editor_sheet.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/transaction_tile.dart';

class TransactionDetailView extends GetView<TransactionDetailController> {
  const TransactionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      appBar: AppBar(
        title: Text('transaction'.tr),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.debit,
            onPressed: controller.delete,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Obx(() {
        controller.ledger.transactions.length;
        final txn = controller.txn;
        if (txn == null) return const SizedBox.shrink();
        final account = controller.ledger.accounts[txn.accountId];
        final color = txn.isTransfer
            ? AppColors.transfer
            : txn.isDebit
                ? AppColors.debit
                : AppColors.credit;
        final rows = <(String, String?, IconData)>[
          ('account', account?.name, Icons.account_balance_rounded),
          ('date', Fmt.dateTime(txn.timestamp), Icons.event_rounded),
          ('balance_after', txn.balanceAfter == null ? null : Fmt.money(txn.balanceAfter!, txn.currency),
              Icons.account_balance_wallet_rounded),
          ('reference', txn.reference, Icons.tag_rounded),
          ('source', 'source_${txn.source.name}'.tr, Icons.input_rounded),
          ('template', txn.templateId, Icons.rule_rounded),
        ].where((r) => r.$2 != null && r.$2!.isNotEmpty).toList();
        var i = 0;
        return ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, navClearance(context)), children: [
          // Amount hero.
          GlassCard(
            tint: color,
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
            child: Column(children: [
              Hero(
                tag: txnHeroTag(txn.id),
                child: CategoryAvatar(controller.categories.byId(txn.categoryId),
                    size: 72, isTransfer: txn.isTransfer),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedMoney(
                  txn.amount,
                  currency: txn.currency,
                  signedDebit: txn.isDebit,
                  style: t.headlineLarge?.copyWith(color: color, fontSize: 36, letterSpacing: -1),
                ),
              ),
              const SizedBox(height: 4),
              Text(txn.counterparty ?? account?.name ?? txn.sender,
                  style: t.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  txn.isTransfer ? 'internal_transfer'.tr : (txn.isDebit ? 'debit'.tr : 'credit'.tr),
                  style: t.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
              ),
            ]),
          ),
          FadeSlideIn(
            index: i++,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionHeader('category'.tr),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in controller.categories.forType(txn.type))
                  _CategoryChip(
                    icon: categoryIcon(c.icon),
                    color: Color(c.color),
                    label: c.label(lang),
                    selected: txn.categoryId == c.id,
                    onTap: () => controller.setCategory(c.id),
                  ),
                // Create a category right here and assign it, instead of a
                // round-trip through Settings → Categories.
                _AddCategoryChip(onTap: () async {
                  final id = await showNewCategorySheet(
                      kind: txn.isDebit ? CategoryKind.expense : CategoryKind.income);
                  if (id != null) controller.setCategory(id);
                }),
              ]),
              const SizedBox(height: 12),
              GlassGroup(children: [
                GlassTile(
                  icon: Icons.swap_horiz_rounded,
                  color: AppColors.transfer,
                  title: 'internal_transfer'.tr,
                  subtitle: 'internal_transfer_hint'.tr,
                  trailing: Switch(value: txn.isTransfer, onChanged: controller.setTransfer),
                  onTap: () => controller.setTransfer(!txn.isTransfer),
                ),
              ]),
            ]),
          ),
          if (rows.isNotEmpty)
            FadeSlideIn(
              index: i++,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionHeader('details'.tr),
                GlassGroup(children: [
                  for (final r in rows)
                    GlassTile(
                      icon: r.$3,
                      title: r.$1.tr,
                      trailing: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Text(r.$2!,
                            textAlign: TextAlign.end,
                            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]),
              ]),
            ),
          FadeSlideIn(
            index: i++,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionHeader('note'.tr),
              TextField(
                controller: controller.noteCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'note_hint'.tr,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check_circle_rounded),
                    color: Theme.of(context).colorScheme.primary,
                    onPressed: controller.saveNote,
                  ),
                ),
              ),
            ]),
          ),
          if (txn.rawText != null)
            FadeSlideIn(
              index: i++,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionHeader('raw_sms'.tr,
                    trailing: TextButton.icon(
                      onPressed: controller.openInSimulator,
                      icon: const Icon(Icons.science_rounded, size: 18),
                      label: Text('test'.tr),
                    )),
                GlassCard(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const IconBubble(Icons.sms_rounded, color: AppColors.indigo, size: 34),
                    const SizedBox(width: 12),
                    Expanded(child: SelectableText(txn.rawText!, style: t.bodySmall?.copyWith(height: 1.5))),
                  ]),
                ),
              ]),
            ),
        ]);
      }),
    );
  }
}

class _AddCategoryChip extends StatelessWidget {
  final VoidCallback onTap;
  const _AddCategoryChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: primary.withValues(alpha: 0.08),
            border: Border.all(color: primary.withValues(alpha: 0.45)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.add_rounded, size: 17, color: primary),
            const SizedBox(width: 6),
            Text('new_category'.tr,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: primary,
                      fontWeight: FontWeight.w700,
                    )),
          ]),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChip(
      {required this.icon, required this.color, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    return Pressable(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: selected ? color.withValues(alpha: 0.18) : g.fill,
            border: Border.all(color: selected ? color : g.border, width: selected ? 1.5 : 1),
            boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: 0.11), blurRadius: 6)] : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    )),
          ]),
        ),
      ),
    );
  }
}
