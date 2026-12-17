import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/services/settings_service.dart';
import '../../app/theme/app_theme.dart';
import 'common.dart';

/// "How far back should we read your SMS?": Today / 1 month / 3 months /
/// Pick date, plus the resulting start date. Used by onboarding and the SMS
/// source screen. A picked date (e.g. salary day) is capped at
/// [HistoryRange.maxLookback] by both the picker and the importer.
class HistoryRangePicker extends StatelessWidget {
  const HistoryRangePicker({super.key});

  SettingsService get _settings => Get.find();

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final first = HistoryRange.earliest(now);
    final today = DateTime(now.year, now.month, now.day);
    final current = _settings.historyStart(now);
    final initial = current.isBefore(first) ? first : (current.isAfter(today) ? today : current);
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: first,
      lastDate: today,
      helpText: 'history_pick_title'.tr,
    );
    if (d == null) return; // cancelled: keep the previous choice
    _settings.historyFrom.value = d;
    _settings.historyRange.value = HistoryRange.custom;
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final range = _settings.historyRange.value;
        _settings.historyFrom.value; // rebuild when the picked day changes
        final start = _settings.historyStart();
        final custom = range == HistoryRange.custom;
        final t = Theme.of(context).textTheme;
        final primary = Theme.of(context).colorScheme.primary;
        final line = Row(children: [
          Icon(Icons.event_rounded, size: 16, color: custom ? primary : t.bodySmall?.color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'history_from'.trParams({'date': Fmt.date(start)}),
              style: t.bodySmall?.copyWith(
                color: custom ? primary : null,
                fontWeight: custom ? FontWeight.w700 : null,
              ),
            ),
          ),
          if (custom) Icon(Icons.edit_calendar_rounded, size: 16, color: primary),
        ]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          GlassSegmented<HistoryRange>(
            dense: true,
            values: HistoryRange.values,
            value: range,
            label: (r) => r.labelKey.tr,
            onChanged: (r) {
              if (r == HistoryRange.custom) {
                _pickDate(context);
              } else {
                _settings.historyRange.value = r;
              }
            },
          ),
          const SizedBox(height: 8),
          if (custom)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _pickDate(context),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: line),
            )
          else
            Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: line),
        ]);
      });
}
