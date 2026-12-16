import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/settings_controller.dart';
import '../../app/data/app_config.dart';
import '../../app/data/defaults.dart';
import '../../app/routes/app_routes.dart';
import '../../app/services/review_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final review = Get.find<ReviewService>();
    return Scaffold(
      appBar: AppBar(title: Text('settings'.tr)),
      body: Obx(() => ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
            SectionHeader('sms_ingestion'.tr),
            Card(
              child: Column(children: [
                ListTile(
                  leading: Icon(controller.isAndroid ? Icons.sms : Icons.ios_share),
                  title: Text(controller.isAndroid ? 'sms_access'.tr : 'ios_import'.tr),
                  subtitle: Text(controller.isAndroid
                      ? 'sms_state_${controller.sms.permission.value.name}'.tr
                      : 'ios_import_hint'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.smsSource),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text('senders'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.senders),
                ),
                ListTile(
                  leading: const Icon(Icons.rule),
                  title: Text('templates'.tr),
                  subtitle: Text('${controller.templates.templates.length} · '
                      '${'manifest'.tr} v${controller.templates.remoteManifestVersion.value}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.templates),
                ),
                ListTile(
                  leading: controller.templates.checking.value
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.cloud_sync_outlined),
                  title: Text('check_template_updates'.tr),
                  subtitle: Text(controller.templates.lastCheck.value == null
                      ? 'never_checked'.tr
                      : '${'last_checked'.tr} ${Fmt.dateTime(controller.templates.lastCheck.value!)}'),
                  onTap: controller.templates.checking.value ? null : controller.checkTemplates,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.autorenew),
                  title: Text('auto_template_refresh'.tr),
                  value: controller.settings.autoRefreshTemplates.value,
                  onChanged: (v) => controller.settings.autoRefreshTemplates.value = v,
                ),
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: Text('simulator'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.simulator),
                ),
                ListTile(
                  leading: Badge(
                    isLabelVisible: review.items.isNotEmpty,
                    label: Text('${review.items.length}'),
                    child: const Icon(Icons.mark_email_unread_outlined),
                  ),
                  title: Text('needs_review'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.review),
                ),
              ]),
            ),
            SectionHeader('money'.tr),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text('categories'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.categories),
                ),
                ListTile(
                  leading: const Icon(Icons.savings_outlined),
                  title: Text('budgets'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.budgets),
                ),
                ListTile(
                  leading: const Icon(Icons.currency_exchange),
                  title: Text('display_currency'.tr),
                  trailing: DropdownButton<String>(
                    value: controller.settings.displayCurrency.value,
                    underline: const SizedBox.shrink(),
                    items: kCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => controller.setCurrency(v ?? 'ETB'),
                  ),
                ),
              ]),
            ),
            SectionHeader('appearance'.tr),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.translate),
                  title: Text('language'.tr),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('EN')),
                      ButtonSegment(value: 'am', label: Text('አማ')),
                    ],
                    selected: {controller.settings.language.value},
                    onSelectionChanged: (s) => controller.setLanguage(s.first),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: Text('theme'.tr),
                  trailing: DropdownButton<ThemeMode>(
                    value: controller.settings.themeMode.value,
                    underline: const SizedBox.shrink(),
                    items: ThemeMode.values
                        .map((m) => DropdownMenuItem(value: m, child: Text('theme_${m.name}'.tr)))
                        .toList(),
                    onChanged: (m) => controller.setTheme(m ?? ThemeMode.system),
                  ),
                ),
              ]),
            ),
            SectionHeader('privacy'.tr),
            Card(
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text('app_lock'.tr),
                  subtitle: Text(controller.lock.enabled.value ? 'on'.tr : 'off'.tr),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Get.toNamed(Routes.security),
                ),
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: Text('export_csv'.tr),
                  onTap: controller.exportCsv,
                ),
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: Text('backup_json'.tr),
                  onTap: controller.exportJson,
                ),
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: Text('restore'.tr),
                  onTap: controller.restore,
                ),
                if (controller.ads.privacyOptionsRequired.value)
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text('ad_privacy'.tr),
                    onTap: controller.ads.showPrivacyOptions,
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text('Ledgerly v${AppConfig.appVersion} · ${'offline_first'.tr}',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ])),
    );
  }
}
