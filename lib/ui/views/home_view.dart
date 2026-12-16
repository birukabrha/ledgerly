import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/home_controller.dart';
import '../../app/controllers/manual_entry_controller.dart';
import '../../app/controllers/shell_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/balance_hero_card.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';

/// Primary screen. No ads here: the balance hero and quick actions stay clean.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  void _showAddMenu(BuildContext context) {
    Get.bottomSheet(SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.content_paste),
          title: Text('paste_sms'.tr),
          subtitle: Text('paste_sms_hint'.tr),
          onTap: () {
            Get.back();
            controller.pasteFromClipboard();
          },
        ),
        ListTile(
          leading: const Icon(Icons.sms_outlined),
          title: Text('simulator'.tr),
          subtitle: Text('simulator_hint'.tr),
          onTap: () {
            Get.back();
            Get.toNamed(Routes.simulator);
          },
        ),
        ListTile(
          leading: const Icon(Icons.edit_note),
          title: Text('add_manual'.tr),
          onTap: () {
            Get.back();
            ManualEntryController.open();
          },
        ),
        const SizedBox(height: 8),
      ]),
    ), backgroundColor: Theme.of(context).colorScheme.surface);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ledgerly', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (Platform.isIOS)
            IconButton(
              tooltip: 'paste_sms'.tr,
              icon: const Icon(Icons.content_paste_go),
              onPressed: controller.pasteFromClipboard,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMenu(context),
        icon: const Icon(Icons.add),
        label: Text('add'.tr),
      ),
      body: Obx(() {
        // Reactive dependencies.
        controller.ledger.transactions.length;
        controller.ledger.accounts.length;
        final totals = controller.totals;
        final recent = controller.recent;
        final cur = controller.currency;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            BalanceHeroCard(
              total: controller.totalBalance,
              currency: cur,
              accounts: controller.accounts,
            ),
            const SizedBox(height: 16),
            PeriodSelector(value: controller.period.value, onChanged: controller.setPeriod),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: StatTile(
                    label: 'spent'.tr,
                    value: Fmt.money(totals.debit, cur),
                    color: AppColors.debit,
                    icon: Icons.north_east),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                    label: 'received'.tr,
                    value: Fmt.money(totals.credit, cur),
                    color: AppColors.credit,
                    icon: Icons.south_west),
              ),
            ]),
            if (controller.reviewCount > 0) ...[
              const SizedBox(height: 12),
              NudgeCard(
                icon: Icons.mark_email_unread_outlined,
                color: AppColors.warning,
                text: 'review_count'.trParams({'n': '${controller.reviewCount}'}),
                action: 'review'.tr,
                onTap: () => Get.toNamed(Routes.review),
              ),
            ],
            if (controller.uncategorizedCount > 0) ...[
              const SizedBox(height: 12),
              NudgeCard(
                icon: Icons.label_outline,
                color: Theme.of(context).colorScheme.primary,
                text: 'uncategorized_count'.trParams({'n': '${controller.uncategorizedCount}'}),
                action: 'categorize'.tr,
                onTap: controller.categorizeAll,
              ),
            ],
            SectionHeader('recent'.tr,
                trailing: TextButton(
                    onPressed: () => Get.find<ShellController>().go(1),
                    child: Text('see_all'.tr))),
            if (recent.isEmpty)
              EmptyState(
                icon: Icons.sms_outlined,
                title: 'no_transactions'.tr,
                message: Platform.isIOS ? 'no_transactions_ios'.tr : 'no_transactions_android'.tr,
              )
            else
              ...recent.map(TransactionTile.new),
          ],
        );
      }),
    );
  }
}
