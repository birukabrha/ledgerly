import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'storage_service.dart';

/// How far back the Android inbox import reads SMS. Balances are seeded from
/// each bank's latest SMS regardless (see AndroidSmsService.syncInbox).
enum HistoryRange {
  today,
  month,
  threeMonths,

  /// A user-picked start date (e.g. their salary day), capped like the rest.
  custom;

  /// The furthest back any import may read.
  static const maxLookback = Duration(days: 90);

  String get labelKey => switch (this) {
        HistoryRange.today => 'range_today',
        HistoryRange.month => 'range_month',
        HistoryRange.threeMonths => 'range_3months',
        HistoryRange.custom => 'range_custom',
      };

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Earliest day a custom date may be (also the date picker's first day).
  static DateTime earliest(DateTime now) => _day(now.subtract(maxLookback));

  /// Start of the import window. For [custom], [customFrom] is used from the
  /// start of that day, clamped to [earliest]..today; without one it falls
  /// back to the 3-month window.
  DateTime since(DateTime now, {DateTime? customFrom}) => switch (this) {
        HistoryRange.today => _day(now),
        HistoryRange.month => now.subtract(const Duration(days: 30)),
        HistoryRange.threeMonths => now.subtract(maxLookback),
        HistoryRange.custom => customFrom == null
            ? now.subtract(maxLookback)
            : _clampDay(_day(customFrom), earliest(now), _day(now)),
      };

  static DateTime _clampDay(DateTime d, DateTime lo, DateTime hi) =>
      d.isBefore(lo) ? lo : (d.isAfter(hi) ? hi : d);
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

  /// The picked day when [historyRange] is [HistoryRange.custom].
  final historyFrom = Rxn<DateTime>();

  /// Where the next full inbox import starts.
  DateTime historyStart([DateTime? now]) =>
      historyRange.value.since(now ?? DateTime.now(), customFrom: historyFrom.value);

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
    historyFrom.value = DateTime.tryParse((m['historyFrom'] as String?) ?? '');

    everAll([
      language,
      displayCurrency,
      themeMode,
      onboarded,
      autoRefreshTemplates,
      lastInboxSync,
      historyRange,
      historyFrom,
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
        'historyFrom': historyFrom.value?.toIso8601String(),
      });
}
