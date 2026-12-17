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
import '../widgets/provider_badge.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class InsightsView extends GetView<InsightsController> {
  const InsightsView({super.key});

  IconData _kindIcon(String kind) => switch (kind) {
        'mobile_money' => Icons.phone_iphone_rounded,
        'cash' => Icons.payments_rounded,
        _ => Icons.account_balance_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassScaffold(
      appBar: AppBar(toolbarHeight: 64, title: Text('insights'.tr)),
      body: Column(children: [
        Expanded(
          child: Obx(() {
            controller.ledger.transactions.length;
            controller.budgets.budgets.length;
            final lang = Get.find<SettingsService>().language.value;
            final cur = controller.currency;
            final totals = controller.totals;
            final series = controller.series;
            final slices = controller.slices;
            final budgets = controller.budgetProgress;
            final period = controller.period.value;
            final type = controller.type.value;
            var i = 0;
            return ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, navClearance(context)), children: [
              FadeSlideIn(
                index: i++,
                child: PeriodSelector(value: period, onChanged: (p) => controller.period.value = p),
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
              const SizedBox(height: 12),
              FadeSlideIn(
                index: i++,
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(children: [
                    IconBubble(Icons.balance_rounded,
                        color: totals.net < 0 ? AppColors.debit : AppColors.credit, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('net'.tr, style: t.labelMedium),
                        Text('transfers_excluded'.tr, style: t.bodySmall),
                      ]),
                    ),
                    AnimatedMoney(totals.net,
                        currency: cur,
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: totals.net < 0 ? AppColors.debit : AppColors.credit,
                        )),
                  ]),
                ),
              ),

              SectionHeader('debit_vs_credit'.tr,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    _LegendDot(color: AppColors.debit, label: 'spent'.tr),
                    const SizedBox(width: 10),
                    _LegendDot(color: AppColors.credit, label: 'received'.tr),
                  ])),
              FadeSlideIn(
                index: i++,
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(8, 22, 16, 10),
                  child: SizedBox(
                    height: 200,
                    child: _FlowChart(key: ValueKey('bars-$period'), series: series, currency: cur),
                  ),
                ),
              ),

              SectionHeader('by_category'.tr,
                  trailing: SizedBox(
                    width: 190,
                    child: GlassSegmented<TxnType>(
                      dense: true,
                      values: const [TxnType.debit, TxnType.credit],
                      value: type,
                      label: (v) => v == TxnType.debit ? 'spent'.tr : 'received'.tr,
                      onChanged: (v) => controller.type.value = v,
                    ),
                  )),
              FadeSlideIn(
                index: i++,
                child: GlassCard(
                  child: slices.isEmpty
                      ? SizedBox(height: 80, child: Center(child: Text('no_data'.tr, style: t.bodySmall)))
                      : _CategoryBreakdown(
                          key: ValueKey('pie-$period-$type'),
                          slices: slices,
                          lang: lang,
                          currency: cur,
                        ),
                ),
              ),

              SectionHeader('budgets'.tr,
                  trailing: TextButton(onPressed: () => Get.toNamed(Routes.budgets), child: Text('manage'.tr))),
              FadeSlideIn(
                index: i++,
                child: budgets.isEmpty
                    ? GlassGroup(children: [
                        GlassTile(
                          icon: Icons.savings_rounded,
                          color: AppColors.violet,
                          title: 'no_budgets'.tr,
                          chevron: true,
                          onTap: () => Get.toNamed(Routes.budgets),
                        ),
                      ])
                    : GlassCard(
                        child: Column(children: [
                          for (var j = 0; j < budgets.length; j++) ...[
                            if (j > 0) const SizedBox(height: 16),
                            Builder(builder: (_) {
                              final b = budgets[j];
                              final color = b.over
                                  ? AppColors.debit
                                  : b.ratio > 0.8
                                      ? AppColors.warning
                                      : AppColors.credit;
                              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Expanded(
                                    child: Text(
                                      b.budget.categoryId == null
                                          ? 'overall_budget'.tr
                                          : controller.categories.labelOf(b.budget.categoryId),
                                      style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Text('${Fmt.compact(b.spent)} / ${Fmt.compact(b.budget.monthlyLimit)}',
                                      style: t.labelLarge?.copyWith(color: color)),
                                ]),
                                const SizedBox(height: 8),
                                GlowBar(value: b.ratio, color: color, height: 10),
                              ]);
                            }),
                          ],
                        ]),
                      ),
              ),

              SectionHeader('accounts'.tr),
              FadeSlideIn(
                index: i++,
                child: GlassGroup(children: [
                  for (final a in controller.accounts)
                    GlassTile(
                      icon: _kindIcon(a.kind),
                      leading: ProviderBadge(a, size: 36),
                      title: a.name,
                      subtitle: a.includeInTotal
                          ? (a.balanceAt == null ? null : '${'as_of'.tr} ${Fmt.dateTime(a.balanceAt!)}')
                          : 'excluded_from_total'.tr,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedMoney(a.balance,
                            currency: a.currency, style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'include_in_total'.tr,
                          child: Switch.adaptive(
                            value: a.includeInTotal,
                            onChanged: (v) => controller.ledger.setIncludeInTotal(a.id, v),
                          ),
                        ),
                      ]),
                    ),
                  if (controller.accounts.isEmpty)
                    GlassTile(icon: Icons.account_balance_rounded, title: 'no_accounts'.tr),
                ]),
              ),
            ]);
          }),
        ),
        const AdBanner(),
      ]),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.23), blurRadius: 3.6)],
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ]);
}

