import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'storage_service.dart';

/// How far back the Android inbox import reads SMS. Balances are seeded from
/// each bank's latest SMS regardless (see AndroidSmsService.syncInbox).
enum HistoryRange {
  today,
  month,
  threeMonths;

  String get labelKey => switch (this) {
        HistoryRange.today => 'range_today',
        HistoryRange.month => 'range_month',
        HistoryRange.threeMonths => 'range_3months',
      };

  /// Start of the import window.
  DateTime since(DateTime now) => switch (this) {
        HistoryRange.today => DateTime(now.year, now.month, now.day),
        HistoryRange.month => now.subtract(const Duration(days: 30)),
        HistoryRange.threeMonths => now.subtract(const Duration(days: 90)),
      };
}

/// UI / app preferences (language, currency, theme, onboarding, sync marks).
class SettingsService extends GetxService {
  final StorageService _storage = Get.find();

  final language = 'en'.obs;
  final displayCurrency = 'ETB'.obs;
  final themeMode = ThemeMode.system.obs;
  final onboarded = false.obs;
  final autoRefreshTemplates = true.obs;
  final lastInboxSync = Rxn<DateTime>();
  final historyRange = HistoryRange.threeMonths.obs;

  SettingsService init() {
    final m = _storage.readMap(StorageKeys.settings);
    language.value = (m['language'] as String?) ?? _deviceLanguage();
    displayCurrency.value = (m['currency'] as String?) ?? 'ETB';
    themeMode.value =
        ThemeMode.values.byName((m['theme'] as String?) ?? 'system');
    onboarded.value = (m['onboarded'] as bool?) ?? false;
    autoRefreshTemplates.value = (m['autoRefreshTemplates'] as bool?) ?? true;
    final s = m['lastInboxSync'] as String?;
    lastInboxSync.value = s == null ? null : DateTime.tryParse(s);
    historyRange.value = HistoryRange.values.asNameMap()[m['historyRange']] ?? HistoryRange.threeMonths;

    everAll([
      language,
      displayCurrency,
      themeMode,
      onboarded,
      autoRefreshTemplates,
      lastInboxSync,
      historyRange,
    ], (_) => _persist());
    return this;
  }

  String _deviceLanguage() =>
      Get.deviceLocale?.languageCode == 'am' ? 'am' : 'en';

  Locale get locale =>
      language.value == 'am' ? const Locale('am', 'ET') : const Locale('en', 'US');

  void setLanguage(String code) {
    language.value = code;
    Get.updateLocale(locale);
  }

  void setTheme(ThemeMode m) {
    themeMode.value = m;
    Get.changeThemeMode(m);
  }

  void _persist() => _storage.write(StorageKeys.settings, {
        'language': language.value,
        'currency': displayCurrency.value,
        'theme': themeMode.value.name,
        'onboarded': onboarded.value,
        'autoRefreshTemplates': autoRefreshTemplates.value,
        'lastInboxSync': lastInboxSync.value?.toIso8601String(),
        'historyRange': historyRange.value.name,
      });
}
