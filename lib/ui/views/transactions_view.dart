import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/transactions_controller.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';

class TransactionsView extends GetView<TransactionsController> {
  const TransactionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<SettingsService>().language.value;
    return Scaffold(
      appBar: AppBar(
        title: Text('transactions'.tr),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(children: [
              TextField(
                controller: controller.searchCtrl,
                onChanged: (v) => controller.query.value = v,
                decoration: InputDecoration(
                  hintText: 'search'.tr,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: Obx(() => ListView(scrollDirection: Axis.horizontal, children: [
                      for (final f in TxnFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text('filter_${f.name}'.tr),
                            selected: controller.filter.value == f,
                            onSelected: (_) => controller.filter.value = f,
                          ),
                        ),
                      PopupMenuButton<String?>(
                        tooltip: 'account'.tr,
                        onSelected: (v) => controller.accountId.value = v,
                        itemBuilder: (_) => [
                          PopupMenuItem(value: null, child: Text('all_accounts'.tr)),
                          ...controller.ledger.accounts.values
                              .map((a) => PopupMenuItem(value: a.id, child: Text(a.name))),
                        ],
                        child: Chip(
                          avatar: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                          label: Text(controller.ledger.accounts[controller.accountId.value]?.name ??
                              'all_accounts'.tr),
                        ),
                      ),
                      const SizedBox(width: 6),
                      PopupMenuButton<String?>(
                        tooltip: 'category'.tr,
                        onSelected: (v) => controller.categoryId.value = v,
                        itemBuilder: (_) => [
                          PopupMenuItem(value: null, child: Text('all_categories'.tr)),
                          ...controller.categories.categories
                              .map((c) => PopupMenuItem(value: c.id, child: Text(c.label(lang)))),
                        ],
                        child: Chip(
                          avatar: const Icon(Icons.label_outline, size: 18),
                          label: Text(controller.categoryId.value == null
                              ? 'all_categories'.tr
                              : controller.categories.labelOf(controller.categoryId.value)),
                        ),
                      ),
                    ])),
              ),
            ]),
          ),
        ),
      ),
      body: Obx(() {
        final list = controller.results;
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.search_off,
            title: 'no_results'.tr,
            action: TextButton(onPressed: controller.clearFilters, child: Text('clear_filters'.tr)),
          );
        }
        // Group by day with headers.
        final items = <Widget>[];
        String? lastDay;
        for (final t in list) {
          final day = Fmt.day(t.timestamp);
          if (day != lastDay) {
            items.add(SectionHeader(day));
            lastDay = day;
          }
          items.add(TransactionTile(t));
        }
        return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: items);
      }),
      bottomNavigationBar: const AdBanner(),
    );
  }
}
