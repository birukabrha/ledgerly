import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppColors {
  static const seed = Color(0xFF0F766E); // teal
  static const debit = Color(0xFFD9485F);
  static const credit = Color(0xFF16A34A);
  static const transfer = Color(0xFF64748B);
  static const warning = Color(0xFFF59E0B);
}

class AppTheme {
  static ThemeData _base(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.seed, brightness: b);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Ge'ez script falls back to Noto Sans Ethiopic (Android) / Kefa (iOS).
      fontFamilyFallback: const ['Noto Sans Ethiopic', 'Kefa', 'Abyssinica SIL'],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }

  static final light = _base(Brightness.light);
  static final dark = _base(Brightness.dark);
}

class Fmt {
  static final _money = NumberFormat('#,##0.00');
  static final _compact = NumberFormat.compact();

  static String money(num v, [String currency = 'ETB']) =>
      '$currency ${_money.format(v)}';

  static String signed(num v, bool debit, [String currency = 'ETB']) =>
      '${debit ? '−' : '+'}${money(v, currency)}';

  static String compact(num v) => _compact.format(v);

  static String date(DateTime d) => DateFormat('d MMM yyyy').format(d);

  static String dateTime(DateTime d) => DateFormat('d MMM, HH:mm').format(d);

  static String day(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(d);
  }
}
