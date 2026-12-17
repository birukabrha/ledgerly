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
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/transaction_tile.dart';

/// Primary screen. No ads here: the balance hero and quick actions stay clean.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: AppColors.indigo.withValues(alpha: 0.18), blurRadius: 7.2)],
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Text('app_name'.tr, style: t.titleLarge?.copyWith(fontSize: 24, letterSpacing: -0.8)),
        ]),
        actions: [
          if (Platform.isIOS)
            IconButton(
              tooltip: 'paste_sms'.tr,
              icon: const Icon(Icons.content_paste_go_rounded),
              onPressed: controller.pasteFromClipboard,
            ),
          const SizedBox(width: 8),
        ],
      ),
      // The Add button lives in ShellView's Scaffold (see HomeAddFab), so it
      // floats above the nav bar instead of under it.
      body: Obx(() {
        // Reactive dependencies.
        controller.ledger.transactions.length;
        controller.ledger.accounts.length;
        final totals = controller.totals;
        final recent = controller.recent;
        final cur = controller.currency;
        var i = 0;
        return ListView(
          padding: EdgeInsets.fromLTRB(16, 4, 16, navClearance(context) + 72),
          children: [
            FadeSlideIn(
              index: i++,
              child: BalanceHeroCard(
                total: controller.totalBalance,
                currency: cur,
                accounts: controller.accounts,
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: i++,
              child: PeriodSelector(value: controller.period.value, onChanged: controller.setPeriod),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: i++,
              child: Row(children: [
                Expanded(
                  child: StatTile(
                      label: 'spent'.tr,
                      amount: totals.debit,
                      currency: cur,
                      color: AppColors.debit,
                      icon: Icons.north_east_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile(
                      label: 'received'.tr,
                      amount: totals.credit,
                      currency: cur,
                      color: AppColors.credit,
                      icon: Icons.south_west_rounded),
                ),
              ]),
            ),
            if (controller.reviewCount > 0) ...[
              const SizedBox(height: 12),
              FadeSlideIn(
                index: i++,
                child: NudgeCard(
                  icon: Icons.mark_email_unread_rounded,
                  color: AppColors.warning,
                  text: 'review_count'.trParams({'n': '${controller.reviewCount}'}),
                  action: 'review'.tr,
                  onTap: () => Get.toNamed(Routes.review),
                ),
              ),
            ],
            if (controller.uncategorizedCount > 0) ...[
              const SizedBox(height: 12),
              FadeSlideIn(
                index: i++,
                child: NudgeCard(
                  icon: Icons.label_rounded,
                  color: AppColors.indigo,
                  text: 'uncategorized_count'.trParams({'n': '${controller.uncategorizedCount}'}),
                  action: 'categorize'.tr,
                  onTap: controller.categorizeAll,
                ),
              ),
            ],
            SectionHeader('recent'.tr,
                trailing: TextButton(
                    onPressed: () => Get.find<ShellController>().go(1),
                    child: Text('see_all'.tr))),
            if (recent.isEmpty)
              EmptyState(
                icon: Icons.sms_rounded,
                title: 'no_transactions'.tr,
                message: Platform.isIOS ? 'no_transactions_ios'.tr : 'no_transactions_android'.tr,
              )
            else
              FadeSlideIn(index: i, child: TransactionGroup(recent.toList(), staggerFrom: i)),
          ],
        );
      }),
    );
  }
}

/// Home's "Add" button. Hosted by ShellView's Scaffold rather than HomeView's:
/// the shell extends its body under the floating nav bar, so a FAB on the
/// inner Scaffold would sit behind the bar. The outer Scaffold places it
/// above `bottomNavigationBar` on every device.
class HomeAddFab extends GetView<HomeController> {
  const HomeAddFab({super.key});

  @override
  Widget build(BuildContext context) =>
      _GradientFab(label: 'add'.tr, onTap: () => _showAddMenu(context));

  void _showAddMenu(BuildContext context) {
    showGlassSheet(
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
              child: Text('add'.tr, style: Theme.of(context).textTheme.titleLarge),
            ),
            GlassGroup(children: [
              GlassTile(
                icon: Icons.content_paste_rounded,
                color: AppColors.indigo,
                title: 'paste_sms'.tr,
                subtitle: 'paste_sms_hint'.tr,
                chevron: true,
                onTap: () {
                  Get.back();
                  controller.pasteFromClipboard();
                },
              ),
              GlassTile(
                icon: Icons.sms_rounded,
                color: const Color(0xFF0891B2),
                title: 'simulator'.tr,
                subtitle: 'simulator_hint'.tr,
                chevron: true,
                onTap: () {
                  Get.back();
                  Get.toNamed(Routes.simulator);
                },
              ),
              GlassTile(
                icon: Icons.edit_note_rounded,
                color: AppColors.violet,
                title: 'add_manual'.tr,
                chevron: true,
                onTap: () {
                  Get.back();
                  ManualEntryController.open();
                },
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _GradientFab extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GradientFab({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(100);
    return Pressable(
      scale: 0.94,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: br,
          gradient: AppColors.heroGradient,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(color: AppColors.indigo.withValues(alpha: 0.2), blurRadius: 13.2, offset: const Offset(0, 10)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: br,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.add_rounded, color: Colors.white),
                const SizedBox(width: 6),
                Text(label,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
