import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../models/entities.dart';
import '../models/sms_template.dart';
import '../models/transaction.dart';
import '../routes/app_routes.dart';
import '../services/core/template_engine.dart';
import '../services/ingestion_service.dart';
import '../services/sender_service.dart';
import '../services/template_service.dart';

/// "Paste / Simulate SMS": live template matching for testing, and the
/// manual paste-import path used heavily on iOS.
class SimulatorController extends GetxController {
  final TemplateService templates = Get.find();
  final SenderService senders = Get.find();
  final IngestionService ingestion = Get.find();

  final textCtrl = TextEditingController();
  final text = ''.obs;

  /// null = auto-detect (try every template).
  final sender = RxnString();
  final result = Rxn<ParsedSms>();

  /// Per-template diagnostics: which ones gated in / failed on amount.
  final diagnostics = <({SmsTemplate template, bool gate, bool parsed})>[].obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      textCtrl.text = (args['text'] as String?) ?? '';
      final s = args['sender'] as String?;
      if (s != null && senders.isWhitelisted(s)) {
        sender.value = senders.active
            .firstWhere((e) => TemplateEngine.sendersEqual(e.address, s))
            .address;
      }
    }
    textCtrl.addListener(() => text.value = textCtrl.text);
    text.value = textCtrl.text;
    debounce(text, (_) => run(), time: const Duration(milliseconds: 300));
    everAll([sender, templates.revision], (_) => run());
    run();
  }

  @override
  void onClose() {
    textCtrl.dispose();
    super.onClose();
  }

  void run() {
    final body = textCtrl.text.trim();
    if (body.isEmpty) {
      result.value = null;
      diagnostics.clear();
      return;
    }
    final active = templates.activeTemplates;
    result.value = templates.engine.parse(sender.value, body, active);
    diagnostics.assignAll(active
        .where((t) => templates.engine.templateAppliesToSender(t, sender.value))
        .map((t) {
      final gate = templates.engine
              .compile(t.match, caseInsensitive: t.caseInsensitive)
              ?.hasMatch(body) ??
          false;
      return (
        template: t,
        gate: gate,
        parsed: gate && templates.engine.parseWith(t, body) != null
      );
    }).where((d) => d.gate));
  }

  void import() {
    final body = textCtrl.text.trim();
    if (body.isEmpty) return;
    final out = ingestion.ingest(
      IncomingMessage(
          sender: sender.value ?? '',
          body: body,
          receivedAt: DateTime.now(),
          source: TxnSource.paste),
      requireWhitelist: false,
      queueUnmatched: sender.value != null,
    );
    final key = switch (out.status) {
      IngestStatus.added => 'imported',
      IngestStatus.duplicate => 'duplicate',
      IngestStatus.needsReview => 'needs_review',
      IngestStatus.unmatched => 'no_match',
      IngestStatus.ignored => 'ignored',
    };
    Get.snackbar(key.tr, '${key}_hint'.tr, snackPosition: SnackPosition.BOTTOM);
    if (out.status == IngestStatus.added) {
      textCtrl.clear();
      Get.back();
    }
  }

  void createTemplate() => Get.toNamed(Routes.templateEditor,
      arguments: {'sample': textCtrl.text.trim(), 'sender': sender.value});

  Future<void> pasteClipboard() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null) textCtrl.text = d!.text!;
  }
}
