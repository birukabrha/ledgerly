import 'dart:io' show Platform;

import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/android_sms_service.dart';
import '../services/settings_service.dart';

class OnboardingController extends GetxController {
  final SettingsService settings = Get.find();
  final AndroidSmsService sms = Get.find();
  final page = 0.obs;

  bool get isAndroid => Platform.isAndroid;

  void setLanguage(String code) => settings.setLanguage(code);

  void setHistoryRange(HistoryRange r) => settings.historyRange.value = r;

  Future<void> grantSms() async {
    await sms.requestPermission();
  }

  void finish() {
    settings.onboarded.value = true;
    Get.offAllNamed(Routes.shell);
  }
}
