import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/budget_service.dart';
import '../services/category_service.dart';
import '../services/ledger_service.dart';
import '../services/settings_service.dart';

class BudgetsController extends GetxController {
  final BudgetService service = Get.find();
  final CategoryService categories = Get.find();
  final LedgerService ledger = Get.find();
  final SettingsService settings = Get.find();

  final limitCtrl = TextEditingController();
  final scope = RxnString(); // null = overall

  @override
  void onClose() {
    limitCtrl.dispose();
    super.onClose();
  }

  List<BudgetProgress> get progress {
    // Touch reactive sources so Obx rebuilds on ledger/budget changes.
    ledger.transactions.length;
    service.budgets.length;
    return service.progress();
  }

  void startEdit({String? categoryId, double? limit}) {
    scope.value = categoryId;
    limitCtrl.text = limit == null ? '' : limit.toStringAsFixed(0);
  }

  bool save() {
    final v = double.tryParse(limitCtrl.text.replaceAll(',', '').trim());
    if (v == null || v <= 0) return false;
    service.upsert(scope.value, v);
    return true;
  }

  void remove(String id) => service.remove(id);
}
