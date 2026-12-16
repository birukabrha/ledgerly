import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/models/transaction.dart';
import '../../app/routes/app_routes.dart';
import '../../app/services/category_service.dart';
import '../../app/services/ledger_service.dart';
import '../../app/theme/app_theme.dart';
import 'common.dart';

class TransactionTile extends StatelessWidget {
  final LedgerTransaction txn;
  const TransactionTile(this.txn, {super.key});

  @override
  Widget build(BuildContext context) {
    final cats = Get.find<CategoryService>();
    final account = Get.find<LedgerService>().accounts[txn.accountId];
    final cat = cats.byId(txn.categoryId);
    final color = txn.isTransfer
        ? AppColors.transfer
        : txn.isDebit
            ? AppColors.debit
            : AppColors.credit;
    final title = txn.counterparty ??
        (txn.isTransfer ? 'internal_transfer'.tr : cats.labelOf(txn.categoryId));
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      onTap: () => Get.toNamed(Routes.transactionDetail, arguments: txn.id),
      leading: CategoryAvatar(cat, isTransfer: txn.isTransfer),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${account?.name ?? txn.sender} · ${Fmt.dateTime(txn.timestamp)}'
        '${txn.categoryId == null && !txn.isTransfer ? ' · ${'uncategorized'.tr}' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        Fmt.signed(txn.amount, txn.isDebit, txn.currency),
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
