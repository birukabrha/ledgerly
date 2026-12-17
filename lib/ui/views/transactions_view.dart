import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/transactions_controller.dart';
import '../../app/models/transaction.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/transaction_tile.dart';

class TransactionsView extends GetView<TransactionsController> {
  const TransactionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return GlassScaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text('transactions'.tr),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(114),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: controller.searchCtrl,
                  onChanged: (v) => controller.query.value = v,
                  decoration: InputDecoration(
                    hintText: 'search'.tr,
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: Obx(() {
                    final accountId = controller.accountId.value;
                    final categoryId = controller.categoryId.value;
                    // RxMap's [] casts the key to String, so a null key throws:
                    // check for "all accounts" (null) before looking it up.
                    final accountName = accountId == null
                        ? null
                        : controller.ledger.accounts[accountId]?.name;
                    return ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final f in TxnFilter.values)
                          _FilterPill(
                            label: 'filter_${f.name}'.tr,
                            selected: controller.filter.value == f,
                            onTap: () => controller.filter.value = f,
                          ),
                        PopupMenuButton<String?>(
                          tooltip: 'account'.tr,
                          onSelected: (v) => controller.accountId.value = v,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: null,
                              child: Text('all_accounts'.tr),
                            ),
                            ...controller.ledger.accounts.values.map(
                              (a) => PopupMenuItem(
                                value: a.id,
                                child: Text(a.name),
                              ),
                            ),
                          ],
                          child: _FilterPill(
                            icon: Icons.account_balance_wallet_rounded,
                            label: accountName ?? 'all_accounts'.tr,
                            selected: accountId != null,
                            dropdown: true,
                          ),
                        ),
                        PopupMenuButton<String?>(
                          tooltip: 'category'.tr,
                          onSelected: (v) => controller.categoryId.value = v,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: null,
                              child: Text('all_categories'.tr),
                            ),
                            ...controller.categories.categories.map(
                              (c) => PopupMenuItem(
                                value: c.id,
                                child: Text(c.label(lang)),
                              ),
                            ),
                          ],
                          child: _FilterPill(
                            icon: Icons.label_rounded,
                            label: categoryId == null
                                ? 'all_categories'.tr
                                : controller.categories.labelOf(categoryId),
                            selected: categoryId != null,
                            dropdown: true,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              final list = controller.results;
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'no_results'.tr,
                  action: OutlinedButton(
                    onPressed: controller.clearFilters,
                    child: Text('clear_filters'.tr),
                  ),
                );
              }
              // Group by day: a header plus one glass card per day.
              final groups = <MapEntry<String, List<LedgerTransaction>>>[];
              for (final t in list) {
                final day = Fmt.day(t.timestamp);
                if (groups.isEmpty || groups.last.key != day) {
                  groups.add(MapEntry(day, [t]));
                } else {
                  groups.last.value.add(t);
                }
              }
              var stagger = 0;
              final children = <Widget>[];
              for (final g in groups) {
                final net = g.value
                    .where((t) => !t.isTransfer)
                    .fold<double>(
                      0,
                      (s, t) => s + (t.isDebit ? -t.amount : t.amount),
                    );
                children.add(
                  SectionHeader(
                    g.key,
                    trailing: Text(
                      '${net < 0 ? '−' : '+'}${Fmt.compact(net.abs())}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: net < 0
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : AppColors.credit,
                      ),
                    ),
                  ),
                );
                children.add(
                  FadeSlideIn(
                    index: stagger,
                    child: TransactionGroup(g.value, staggerFrom: stagger),
                  ),
                );
                stagger += g.value.length;
              }
              return ListView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, navClearance(context)),
                children: children,
              );
            }),
          ),
          const AdBanner(),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool dropdown;
  const _FilterPill({
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    this.dropdown = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = Glass.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? Colors.white : scheme.onSurface;
    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        gradient: selected ? AppColors.heroGradient : null,
        color: selected ? null : g.fill,
        border: Border.all(
          color: selected ? Colors.white.withValues(alpha: 0.25) : g.border,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.indigo.withValues(alpha: 0.14),
                  blurRadius: 6,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: selected ? fg : scheme.primary),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          if (dropdown) ...[
            const SizedBox(width: 2),
            Icon(Icons.expand_more_rounded, size: 18, color: fg),
          ],
        ],
      ),
    );
    if (onTap == null) return pill;
    return Pressable(
      child: GestureDetector(onTap: onTap, child: pill),
    );
  }
}
