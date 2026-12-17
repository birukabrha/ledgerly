import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/controllers/settings_controller.dart';
import '../../app/data/app_config.dart';
import '../../app/data/defaults.dart';
import '../../app/routes/app_routes.dart';
import '../../app/services/review_service.dart';
import '../../app/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  static const _blue = Color(0xFF3B82F6);
  static const _teal = Color(0xFF0D9488);
  static const _cyan = Color(0xFF0891B2);
  static const _pink = Color(0xFFDB2777);
  static const _slate = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    final review = Get.find<ReviewService>();
    return GlassScaffold(
      appBar: AppBar(toolbarHeight: 64, title: Text('settings'.tr)),
      body: Obx(() {
        var i = 0;
        Widget section(String title, List<Widget> rows) => FadeSlideIn(
              index: i++,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionHeader(title),
                GlassGroup(children: rows),
              ]),
            );
        return ListView(padding: EdgeInsets.fromLTRB(16, 0, 16, navClearance(context)), children: [
          section('sms_ingestion'.tr, [
            GlassTile(
              icon: controller.isAndroid ? Icons.sms_rounded : Icons.ios_share_rounded,
              color: AppColors.indigo,
              title: controller.isAndroid ? 'sms_access'.tr : 'ios_import'.tr,
              subtitle: controller.isAndroid
                  ? 'sms_state_${controller.sms.permission.value.name}'.tr
                  : 'ios_import_hint'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.smsSource),
            ),
            GlassTile(
              icon: Icons.verified_user_rounded,
              color: AppColors.credit,
              title: 'senders'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.senders),
            ),
            GlassTile(
              icon: Icons.cloud_sync_rounded,
              color: _cyan,
              leading: controller.templates.checking.value
                  ? const SizedBox(
                      width: 36,
                      height: 36,
                      child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2.4)),
                    )
                  : null,
              title: 'check_template_updates'.tr,
              subtitle: '${'manifest'.tr} v${controller.templates.remoteManifestVersion.value} · '
                  '${controller.templates.lastCheck.value == null ? 'never_checked'.tr : '${'last_checked'.tr} ${Fmt.dateTime(controller.templates.lastCheck.value!)}'}',
              onTap: controller.templates.checking.value ? null : controller.checkTemplates,
            ),
            GlassTile(
              icon: Icons.autorenew_rounded,
              color: _blue,
              title: 'auto_template_refresh'.tr,
              trailing: Switch(
                value: controller.settings.autoRefreshTemplates.value,
                onChanged: (v) => controller.settings.autoRefreshTemplates.value = v,
              ),
              onTap: () => controller.settings.autoRefreshTemplates.value =
                  !controller.settings.autoRefreshTemplates.value,
            ),
            GlassTile(
              icon: Icons.science_rounded,
              color: _teal,
              title: 'simulator'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.simulator),
            ),
            GlassTile(
              icon: Icons.mark_email_unread_rounded,
              color: AppColors.warning,
              leading: Badge(
                isLabelVisible: review.items.isNotEmpty,
                label: Text('${review.items.length}'),
                child: const IconBubble(Icons.mark_email_unread_rounded, color: AppColors.warning, size: 36),
              ),
              title: 'needs_review'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.review),
            ),
          ]),
          section('money'.tr, [
            GlassTile(
              icon: Icons.category_rounded,
              color: _pink,
              title: 'categories'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.categories),
            ),
            GlassTile(
              icon: Icons.savings_rounded,
              color: AppColors.credit,
              title: 'budgets'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.budgets),
            ),
            GlassTile(
              icon: Icons.currency_exchange_rounded,
              color: AppColors.warning,
              title: 'display_currency'.tr,
              trailing: DropdownButton<String>(
                value: controller.settings.displayCurrency.value,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(16),
                items: kCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => controller.setCurrency(v ?? 'ETB'),
              ),
            ),
          ]),
          section('appearance'.tr, [
            GlassTile(
              icon: Icons.translate_rounded,
              color: _blue,
              title: 'language'.tr,
              trailing: SizedBox(
                width: 120,
                child: GlassSegmented<String>(
                  dense: true,
                  values: const ['en', 'am'],
                  value: controller.settings.language.value,
                  label: (v) => v == 'en' ? 'EN' : 'አማ',
                  onChanged: controller.setLanguage,
                ),
              ),
            ),
            GlassTile(
              icon: Icons.dark_mode_rounded,
              color: AppColors.violet,
              title: 'theme'.tr,
              trailing: DropdownButton<ThemeMode>(
                value: controller.settings.themeMode.value,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(16),
                items: ThemeMode.values
                    .map((m) => DropdownMenuItem(value: m, child: Text('theme_${m.name}'.tr)))
                    .toList(),
                onChanged: (m) => controller.setTheme(m ?? ThemeMode.system),
              ),
            ),
          ]),
          section('privacy'.tr, [
            GlassTile(
              icon: Icons.lock_rounded,
              color: AppColors.indigo,
              title: 'app_lock'.tr,
              subtitle: controller.lock.enabled.value ? 'on'.tr : 'off'.tr,
              chevron: true,
              onTap: () => Get.toNamed(Routes.security),
            ),
            GlassTile(
              icon: Icons.table_view_rounded,
              color: AppColors.credit,
              title: 'export_csv'.tr,
              onTap: controller.exportCsv,
            ),
            GlassTile(
              icon: Icons.backup_rounded,
              color: _cyan,
              title: 'backup_json'.tr,
              onTap: controller.exportJson,
            ),
            GlassTile(
              icon: Icons.restore_rounded,
              color: AppColors.warning,
              title: 'restore'.tr,
              onTap: controller.restore,
            ),
            if (controller.ads.privacyOptionsRequired.value)
              GlassTile(
                icon: Icons.privacy_tip_rounded,
                color: _slate,
                title: 'ad_privacy'.tr,
                onTap: controller.ads.showPrivacyOptions,
              ),
          ]),
          const SizedBox(height: 24),
          Center(
            child: Column(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 8),
              Text('${'app_name'.tr} v${AppConfig.appVersion}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
              Text('offline_first'.tr, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]);
      }),
    );
  }
}
