import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Brand + semantic colours for the "premium glass" look.
class AppColors {
  // Brand: indigo → violet → aqua.
  static const seed = Color(0xFF5B5FEF);
  static const indigo = Color(0xFF5B5FEF);
  static const violet = Color(0xFF8B5CF6);
  static const aqua = Color(0xFF22D3EE);
  static const blush = Color(0xFFFF8FB1);

  // Money semantics.
  static const debit = Color(0xFFF0506E);
  static const credit = Color(0xFF12B886);
  static const transfer = Color(0xFF8A94A6);
  static const warning = Color(0xFFF5A524);

  // Canvas.
  static const canvasLight = Color(0xFFF3F4FA);
  static const canvasDark = Color(0xFF080B16);

  /// Hero gradient used for the balance card, primary buttons and accents.
  static const heroGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF0EA5E9)],
    stops: [0, 0.55, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient soft(Color c) => LinearGradient(
        colors: [c, Color.lerp(c, Colors.white, 0.25)!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
}

/// Glass surface tokens, resolved per brightness.
class Glass {
  final Color fill;
  final Color fillStrong;
  final Color border;
  final Color highlight;
  final Color shadow;
  final Color divider;
  const Glass._(this.fill, this.fillStrong, this.border, this.highlight, this.shadow, this.divider);

  static const light = Glass._(
    Color(0xA6FFFFFF), // 65% white
    Color(0xE6FFFFFF),
    Color(0xCCFFFFFF),
    Color(0x99FFFFFF),
    Color(0x1A3B3F9E),
    Color(0x14000000),
  );
  static const dark = Glass._(
    Color(0x12FFFFFF), // 7% white
    Color(0x24FFFFFF),
    Color(0x1FFFFFFF),
    Color(0x14FFFFFF),
    Color(0x00000000),
    Color(0x14FFFFFF),
  );

  static Glass of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

class AppTheme {
  static const font = 'Manrope';
  static const radius = 22.0;

  static ThemeData _base(Brightness b) {
    final dark = b == Brightness.dark;
    final glass = dark ? Glass.dark : Glass.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: b,
      primary: dark ? const Color(0xFF8B8DFF) : AppColors.indigo,
      secondary: dark ? const Color(0xFF67E8F9) : const Color(0xFF0891B2),
      tertiary: AppColors.violet,
      error: AppColors.debit,
      surface: dark ? AppColors.canvasDark : AppColors.canvasLight,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: font,
      // Ge'ez script falls back to Noto Sans Ethiopic (Android) / Kefa (iOS).
      fontFamilyFallback: const ['Noto Sans Ethiopic', 'Kefa', 'Abyssinica SIL'],
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final textTheme = text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.4),
      bodySmall: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant, height: 1.35),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: glass.border),
    );
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(100));

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        systemOverlayStyle: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 24, fontFamily: font),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: glass.fill,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: shape,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(color: glass.divider, space: 1, thickness: 1),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        titleTextStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontFamily: font),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(fontFamily: font),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glass.fillStrong,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: glass.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: glass.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: scheme.primary, width: 1.6)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15, fontFamily: font),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: pill,
          side: BorderSide(color: glass.border),
          backgroundColor: glass.fill,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pill,
          textStyle: textTheme.labelLarge?.copyWith(fontFamily: font),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        shape: pill,
        extendedTextStyle: textTheme.labelLarge?.copyWith(fontFamily: font, fontSize: 15),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: glass.fill,
        selectedColor: scheme.primary.withValues(alpha: dark ? 0.32 : 0.14),
        side: BorderSide(color: glass.border),
        shape: pill,
        labelStyle: textTheme.labelLarge?.copyWith(fontFamily: font),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(pill),
          side: WidgetStatePropertyAll(BorderSide(color: glass.border)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
              ? scheme.primary.withValues(alpha: dark ? 0.35 : 0.14)
              : glass.fill),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge?.copyWith(fontFamily: font)),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : scheme.outline),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? scheme.primary : glass.fillStrong),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: glass.fillStrong,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: true,
        backgroundColor: dark ? const Color(0xF2121626) : const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: 0.35),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xF2141829) : const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontFamily: font),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? const Color(0xF2161A2C) : const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: textTheme.bodyMedium?.copyWith(fontFamily: font, fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: AppColors.debit),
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
