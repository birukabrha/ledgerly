import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/transaction.dart';
import '../routes/app_routes.dart';
import '../services/category_service.dart';
import '../services/ledger_service.dart';

class TransactionDetailController extends GetxController {
  final LedgerService ledger = Get.find();
  final CategoryService categories = Get.find();
  late final String id;
  final noteCtrl = TextEditingController();

  LedgerTransaction? get txn => ledger.byId(id);

  @override
  void onInit() {
    super.onInit();
    id = Get.arguments as String;
    noteCtrl.text = txn?.note ?? '';
  }

  @override
  void onClose() {
    noteCtrl.dispose();
    super.onClose();
  }

  void setCategory(String c) => ledger.setCategory(id, c);

  void setTransfer(bool v) => ledger.setTransfer(id, v);

  void saveNote() {
    final t = txn;
    if (t == null) return;
    ledger.update(t.copyWith(note: noteCtrl.text.trim()));
    Get.snackbar('saved'.tr, '', snackPosition: SnackPosition.BOTTOM);
  }

  void openInSimulator() =>
      Get.toNamed(Routes.simulator, arguments: {'text': txn?.rawText ?? '', 'sender': txn?.sender});

  Future<void> delete() async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text('delete_txn'.tr),
      content: Text('delete_txn_hint'.tr),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('delete'.tr)),
      ],
    ));
    if (ok == true) {
      ledger.delete(id);
      Get.back();
    }
  }
}
