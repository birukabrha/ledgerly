import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/sms_template.dart';
import '../services/core/template_engine.dart';
import '../services/core/template_validator.dart';
import '../services/template_service.dart';

/// Create / customize a template with a live test against a sample SMS.
class TemplateEditorController extends GetxController {
  final TemplateService service = Get.find();

  SmsTemplate? _base;
  final kind = TemplateKind.debit.obs;
  final caseInsensitive = true.obs;
  final language = 'en'.obs;
  final accountKind = 'bank'.obs;
  final issues = <String>[].obs;
  final preview = Rxn<ParsedSms>();
  final sampleText = ''.obs;

  final name = TextEditingController();
  final provider = TextEditingController();
  final senders = TextEditingController();
  final match = TextEditingController();
  final debitKw = TextEditingController();
  final creditKw = TextEditingController();
  final amount = TextEditingController();
  final balance = TextEditingController();
  final reference = TextEditingController();
  final counterparty = TextEditingController();
  final account = TextEditingController();
  final currency = TextEditingController(text: 'ETB');
  final sample = TextEditingController();

  List<TextEditingController> get _all => [
        name, provider, senders, match, debitKw, creditKw, amount, balance,
        reference, counterparty, account, currency, sample
      ];

  bool get isNew => _base == null;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      _base = args['template'] as SmsTemplate?;
      final s = args['sample'] as String?;
      if (s != null) sample.text = s;
      final snd = args['sender'] as String?;
      if (snd != null && snd != '?') senders.text = snd;
    }
    final t = _base;
    if (t != null) {
      name.text = t.providerName;
      provider.text = t.provider;
      senders.text = t.senders.join(', ');
      match.text = t.match;
      debitKw.text = t.debitKeywords.join(', ');
      creditKw.text = t.creditKeywords.join(', ');
      amount.text = t.fields['amount'] ?? '';
      balance.text = t.fields['balance'] ?? '';
      reference.text = t.fields['reference'] ?? '';
      counterparty.text = t.fields['counterparty'] ?? '';
      account.text = t.fields['account'] ?? '';
      currency.text = t.currency;
      if (sample.text.isEmpty) sample.text = t.sample ?? '';
      kind.value = t.kind;
      caseInsensitive.value = t.caseInsensitive;
      language.value = t.language;
      accountKind.value = t.accountKind;
    } else if (amount.text.isEmpty) {
      amount.text = r'(?:ETB|Birr|ብር)\s*([\d,]+(?:\.\d+)?)';
      balance.text = r'balance[^0-9]{0,25}?([\d,]+(?:\.\d+)?)';
    }
    for (final c in _all) {
      c.addListener(() => sampleText.value = '${DateTime.now().microsecondsSinceEpoch}');
    }
    // Live re-validation, debounced while typing.
    debounce(sampleText, (_) => test(), time: const Duration(milliseconds: 350));
    everAll([kind, caseInsensitive], (_) => test());
    test();
  }

  @override
  void onClose() {
    for (final c in _all) {
      c.dispose();
    }
    super.onClose();
  }

  List<String> _csv(String s) =>
      s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Map<String, dynamic> _json() {
    final providerKey = provider.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    final id = _base?.id ??
        'user_${providerKey.isEmpty ? 'custom' : providerKey}_${DateTime.now().millisecondsSinceEpoch}';
    return {
      'id': id,
      'version': _base?.version ?? 1,
      'provider': providerKey.isEmpty ? 'custom' : providerKey,
      'providerName': name.text.trim().isEmpty ? provider.text.trim() : name.text.trim(),
      'accountKind': accountKind.value,
      'language': language.value,
      'senders': _csv(senders.text),
      'match': match.text,
      'type': kind.value.name,
      'debitKeywords': _csv(debitKw.text),
      'creditKeywords': _csv(creditKw.text),
      'currency': currency.text.trim().isEmpty ? 'ETB' : currency.text.trim().toUpperCase(),
      'priority': 30, // user templates outrank bundled/remote ones
      'caseInsensitive': caseInsensitive.value,
      'fields': {
        'amount': amount.text,
        if (balance.text.isNotEmpty) 'balance': balance.text,
        if (reference.text.isNotEmpty) 'reference': reference.text,
        if (counterparty.text.isNotEmpty) 'counterparty': counterparty.text,
        if (account.text.isNotEmpty) 'account': account.text,
      },
      if (sample.text.trim().isNotEmpty) 'sample': sample.text.trim(),
      if (_base?.overridesId != null) 'overridesId': _base!.overridesId,
      if (_base?.baseVersion != null) 'baseVersion': _base!.baseVersion,
    };
  }

  void test() {
    final res = TemplateValidator.validateTemplate(_json(),
        engine: service.engine, origin: TemplateOrigin.user);
    issues.assignAll(res.issues.map((e) => e.message));
    final t = res.template;
    preview.value = (t != null && sample.text.trim().isNotEmpty)
        ? TemplateEngine().parseWith(t, sample.text.trim())
        : null;
  }

  /// Fill the match regex with a distinctive phrase from the sample.
  void suggestMatchFromSample() {
    final s = sample.text.toLowerCase();
    for (final kw in [
      'has been debited', 'has been credited', 'you have transferred',
      'you have received', 'you have paid', 'withdrawn', 'deposited',
      'ተቀንሷል', 'ገቢ ተደርጓል', 'ተቀብለዋል', 'አስተላልፈዋል'
    ]) {
      if (s.contains(kw)) {
        match.text = kw;
        return;
      }
    }
  }

  void save() {
    test();
    if (issues.isNotEmpty) {
      Get.snackbar('template_invalid'.tr, issues.first, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final res = TemplateValidator.validateTemplate(_json(), origin: TemplateOrigin.user);
    service.saveUserTemplate(res.template!);
    Get.back();
    Get.snackbar('saved'.tr, 'template_saved_hint'.tr, snackPosition: SnackPosition.BOTTOM);
  }
}
