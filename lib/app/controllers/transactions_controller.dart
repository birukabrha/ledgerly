import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/transaction.dart';
import '../services/category_service.dart';
import '../services/ledger_service.dart';

enum TxnFilter { all, debit, credit, uncategorized, transfers }

class TransactionsController extends GetxController {
  final LedgerService ledger = Get.find();
  final CategoryService categories = Get.find();

  final searchCtrl = TextEditingController();
  final query = ''.obs;
  final filter = TxnFilter.all.obs;
  final accountId = RxnString();
  final categoryId = RxnString();
  final results = <LedgerTransaction>[].obs;

  @override
  void onInit() {
    super.onInit();
    debounce(query, (_) => _apply(), time: const Duration(milliseconds: 250));
    everAll([filter, accountId, categoryId, ledger.transactions], (_) => _apply());
    _apply();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }

  void _apply() {
    final q = query.value.trim().toLowerCase();
    results.assignAll(ledger.transactions.where((t) {
      switch (filter.value) {
        case TxnFilter.debit:
          if (t.type != TxnType.debit || t.isTransfer) return false;
        case TxnFilter.credit:
          if (t.type != TxnType.credit || t.isTransfer) return false;
        case TxnFilter.uncategorized:
          if (t.categoryId != null || t.isTransfer) return false;
        case TxnFilter.transfers:
          if (!t.isTransfer) return false;
        case TxnFilter.all:
          break;
      }
      if (accountId.value != null && t.accountId != accountId.value) return false;
      if (categoryId.value != null && t.categoryId != categoryId.value) return false;
      if (q.isEmpty) return true;
      return (t.counterparty ?? '').toLowerCase().contains(q) ||
          (t.reference ?? '').toLowerCase().contains(q) ||
          (t.note ?? '').toLowerCase().contains(q) ||
          categories.labelOf(t.categoryId).toLowerCase().contains(q) ||
          t.amount.toStringAsFixed(2).contains(q);
    }));
  }

  void clearFilters() {
    filter.value = TxnFilter.all;
    accountId.value = null;
    categoryId.value = null;
    searchCtrl.clear();
    query.value = '';
  }
}
