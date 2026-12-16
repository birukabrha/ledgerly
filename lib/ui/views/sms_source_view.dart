import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/services/android_sms_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';

/// Platform-aware ingestion settings. Android: permission + inbox sync.
/// iOS: how to feed bank SMS in via Share Sheet / Shortcuts / paste.
class SmsSourceView extends GetView<AndroidSmsService> {
  const SmsSourceView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(Platform.isAndroid ? 'sms_access'.tr : 'ios_import'.tr)),
        body: Platform.isAndroid ? _android(context) : _ios(context),
      );

  Widget _android(BuildContext context) => Obx(() {
        final state = controller.permission.value;
        final sync = controller.lastSync.value;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: Icon(state == SmsPermissionState.granted ? Icons.check_circle : Icons.sms_failed_outlined,
                  color: state == SmsPermissionState.granted ? AppColors.credit : AppColors.warning),
              title: Text('sms_state_${state.name}'.tr),
              subtitle: Text('sms_why'.tr),
            ),
          ),
          const SizedBox(height: 12),
          if (state == SmsPermissionState.denied)
            FilledButton(onPressed: controller.requestPermission, child: Text('grant_sms'.tr)),
          if (state == SmsPermissionState.permanentlyDenied)
            FilledButton(onPressed: controller.openSystemSettings, child: Text('open_settings'.tr)),
          if (state == SmsPermissionState.granted) ...[
            FilledButton.icon(
              onPressed: controller.syncing.value ? null : () => controller.syncInbox(),
              icon: controller.syncing.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync),
              label: Text('sync_inbox'.tr),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: controller.syncing.value ? null : () => controller.syncInbox(full: true),
              child: Text('rescan_90'.tr),
            ),
          ],
          if (sync != null) ...[
            const SizedBox(height: 12),
            Text('sync_result'.trParams({
              'scanned': '${sync.scanned}',
              'added': '${sync.added}',
              'review': '${sync.review}',
              'dup': '${sync.duplicates}',
            })),
          ],
          SectionHeader('privacy'.tr),
          Text('sms_privacy'.tr, style: Theme.of(context).textTheme.bodySmall),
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
