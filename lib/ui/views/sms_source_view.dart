import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/services/android_sms_service.dart';
import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

/// Platform-aware ingestion settings. Android: permission + inbox sync.
/// iOS: how to feed bank SMS in via Share Sheet / Shortcuts / paste.
class SmsSourceView extends GetView<AndroidSmsService> {
  const SmsSourceView({super.key});

  @override
  Widget build(BuildContext context) => GlassScaffold(
        appBar: AppBar(title: Text(Platform.isAndroid ? 'sms_access'.tr : 'ios_import'.tr)),
        body: Platform.isAndroid ? _android(context) : _ios(context),
      );

  Widget _android(BuildContext context) => Obx(() {
        final settings = Get.find<SettingsService>();
        final state = controller.permission.value;
        final sync = controller.lastSync.value;
        final syncing = controller.syncing.value;
        final granted = state == SmsPermissionState.granted;
        final t = Theme.of(context).textTheme;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          GlassCard(
            tint: granted ? AppColors.credit : AppColors.warning,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBubble(granted ? Icons.check_circle_rounded : Icons.sms_failed_rounded,
                  color: granted ? AppColors.credit : AppColors.warning, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('sms_state_${state.name}'.tr, style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text('sms_why'.tr, style: t.bodySmall),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          if (state == SmsPermissionState.denied)
            GradientButton(label: 'grant_sms'.tr, icon: Icons.sms_rounded, onPressed: controller.requestPermission),
          if (state == SmsPermissionState.permanentlyDenied)
            GradientButton(
                label: 'open_settings'.tr, icon: Icons.settings_rounded, onPressed: controller.openSystemSettings),
          if (granted) ...[
            GradientButton(
              label: 'sync_inbox'.tr,
              icon: Icons.sync_rounded,
              onPressed: syncing ? null : () => controller.syncInbox(),
            ),
            if (syncing) ...[
              const SizedBox(height: 12),
              GlassCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    'importing_progress'.trParams({
                      'done': '${controller.progressDone.value}',
                      'total': '${controller.progressTotal.value}',
                    }),
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  controller.progressTotal.value == 0
                      ? const LinearProgressIndicator(
                          minHeight: 8, borderRadius: BorderRadius.all(Radius.circular(8)))
                      : GlowBar(
                          value: controller.progressDone.value / controller.progressTotal.value,
                          color: AppColors.indigo,
                          height: 8),
                ]),
              ),
            ],
            SectionHeader('history_title'.tr),
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                GlassSegmented<HistoryRange>(
                  dense: true,
                  values: HistoryRange.values,
                  value: settings.historyRange.value,
                  label: (r) => r.labelKey.tr,
                  onChanged: (r) => settings.historyRange.value = r,
                ),
                const SizedBox(height: 10),
                Text('reimport_hint'.tr, style: t.bodySmall),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: syncing ? null : () => controller.syncInbox(full: true),
                  icon: const Icon(Icons.history_rounded),
                  label: Text('reimport'.tr),
                ),
              ]),
            ),
          ],
          if (sync != null && !syncing) ...[
            const SizedBox(height: 12),
            Text(
              'sync_result'.trParams({
                'scanned': '${sync.scanned}',
                'added': '${sync.added}',
                'review': '${sync.review}',
                'dup': '${sync.duplicates}',
              }),
              style: t.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          SectionHeader('privacy'.tr),
          GlassCard(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const IconBubble(Icons.shield_rounded, color: AppColors.credit, size: 34),
              const SizedBox(width: 12),
              Expanded(child: Text('sms_privacy'.tr, style: t.bodySmall)),
            ]),
          ),
        ]);
      });

  Widget _ios(BuildContext context) {
    Widget step(IconData i, String t, String s) => Card(
          child: ListTile(leading: Icon(i), title: Text(t.tr), subtitle: Text(s.tr)),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('ios_intro'.tr),
      const SizedBox(height: 12),
      step(Icons.ios_share, 'ios_share_title', 'ios_share_steps'),
      const SizedBox(height: 8),
      step(Icons.bolt, 'ios_shortcut_title', 'ios_shortcut_steps'),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SelectableText('ledgerly://import?sender=CBE&text=[Message]',
              style: const TextStyle(fontFamily: 'monospace')),
        ),
      ),
      const SizedBox(height: 8),
      step(Icons.content_paste, 'ios_paste_title', 'ios_paste_steps'),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => Get.toNamed(Routes.simulator),
        icon: const Icon(Icons.content_paste_go),
        label: Text('paste_sms'.tr),
      ),
    ]);
  }
}
