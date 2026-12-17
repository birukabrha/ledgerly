import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/models/transaction.dart';
import '../../app/routes/app_routes.dart';
import '../../app/services/category_service.dart';
import '../../app/services/ledger_service.dart';
import '../../app/theme/app_theme.dart';
import 'common.dart';
import 'glass.dart';
import 'motion.dart';

/// Hero tag shared by a transaction's avatar in lists and on its detail page.
String txnHeroTag(String id) => 'txn-avatar-$id';

class TransactionTile extends StatelessWidget {
  final LedgerTransaction txn;
  const TransactionTile(this.txn, {super.key});

  @override
  Widget build(BuildContext context) {
    final cats = Get.find<CategoryService>();
    final account = Get.find<LedgerService>().accounts[txn.accountId];
    final cat = cats.byId(txn.categoryId);
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final color = txn.isTransfer
        ? AppColors.transfer
        : txn.isDebit
            ? scheme.onSurface
            : AppColors.credit;
    final title = txn.counterparty ??
        (txn.isTransfer ? 'internal_transfer'.tr : cats.labelOf(txn.categoryId));
    final uncategorized = txn.categoryId == null && !txn.isTransfer;
    return Pressable(
      scale: 0.98,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Get.toNamed(Routes.transactionDetail, arguments: txn.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              Hero(
                tag: txnHeroTag(txn.id),
                child: CategoryAvatar(cat, isTransfer: txn.isTransfer),
              ),
              // Uncategorized: small amber dot on the avatar (a text badge
              // doesn't fit beside the date on narrow phones).
              if (uncategorized)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Tooltip(
                    message: 'uncategorized'.tr,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.warning,
                        border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${account?.name ?? txn.sender} · ${Fmt.dateTime(txn.timestamp)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall,
                ),
              ]),
            ),
            const SizedBox(width: 10),
            // Huge amounts scale down instead of overflowing the row.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  Fmt.signed(txn.amount, txn.isDebit, txn.currency),
                  style: t.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A glass card holding a run of transactions, with staggered entry.
class TransactionGroup extends StatelessWidget {
  final List<LedgerTransaction> items;
  final int staggerFrom;
  const TransactionGroup(this.items, {super.key, this.staggerFrom = 0});

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(indent: 68, endIndent: 14),
              FadeSlideIn(index: staggerFrom + i, child: TransactionTile(items[i])),
            ],
          ]),
        ),
      );
}
