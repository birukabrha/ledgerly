import 'package:get/get.dart';

import '../models/entities.dart';
import '../routes/app_routes.dart';
import '../services/ingestion_service.dart';
import '../services/review_service.dart';
import '../services/core/template_engine.dart';
import 'manual_entry_controller.dart';

class ReviewController extends GetxController {
  final ReviewService service = Get.find();
  final IngestionService ingestion = Get.find();

  void test(ReviewItem i) =>
      Get.toNamed(Routes.simulator, arguments: {'text': i.body, 'sender': i.sender});

  void createTemplate(ReviewItem i) =>
      Get.toNamed(Routes.templateEditor, arguments: {'sample': i.body, 'sender': i.sender});

  /// Log manually, prefilled with a best-effort amount guess.
  Future<void> logManually(ReviewItem i) async {
    final m = RegExp(r'(?:ETB|Birr|ብር|USD)\s*([\d,]+(?:\.\d+)?)', caseSensitive: false)
        .firstMatch(i.body);
    final added = await ManualEntryController.open(
      amount: TemplateEngine.parseAmount(m?.group(1)),
      note: i.body,
      at: i.receivedAt,
    );
    if (added) service.remove(i.id);
  }

  void dismiss(ReviewItem i) => service.remove(i.id);

  void retryAll() {
    final n = ingestion.reparseReviewQueue();
    Get.snackbar('reparse'.tr, 'review_resolved'.trParams({'n': '$n'}),
        snackPosition: SnackPosition.BOTTOM);
  }
}
