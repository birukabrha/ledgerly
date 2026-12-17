import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ui/widgets/manual_entry_sheet.dart';
import '../models/transaction.dart';
import '../services/category_service.dart';
import '../services/ingestion_service.dart';
import '../services/ledger_service.dart';
import '../../ui/widgets/glass.dart';

/// Manual transaction entry (cash, or an SMS that could not be parsed).
class ManualEntryController extends GetxController {
  static const cashAccountId = 'cash:main';

  final LedgerService ledger = Get.find();
  final CategoryService categories = Get.find();
  final IngestionService ingestion = Get.find();

  final type = TxnType.debit.obs;
  final accountId = cashAccountId.obs;
  final categoryId = RxnString();
  final date = DateTime.now().obs;
  final amountCtrl = TextEditingController();
  final counterpartyCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void onClose() {
    amountCtrl.dispose();
    counterpartyCtrl.dispose();
    noteCtrl.dispose();
    super.onClose();
  }

  /// Opens the sheet; returns true when a transaction was saved.
  static Future<bool> open({double? amount, String? note, DateTime? at}) async {
    final c = Get.put(ManualEntryController());
    if (amount != null) c.amountCtrl.text = amount.toStringAsFixed(2);
    if (note != null) c.noteCtrl.text = note;
    if (at != null) c.date.value = at;
    final saved = await showGlassSheet<bool>(const ManualEntrySheet());
    Get.delete<ManualEntryController>();
    return saved == true;
  }

  Future<void> pickDate(BuildContext context) async {
    final d = await showDatePicker(
      context: context,
      initialDate: date.value,
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (d != null) date.value = DateTime(d.year, d.month, d.day, date.value.hour, date.value.minute);
  }

  void save() {
    final amount = double.tryParse(amountCtrl.text.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) {
      Get.snackbar('invalid_amount'.tr, '', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    // Cash exists only once the user records something in it.
    if (accountId.value == cashAccountId) {
      ledger.ensureAccount(provider: 'cash', providerName: 'Cash', kind: 'cash');
    }
    ingestion.addManual(
      type: type.value,
      amount: amount,
      accountId: accountId.value,
      counterparty: counterpartyCtrl.text.trim().isEmpty ? null : counterpartyCtrl.text.trim(),
      categoryId: categoryId.value,
      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      at: date.value,
    );
    Get.back(result: true);
  }
}
