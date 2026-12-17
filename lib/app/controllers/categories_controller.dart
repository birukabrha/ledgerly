import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/defaults.dart';
import '../models/entities.dart';
import '../services/category_service.dart';

class CategoriesController extends GetxController {
  final CategoryService service = Get.find();

  final nameCtrl = TextEditingController();
  final nameAmCtrl = TextEditingController();
  final icon = 'other'.obs;
  final color = kCategoryColors.first.obs;
  final kind = CategoryKind.expense.obs;
  LedgerCategory? editing;

  @override
  void onClose() {
    nameCtrl.dispose();
    nameAmCtrl.dispose();
    super.onClose();
  }

  /// [kind] presets the type of a new category (e.g. from a debit
  /// transaction: expense); ignored when editing an existing one.
  void startEdit([LedgerCategory? c, CategoryKind? kind]) {
    editing = c;
    nameCtrl.text = c?.name ?? '';
    nameAmCtrl.text = c?.nameAm ?? '';
    icon.value = c?.icon ?? 'other';
    color.value = c?.color ?? kCategoryColors[service.categories.length % kCategoryColors.length];
    this.kind.value = c?.kind ?? kind ?? CategoryKind.expense;
  }

  /// Saves the form. Returns the category's id, or null if the name is empty.
  String? save() {
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return null;
    final c = editing;
    if (c == null) {
      return service.add(
          name: name,
          nameAm: nameAmCtrl.text.trim().isEmpty ? null : nameAmCtrl.text.trim(),
          icon: icon.value,
          color: color.value,
          kind: kind.value).id;
    } else {
      service.update(c.copyWith(
          name: name,
          nameAm: nameAmCtrl.text.trim(),
          icon: icon.value,
          color: color.value,
          kind: c.system ? c.kind : kind.value));
      return c.id;
    }
  }

  Future<void> delete(LedgerCategory c) async {
    if (c.system) {
      Get.snackbar('cannot_delete'.tr, 'system_category'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text('delete_category'.tr),
      content: Text('delete_category_hint'.tr),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('delete'.tr)),
      ],
    ));
    if (ok == true) service.delete(c.id);
  }

  void reorder(int a, int b) => service.reorder(a, b);
}
