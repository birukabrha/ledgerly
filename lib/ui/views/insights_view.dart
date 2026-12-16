import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/insights_controller.dart';
import '../../app/models/transaction.dart';
import '../../app/routes/app_routes.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';

class InsightsView extends GetView<InsightsController> {
  const InsightsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('insights'.tr)),
      bottomNavigationBar: const AdBanner(),
      body: Obx(() {
        controller.ledger.transactions.length;
        controller.budgets.budgets.length;
        final lang = Get.find<SettingsService>().language.value;
        final cur = controller.currency;
        final totals = controller.totals;
        final series = controller.series;
        final slices = controller.slices;
        final budgets = controller.budgetProgress;
        final maxY = series.fold<double>(0, (m, b) => [m, b.debit, b.credit].reduce((a, c) => a > c ? a : c));
        return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          PeriodSelector(value: controller.period.value, onChanged: (p) => controller.period.value = p),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: StatTile(label: 'spent'.tr, value: Fmt.money(totals.debit, cur), color: AppColors.debit, icon: Icons.north_east)),
            const SizedBox(width: 12),
            Expanded(child: StatTile(label: 'received'.tr, value: Fmt.money(totals.credit, cur), color: AppColors.credit, icon: Icons.south_west)),
          ]),
          const SizedBox(height: 8),
          Text('${'net'.tr}: ${Fmt.money(totals.net, cur)}  ·  ${'transfers_excluded'.tr}',
              style: Theme.of(context).textTheme.bodySmall),

          SectionHeader('debit_vs_credit'.tr),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
              child: SizedBox(
                height: 180,
                child: maxY == 0
                    ? Center(child: Text('no_data'.tr))
                    : BarChart(BarChartData(
                        maxY: maxY * 1.15,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (v, _) => Text(Fmt.compact(v),
                                  style: const TextStyle(fontSize: 10)),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final i = v.toInt();
                                final every = series.length > 12 ? 5 : 1;
                                if (i < 0 || i >= series.length || i % every != 0) {
                                  return const SizedBox.shrink();
                                }
                                return Text(series[i].label, style: const TextStyle(fontSize: 10));
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < series.length; i++)
                            BarChartGroupData(x: i, barsSpace: 2, barRods: [
                              BarChartRodData(toY: series[i].debit, color: AppColors.debit, width: series.length > 12 ? 3 : 8),
                              BarChartRodData(toY: series[i].credit, color: AppColors.credit, width: series.length > 12 ? 3 : 8),
                            ]),
                        ],
                      )),
              ),
            ),
          ),

          SectionHeader('by_category'.tr,
              trailing: SegmentedButton<TxnType>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(value: TxnType.debit, label: Text('spent'.tr)),
                  ButtonSegment(value: TxnType.credit, label: Text('received'.tr)),
                ],
                selected: {controller.type.value},
                onSelectionChanged: (s) => controller.type.value = s.first,
              )),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: slices.isEmpty
                  ? SizedBox(height: 80, child: Center(child: Text('no_data'.tr)))
                  : Column(children: [
                      SizedBox(
                        height: 170,
                        child: PieChart(PieChartData(
                          centerSpaceRadius: 48,
                          sectionsSpace: 2,
                          sections: [
                            for (final s in slices)
                              PieChartSectionData(
                                value: s.amount,
                                color: s.category == null ? Colors.grey : Color(s.category!.color),
                                radius: 34,
                                title: s.share >= 0.08 ? '${(s.share * 100).round()}%' : '',
                                titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                          ],
                        )),
                      ),
                      const SizedBox(height: 12),
                      for (final s in slices)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CategoryAvatar(s.category, size: 32),
                          title: Text(s.category?.label(lang) ?? 'uncategorized'.tr),
                          subtitle: LinearProgressIndicator(
                            value: s.share,
                            color: s.category == null ? Colors.grey : Color(s.category!.color),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          trailing: Text(Fmt.money(s.amount, cur)),
                        ),
                    ]),
            ),
          ),

          SectionHeader('budgets'.tr,
              trailing: TextButton(onPressed: () => Get.toNamed(Routes.budgets), child: Text('manage'.tr))),
          if (budgets.isEmpty)
            Card(child: ListTile(title: Text('no_budgets'.tr), trailing: const Icon(Icons.chevron_right), onTap: () => Get.toNamed(Routes.budgets)))
          else
            Card(
              child: Column(children: [
                for (final b in budgets)
                  ListTile(
                    title: Text(b.budget.categoryId == null
                        ? 'overall_budget'.tr
                        : controller.categories.labelOf(b.budget.categoryId)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(
                        value: b.ratio.clamp(0, 1).toDouble(),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                        color: b.over
                            ? AppColors.debit
                            : b.ratio > 0.8
                                ? AppColors.warning
                                : AppColors.credit,
                      ),
                    ),
                    trailing: Text('${Fmt.compact(b.spent)} / ${Fmt.compact(b.budget.monthlyLimit)}'),
                  ),
              ]),
            ),

          SectionHeader('accounts'.tr),
          Card(
            child: Column(children: [
              for (final a in controller.accounts)
                ListTile(
                  leading: Icon(a.kind == 'mobile_money'
                      ? Icons.phone_iphone
                      : a.kind == 'cash'
                          ? Icons.payments_outlined
                          : Icons.account_balance),
                  title: Text(a.name),
                  subtitle: a.balanceAt == null ? null : Text('${'as_of'.tr} ${Fmt.dateTime(a.balanceAt!)}'),
                  trailing: Text(Fmt.money(a.balance, a.currency), style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              if (controller.accounts.isEmpty) ListTile(title: Text('no_accounts'.tr)),
            ]),
          ),
        ]);
      }),
    );
  }
}
