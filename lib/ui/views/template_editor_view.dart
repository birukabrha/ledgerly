import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/template_editor_controller.dart';
import '../../app/models/sms_template.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';

class TemplateEditorView extends GetView<TemplateEditorController> {
  const TemplateEditorView({super.key});

  Widget _field(TextEditingController c, String label, {String? hint, bool mono = true, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          maxLines: lines,
          minLines: 1,
          style: mono ? const TextStyle(fontFamily: 'monospace', fontSize: 13) : null,
          decoration: InputDecoration(labelText: label.tr, helperText: hint?.tr),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(controller.isNew ? 'new_template'.tr : 'edit_template'.tr),
          actions: [TextButton(onPressed: controller.save, child: Text('save'.tr))],
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          SectionHeader('sample_sms'.tr,
              trailing: TextButton(onPressed: controller.suggestMatchFromSample, child: Text('suggest_match'.tr))),
          _field(controller.sample, 'sample_sms', mono: false, lines: 5),
          Obx(() {
            final p = controller.preview.value;
            final issues = controller.issues;
            if (issues.isNotEmpty) {
              return Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final i in issues) Text('• $i'),
                  ]),
                ),
              );
            }
            if (p == null) {
              return Card(child: ListTile(leading: const Icon(Icons.info_outline), title: Text('template_no_match'.tr)));
            }
            return Card(
              color: AppColors.credit.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '✓ ${p.type.name.toUpperCase()}  ${Fmt.money(p.amount, p.currency)}\n'
                  '${'balance'.tr}: ${p.balance == null ? '—' : Fmt.money(p.balance!, p.currency)}\n'
                  '${'counterparty'.tr}: ${p.counterparty ?? '—'}\n'
                  '${'reference'.tr}: ${p.reference ?? '—'}\n'
                  '${'account'.tr}: ${p.accountMask ?? '—'}',
                ),
              ),
            );
          }),
          SectionHeader('provider'.tr),
          _field(controller.name, 'provider_name', mono: false),
          _field(controller.provider, 'provider_key', hint: 'provider_key_hint'),
          _field(controller.senders, 'template_senders', hint: 'template_senders_hint', mono: false),
          Obx(() => Wrap(spacing: 8, children: [
                for (final l in ['en', 'am'])
                  ChoiceChip(
                      label: Text(l == 'en' ? 'English' : 'አማርኛ'),
                      selected: controller.language.value == l,
                      onSelected: (_) => controller.language.value = l),
                for (final k in ['bank', 'mobile_money'])
                  ChoiceChip(
                      label: Text('kind_$k'.tr),
                      selected: controller.accountKind.value == k,
                      onSelected: (_) => controller.accountKind.value = k),
              ])),
          SectionHeader('matching'.tr),
          _field(controller.match, 'match_regex', hint: 'match_regex_hint'),
          Obx(() => SegmentedButton<TemplateKind>(
                segments: [
                  for (final k in TemplateKind.values) ButtonSegment(value: k, label: Text('kind_${k.name}'.tr)),
                ],
                selected: {controller.kind.value},
                onSelectionChanged: (s) => controller.kind.value = s.first,
              )),
          const SizedBox(height: 10),
          Obx(() => controller.kind.value == TemplateKind.auto
              ? Column(children: [
                  _field(controller.debitKw, 'debit_keywords', mono: false),
                  _field(controller.creditKw, 'credit_keywords', mono: false),
                ])
              : const SizedBox.shrink()),
          Obx(() => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('case_insensitive'.tr),
                value: controller.caseInsensitive.value,
                onChanged: (v) => controller.caseInsensitive.value = v,
              )),
          SectionHeader('fields'.tr),
          _field(controller.amount, 'amount_regex', hint: 'capture_group_hint'),
          _field(controller.balance, 'balance_regex'),
          _field(controller.counterparty, 'counterparty_regex'),
          _field(controller.reference, 'reference_regex'),
          _field(controller.account, 'account_regex'),
          _field(controller.currency, 'currency', mono: false),
        ]),
      );
}
