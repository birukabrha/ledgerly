import 'package:get/get.dart';

import '../models/entities.dart';
import '../models/transaction.dart';
import '../services/core/period.dart';
import '../services/ledger_service.dart';
import '../services/review_service.dart';
import '../services/settings_service.dart';
import '../services/share_intake_service.dart';
import 'category_prompt_controller.dart';

class HomeController extends GetxController {
  final LedgerService ledger = Get.find();
  final ReviewService review = Get.find();
  final SettingsService settings = Get.find();

  final period = Period.month.obs;

  double get totalBalance => ledger.totalBalance;
  String get currency => settings.displayCurrency.value;

  List<Account> get accounts {
    final list = ledger.accounts.values.toList()
      ..sort((a, b) => b.balance.compareTo(a.balance));
    return list;
  }

  PeriodTotals get totals => ledger.totals(period.value.range());

  List<LedgerTransaction> get recent => ledger.transactions.take(8).toList();

  int get uncategorizedCount => ledger.uncategorized.length;
  int get reviewCount => review.items.length;

  void setPeriod(Period p) => period.value = p;

  void categorizeAll() =>
      Get.find<CategoryPromptController>().enqueueUncategorized();

  Future<void> pasteFromClipboard() =>
      Get.find<ShareIntakeService>().importFromClipboard();
}
