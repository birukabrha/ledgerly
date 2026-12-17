import 'package:get/get.dart';

import '../data/app_config.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import '../services/budget_service.dart';
import '../services/category_service.dart';
import '../services/core/period.dart';
import '../services/ledger_service.dart';
import '../services/settings_service.dart';

class CategorySlice {
  final LedgerCategory? category;
  final double amount;
  final double share;
  const CategorySlice(this.category, this.amount, this.share);
}

class InsightsController extends GetxController {
  final LedgerService ledger = Get.find();
  final CategoryService categories = Get.find();
  final BudgetService budgets = Get.find();
  final SettingsService settings = Get.find();

  final period = Period.month.obs;
  final type = TxnType.debit.obs;

  String get currency => AppConfig.currency;

  PeriodTotals get totals => ledger.totals(period.value.range());

  List<CategorySlice> get slices {
    final m = ledger.byCategory(period.value.range(), type.value);
    final total = m.values.fold(0.0, (a, b) => a + b);
    final list = m.entries
        .map((e) => CategorySlice(categories.byId(e.key), e.value,
            total == 0 ? 0 : e.value / total))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  /// Daily (week/month) or monthly (year) debit/credit buckets for the bar chart.
  List<({String label, double debit, double credit})> get series {
    final r = period.value.range();
    final buckets = <({String label, double debit, double credit})>[];
    if (period.value == Period.year) {
      for (var m = 1; m <= 12; m++) {
        final t = ledger.totals(DateRange(DateTime(r.start.year, m), DateTime(r.start.year, m + 1)));
        buckets.add((label: '$m', debit: t.debit, credit: t.credit));
      }
    } else if (period.value == Period.today) {
      final t = ledger.totals(r);
      buckets.add((label: 'period_today'.tr, debit: t.debit, credit: t.credit));
    } else {
      for (var d = r.start; d.isBefore(r.end); d = DateTime(d.year, d.month, d.day + 1)) {
        final t = ledger.totals(DateRange(d, DateTime(d.year, d.month, d.day + 1)));
        buckets.add((label: '${d.day}', debit: t.debit, credit: t.credit));
      }
    }
    return buckets;
  }

  List<Account> get accounts =>
      ledger.accounts.values.toList()..sort((a, b) => b.balance.compareTo(a.balance));

  List<BudgetProgress> get budgetProgress => budgets.progress();
}
