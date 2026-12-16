import 'package:get/get.dart';

import '../services/android_sms_service.dart';
import '../services/settings_service.dart';
import '../services/share_intake_service.dart';
import '../services/template_service.dart';
import 'category_prompt_controller.dart';

/// Bottom navigation + launch-time jobs (non-blocking template refresh,
/// incremental inbox sync, pending shared texts, pending prompts).
class ShellController extends GetxController {
  final tab = 0.obs;

  @override
  void onReady() {
    super.onReady();
    final templates = Get.find<TemplateService>();
    if (Get.find<SettingsService>().autoRefreshTemplates.value) {
      templates.refreshInBackground();
    }
    final sms = Get.find<AndroidSmsService>();
    if (sms.supported) sms.syncInbox();
    Get.find<ShareIntakeService>().markReady();
    Get.find<CategoryPromptController>().maybeShow();
  }

  void go(int i) => tab.value = i;
}
