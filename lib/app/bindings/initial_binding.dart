import 'package:get/get.dart';

import '../controllers/category_prompt_controller.dart';
import '../services/ad_service.dart';
import '../services/android_sms_service.dart';
import '../services/app_lock_service.dart';
import '../services/backup_service.dart';
import '../services/budget_service.dart';
import '../services/category_service.dart';
import '../services/ingestion_service.dart';
import '../services/ledger_service.dart';
import '../services/review_service.dart';
import '../services/sender_service.dart';
import '../services/settings_service.dart';
import '../services/share_intake_service.dart';
import '../services/storage_service.dart';
import '../services/template_service.dart';

/// Registers permanent services in dependency order before runApp.
/// Everything here is platform-agnostic except AndroidSmsService, which
/// degrades to "unsupported" on iOS.
class InitialBinding {
  static Future<void> init() async {
    await Get.putAsync(() => StorageService().init(), permanent: true);
    Get.put(SettingsService().init(), permanent: true);
    await Get.putAsync(() => TemplateService().init(), permanent: true);
    Get.put(SenderService().init(), permanent: true);
    Get.put(CategoryService().init(), permanent: true);
    Get.put(LedgerService().init(), permanent: true);
    Get.put(ReviewService().init(), permanent: true);
    Get.put(BudgetService().init(), permanent: true);
    Get.put(IngestionService(), permanent: true);
    Get.put(BackupService(), permanent: true);
    await Get.putAsync(() => AppLockService().init(), permanent: true);
    await Get.putAsync(() => AndroidSmsService().init(), permanent: true);
    await Get.putAsync(() => ShareIntakeService().init(), permanent: true);
    await Get.putAsync(() => AdService().init(), permanent: true);
    Get.put(CategoryPromptController(), permanent: true);
  }
}