/// Spent vs received bars that grow in, with touch tooltips.
class _FlowChart extends StatelessWidget {
  final List<({String label, double debit, double credit})> series;
  final String currency;
  const _FlowChart({super.key, required this.series, required this.currency});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxY = series.fold<double>(0, (m, b) => [m, b.debit, b.credit].reduce((a, c) => a > c ? a : c));
    if (maxY == 0) {
      return Center(child: Text('no_data'.tr, style: Theme.of(context).textTheme.bodySmall));
    }
    final dense = series.length > 12;
    final labelStyle = TextStyle(fontSize: 10, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600);
    BarChartRodData rod(double v, Color c) => BarChartRodData(
          toY: v,
          width: dense ? 4 : 10,
          borderRadius: BorderRadius.circular(dense ? 2 : 5),
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [c.withValues(alpha: 0.55), c],
          ),
        );
    return GrowIn(
      builder: (_, t) => BarChart(
        duration: Duration.zero,
        BarChartData(
          maxY: maxY * 1.15,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 3,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Glass.of(context).divider, strokeWidth: 1, dashArray: [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => scheme.inverseSurface,
              getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                '${series[group.x].label}\n',
                TextStyle(color: scheme.onInverseSurface, fontSize: 11, fontWeight: FontWeight.w600),
                children: [
                  TextSpan(
                    text: Fmt.money(rodIndex == 0 ? series[group.x].debit : series[group.x].credit, currency),
                    style: TextStyle(
                      color: rodIndex == 0 ? AppColors.debit : AppColors.credit,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: maxY / 3,
                getTitlesWidget: (v, _) => Text(Fmt.compact(v), style: labelStyle),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  final every = dense ? 5 : 1;
                  if (i < 0 || i >= series.length || i % every != 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(series[i].label, style: labelStyle),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < series.length; i++)
              BarChartGroupData(x: i, barsSpace: dense ? 1 : 4, barRods: [
                rod(series[i].debit * t, AppColors.debit),
                rod(series[i].credit * t, AppColors.credit),
              ]),
          ],
        ),
      ),
    );
  }
}

/// Donut that sweeps in; tapping a slice or a row highlights it.
class _CategoryBreakdown extends StatefulWidget {
  final List<CategorySlice> slices;
  final String lang;
  final String currency;
  const _CategoryBreakdown({super.key, required this.slices, required this.lang, required this.currency});

  @override
  State<_CategoryBreakdown> createState() => _CategoryBreakdownState();
}

class _CategoryBreakdownState extends State<_CategoryBreakdown> {
  int? _touched;

  Color _color(CategorySlice s) => s.category == null ? AppColors.transfer : Color(s.category!.color);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final slices = widget.slices;
    final focus = _touched == null ? null : slices[_touched!];
    final total = slices.fold<double>(0, (a, s) => a + s.amount);
    return Column(children: [
      SizedBox(
        height: 200,
        child: Stack(alignment: Alignment.center, children: [
          GrowIn(
            duration: const Duration(milliseconds: 1100),
            builder: (_, p) => PieChart(
              duration: const Duration(milliseconds: 220),
              PieChartData(
                startDegreeOffset: -90 + (1 - p) * -120,
                centerSpaceRadius: 58,
                sectionsSpace: 3,
                pieTouchData: PieTouchData(touchCallback: (event, resp) {
                  if (!event.isInterestedForInteractions) return;
                  final i = resp?.touchedSection?.touchedSectionIndex;
                  if (i != null && i >= 0 && i != _touched) setState(() => _touched = i);
                }),
                sections: [
                  for (var i = 0; i < slices.length; i++)
                    PieChartSectionData(
                      // Sweep: each slice grows from zero, the rest is a gap.
                      value: slices[i].amount * p,
                      color: _color(slices[i]),
                      radius: (i == _touched ? 36 : 28) * (0.6 + 0.4 * p),
                      title: '',
                      borderSide: i == _touched
                          ? BorderSide(color: Colors.white.withValues(alpha: 0.8), width: 2)
                          : BorderSide.none,
                    ),
                  if (p < 1)
                    PieChartSectionData(
                      value: total * (1 - p),
                      color: Colors.transparent,
                      radius: 28,
                      title: '',
                    ),
                ],
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Column(
              key: ValueKey(_touched),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  focus == null ? 'total'.tr : (focus.category?.label(widget.lang) ?? 'uncategorized'.tr),
                  style: t.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  focus == null ? Fmt.compact(total) : '${(focus.share * 100).round()}%',
                  style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: focus == null ? null : _color(focus),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < slices.length; i++)
        FadeSlideIn(
          index: i,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _touched = _touched == i ? null : i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: _touched == i ? _color(slices[i]).withValues(alpha: 0.10) : Colors.transparent,
              ),
              child: Row(children: [
                CategoryAvatar(slices[i].category, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text(slices[i].category?.label(widget.lang) ?? 'uncategorized'.tr,
                            style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      Text(Fmt.money(slices[i].amount, widget.currency),
                          style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 6),
                    GlowBar(value: slices[i].share, color: _color(slices[i]), height: 6),
                  ]),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}
