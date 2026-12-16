import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/simulator_controller.dart';
import '../../app/theme/app_theme.dart';

/// Paste / Simulate SMS. Same engine as live ingestion on both platforms.
class SimulatorView extends GetView<SimulatorController> {
  const SimulatorView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('simulator'.tr)),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          Obx(() => DropdownButtonFormField<String?>(
                initialValue: controller.sender.value,
                decoration: InputDecoration(labelText: 'sender'.tr),
                items: [
                  DropdownMenuItem(value: null, child: Text('auto_detect'.tr)),
                  ...controller.senders.active
                      .map((s) => DropdownMenuItem(value: s.address, child: Text('${s.label} (${s.address})'))),
                ],
                onChanged: (v) => controller.sender.value = v,
              )),
          const SizedBox(height: 12),
          TextField(
            controller: controller.textCtrl,
            maxLines: 7,
            minLines: 4,
            decoration: InputDecoration(
              hintText: 'paste_here'.tr,
              suffixIcon: IconButton(icon: const Icon(Icons.content_paste), onPressed: controller.pasteClipboard),
            ),
          ),
          const SizedBox(height: 12),
          Obx(() {
            final r = controller.result.value;
            if (controller.text.value.trim().isEmpty) {
              return Text('simulator_hint'.tr, style: Theme.of(context).textTheme.bodySmall);
            }
            if (r == null) {
              return Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text('no_match'.tr),
                  subtitle: Text('no_match_hint'.tr),
                ),
              );
            }
            final color = r.type.name == 'debit' ? AppColors.debit : AppColors.credit;
            Widget kv(String k, String? v) => ListTile(dense: true, title: Text(k.tr), trailing: Text(v ?? '—'));
            return Card(
              child: Column(children: [
                ListTile(
                  leading: Icon(Icons.check_circle, color: color),
                  title: Text('${r.type.name.toUpperCase()} · ${Fmt.money(r.amount, r.currency)}',
                      style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                  subtitle: Text('${r.template.providerName} · ${r.template.id}'),
                ),
                kv('balance', r.balance == null ? null : Fmt.money(r.balance!, r.currency)),
                kv('counterparty', r.counterparty),
                kv('reference', r.reference),
                kv('account', r.accountMask),
                if (r.transferHint) kv('internal_transfer', 'likely'.tr),
              ]),
            );
          }),
          Obx(() => controller.diagnostics.isEmpty
              ? const SizedBox.shrink()
              : ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('diagnostics'.tr),
                  children: [
                    for (final d in controller.diagnostics)
                      ListTile(
                        dense: true,
                        leading: Icon(d.parsed ? Icons.check : Icons.close,
                            color: d.parsed ? AppColors.credit : AppColors.debit),
                        title: Text(d.template.id),
                        subtitle: Text(d.parsed ? 'diag_parsed'.tr : 'diag_gate_only'.tr),
                      ),
                  ],
                )),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: controller.import,
            icon: const Icon(Icons.download_done),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            label: Text('import_txn'.tr),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: controller.createTemplate,
            icon: const Icon(Icons.rule),
            label: Text('create_template_from'.tr),
          ),
        ]),
      );
}
