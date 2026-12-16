enum Period { today, week, month, year }

class DateRange {
  final DateTime start;
  final DateTime end; // exclusive
  const DateRange(this.start, this.end);
  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);
}

extension PeriodRange on Period {
  DateRange range([DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    switch (this) {
      case Period.today:
        return DateRange(today, today.add(const Duration(days: 1)));
      case Period.week:
        final start = today.subtract(Duration(days: today.weekday - 1));
        return DateRange(start, start.add(const Duration(days: 7)));
      case Period.month:
        return DateRange(
            DateTime(n.year, n.month), DateTime(n.year, n.month + 1));
      case Period.year:
        return DateRange(DateTime(n.year), DateTime(n.year + 1));
    }
  }

  String get labelKey => 'period_$name';
}
