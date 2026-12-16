import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/ad_service.dart';
import '../services/android_sms_service.dart';
import '../services/app_lock_service.dart';
import '../services/backup_service.dart';
import '../services/settings_service.dart';
import '../services/template_service.dart';
import 'templates_controller.dart';

class SettingsController extends GetxController {
  final SettingsService settings = Get.find();
  final TemplateService templates = Get.find();
  final AndroidSmsService sms = Get.find();
  final AppLockService lock = Get.find();
  final AdService ads = Get.find();
  final BackupService backup = Get.find();

  bool get isAndroid => Platform.isAndroid;

  void setLanguage(String code) => settings.setLanguage(code);
  void setCurrency(String c) => settings.displayCurrency.value = c;
  void setTheme(ThemeMode m) => settings.setTheme(m);

  Future<void> checkTemplates() => checkTemplatesWithFeedback();

  Future<void> exportCsv() => backup.exportCsv();
  Future<void> exportJson() => backup.exportJson();

  Future<void> restore() async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text('restore'.tr),
      content: Text('restore_warning'.tr),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('restore'.tr)),
      ],
    ));
    if (ok != true) return;
    final err = await backup.pickAndRestore();
    if (err == 'restore_cancelled') return;
    Get.snackbar('restore'.tr, (err ?? 'restore_done').tr,
        snackPosition: SnackPosition.BOTTOM);
  }
}
