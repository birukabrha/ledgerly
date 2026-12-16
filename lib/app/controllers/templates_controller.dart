import 'package:get/get.dart';

import '../models/sms_template.dart';
import '../routes/app_routes.dart';
import '../services/core/template_merger.dart';
import '../services/ingestion_service.dart';
import '../services/template_service.dart';

class TemplatesController extends GetxController {
  final TemplateService service = Get.find();
  final IngestionService ingestion = Get.find();

  /// Grouped by provider name for display.
  Map<String, List<SmsTemplate>> get grouped {
    final m = <String, List<SmsTemplate>>{};
    for (final t in service.templates) {
      m.putIfAbsent(t.providerName, () => []).add(t);
    }
    return m;
  }

  bool isEnabled(SmsTemplate t) => service.isEnabled(t);
  void toggle(SmsTemplate t, bool v) => service.setEnabled(t, v);

  void customize(SmsTemplate t) =>
      Get.toNamed(Routes.templateEditor, arguments: {'template': service.forkForEditing(t)});

  void create() => Get.toNamed(Routes.templateEditor);

  void deleteUser(SmsTemplate t) => service.deleteUserTemplate(t.id);

  void keepMine(TemplateConflict c) => service.keepMine(c);
  void useUpdated(TemplateConflict c) => service.useUpdated(c);

  Future<void> checkUpdates() => checkTemplatesWithFeedback();

  void reparse() {
    final r = ingestion.reparseReviewQueue();
    final t = ingestion.reparseTransactions();
    Get.snackbar('reparse'.tr,
        'reparse_result'.trParams({'review': '$r', 'txns': '$t'}),
        snackPosition: SnackPosition.BOTTOM);
  }
}

/// Manual "Check for template updates" with user feedback.
Future<void> checkTemplatesWithFeedback() async {
  final r = await Get.find<TemplateService>().checkForUpdates();
  final msg = switch (r.status) {
    TemplateUpdateStatus.updated =>
      'templates_updated'.trParams({'added': '${r.added}', 'changed': '${r.changed}'}),
    TemplateUpdateStatus.upToDate => 'templates_up_to_date'.tr,
    TemplateUpdateStatus.offline => 'templates_offline'.tr,
    TemplateUpdateStatus.rejected => '${'templates_rejected'.tr} ${r.message ?? ''}',
    TemplateUpdateStatus.error => '${'templates_error'.tr} ${r.message ?? ''}',
  };
  Get.snackbar('templates'.tr, msg.trim(), snackPosition: SnackPosition.BOTTOM);
}
