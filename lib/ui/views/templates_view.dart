import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/templates_controller.dart';
import '../../app/models/sms_template.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/common.dart';

class TemplatesView extends GetView<TemplatesController> {
  const TemplatesView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('templates'.tr),
          actions: [
            IconButton(tooltip: 'reparse'.tr, icon: const Icon(Icons.replay), onPressed: controller.reparse),
            Obx(() => IconButton(
                  tooltip: 'check_template_updates'.tr,
                  icon: controller.service.checking.value
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.cloud_sync_outlined),
                  onPressed: controller.service.checking.value ? null : controller.checkUpdates,
                )),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: controller.create,
          icon: const Icon(Icons.add),
          label: Text('new_template'.tr),
        ),
        bottomNavigationBar: const AdBanner(),
        body: Obx(() {
          controller.service.toggles.length;
          controller.service.revision.value;
          final groups = controller.grouped;
          final conflicts = controller.service.conflicts;
          final last = controller.service.lastResult.value;
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
            if (last != null && last.issues.isNotEmpty)
              Card(
                color: AppColors.warning.withValues(alpha: 0.12),
                child: ExpansionTile(
                  leading: const Icon(Icons.warning_amber),
                  title: Text('remote_issues'.trParams({'n': '${last.issues.length}'})),
                  children: [
                    for (final i in last.issues)
                      ListTile(dense: true, title: Text(i.toString())),
                  ],
                ),
              ),
            for (final c in conflicts)
              Card(
                color: Theme.of(context).colorScheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('conflict_title'.trParams({'id': c.upstream.id, 'v': '${c.upstream.version}'}),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('conflict_hint'.tr),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: () => controller.keepMine(c), child: Text('keep_mine'.tr)),
                      FilledButton.tonal(onPressed: () => controller.useUpdated(c), child: Text('use_updated'.tr)),
                    ]),
                  ]),
                ),
              ),
            for (final e in groups.entries) ...[
              SectionHeader(e.key),
              Card(
                child: Column(children: [
                  for (final t in e.value)
                    ListTile(
                      title: Text(t.id, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
                      subtitle: Text([
                        t.language.toUpperCase(),
                        'kind_${t.kind.name}'.tr,
                        'origin_${t.origin.name}'.tr,
                        'v${t.version}',
                        if (t.senders.isNotEmpty) t.senders.join(', '),
                      ].join(' · ')),
                      onTap: () => controller.customize(t),
                      onLongPress: t.origin == TemplateOrigin.user ? () => controller.deleteUser(t) : null,
                      trailing: Switch(
                        value: controller.isEnabled(t),
                        onChanged: (v) => controller.toggle(t, v),
                      ),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: 8),
            Text('templates_footer'.tr, style: Theme.of(context).textTheme.bodySmall),
          ]);
        }),
      );
}
