import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../models/entities.dart';
import '../models/transaction.dart';
import 'core/period.dart';
import 'ledger_service.dart';
import 'storage_service.dart';

class BudgetProgress {
  final Budget budget;
  final double spent;
  const BudgetProgress(this.budget, this.spent);
  double get ratio =>
      budget.monthlyLimit <= 0 ? 0 : spent / budget.monthlyLimit;
  double get remaining => budget.monthlyLimit - spent;
  bool get over => spent > budget.monthlyLimit;
}

/// Soft monthly budgets (overall or per category). Transfers never count.
class BudgetService extends GetxService {
  final StorageService _storage = Get.find();
  final LedgerService _ledger = Get.find();
  final budgets = <Budget>[].obs;

  BudgetService init() {
    budgets.assignAll(_storage.readList(StorageKeys.budgets).map(Budget.fromJson));
    return this;
  }

  /// One budget per scope; setting again replaces it.
  void upsert(String? categoryId, double limit) {
    budgets.removeWhere((b) => b.categoryId == categoryId);
    if (limit > 0) {
      budgets.add(Budget(id: const Uuid().v4(), categoryId: categoryId, monthlyLimit: limit));
    }
    _persist();
  }

  void remove(String id) {
    budgets.removeWhere((b) => b.id == id);
    _persist();
  }

  void replaceAll(List<Budget> list) {
    budgets.assignAll(list);
    _persist();
  }

  List<BudgetProgress> progress([DateTime? now]) {
    final r = Period.month.range(now);
    final spentByCat = _ledger.byCategory(r, TxnType.debit);
    final overall = spentByCat.values.fold(0.0, (a, b) => a + b);
    return budgets
        .map((b) => BudgetProgress(
            b, b.categoryId == null ? overall : (spentByCat[b.categoryId] ?? 0)))
        .toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));
  }

  void _persist() =>
      _storage.writeList(StorageKeys.budgets, budgets.map((e) => e.toJson()));
}
