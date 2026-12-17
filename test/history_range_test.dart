import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/app/services/settings_service.dart';

void main() {
  final now = DateTime(2026, 12, 17, 15, 30);

  group('HistoryRange.since', () {
    test('presets', () {
      expect(HistoryRange.today.since(now), DateTime(2026, 12, 17));
      expect(HistoryRange.month.since(now), now.subtract(const Duration(days: 30)));
      expect(HistoryRange.threeMonths.since(now), now.subtract(const Duration(days: 90)));
    });

    test('custom date starts at the beginning of that day (e.g. salary day)', () {
      expect(HistoryRange.custom.since(now, customFrom: DateTime(2026, 11, 25, 18, 45)),
          DateTime(2026, 11, 25));
    });

    test('custom date is capped at 3 months back', () {
      expect(HistoryRange.earliest(now), DateTime(2026, 9, 18));
      expect(HistoryRange.custom.since(now, customFrom: DateTime(2026, 1, 1)), DateTime(2026, 9, 18));
      // The earliest pickable day itself is allowed.
      expect(HistoryRange.custom.since(now, customFrom: DateTime(2026, 9, 18)), DateTime(2026, 9, 18));
    });

    test('a stored custom date that has aged past the cap is clamped later on', () {
      final picked = DateTime(2026, 11, 25);
      final threeMonthsLater = DateTime(2027, 3, 10, 9);
      expect(HistoryRange.custom.since(threeMonthsLater, customFrom: picked),
          HistoryRange.earliest(threeMonthsLater));
    });

    test('future custom date is clamped to today; missing date falls back to 3 months', () {
      expect(HistoryRange.custom.since(now, customFrom: DateTime(2027, 1, 5)), DateTime(2026, 12, 17));
      expect(HistoryRange.custom.since(now), now.subtract(const Duration(days: 90)));
    });
  });
}
