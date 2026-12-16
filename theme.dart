import 'package:flutter/material.dart';

/// سیستم طراحی FlashMind — «Midnight Aurora»
class AppColors {
  // پس‌زمینه‌ها
  static const bg = Color(0xFF080A12);
  static const bgDeep = Color(0xFF05060C);
  static const surface = Color(0xFF12151F);
  static const surface2 = Color(0xFF1A1E2B);
  static const surface3 = Color(0xFF232838);

  // رنگ‌های برند
  static const primary = Color(0xFF8B7CFF); // بنفش نیلی
  static const primary2 = Color(0xFF5CC8FF); // آبی یخی
  static const accent = Color(0xFFFF7AC6); // صورتی
  static const amber = Color(0xFFFFC857);

  // معنایی
  static const good = Color(0xFF3DDC97);
  static const bad = Color(0xFFFF5E7A);
  static const muted = Color(0xFF8E96AB);
  static const text = Color(0xFFF2F4FA);

  static const border = Color(0x1AFFFFFF);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B7CFF), Color(0xFF5CC8FF)],
  );
  static const warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7AC6), Color(0xFF8B7CFF)],
  );
  static const goodGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3DDC97), Color(0xFF5CC8FF)],
  );
  static const badGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF5E7A), Color(0xFFFFA06B)],
  );

  /// پالت گرادیانی برای درس‌ها (بر اساس شناسه، ثابت و زیبا)
  static const List<List<Color>> lessonPalettes = [
    [Color(0xFF8B7CFF), Color(0xFF5CC8FF)],
    [Color(0xFFFF7AC6), Color(0xFF8B7CFF)],
    [Color(0xFF3DDC97), Color(0xFF5CC8FF)],
    [Color(0xFFFFC857), Color(0xFFFF7AC6)],
    [Color(0xFF5CC8FF), Color(0xFF3DDC97)],
    [Color(0xFFFF8A5C), Color(0xFFFF5E7A)],
    [Color(0xFFB57CFF), Color(0xFFFF7AC6)],
    [Color(0xFF4DD4C0), Color(0xFF8B7CFF)],
  ];

  static List<Color> paletteFor(int id) =>
      lessonPalettes[id.abs() % lessonPalettes.length];

  /// رنگ هر جعبهٔ لایتنر (از سرد به گرم → سبز)
  static const List<Color> boxColors = [
    Color(0xFFFF5E7A),
    Color(0xFFFF8A5C),
    Color(0xFFFFC857),
    Color(0xFF5CC8FF),
    Color(0xFF8B7CFF),
    Color(0xFF3DDC97),
  ];
}

/// رنگ‌های شعلهٔ استریک
class FlameColors {
  // [بیرونی بالا، بیرونی پایین، درونی، هستهٔ روشن، درخشش]
  static const List<List<Color>> tiers = [
    [Color(0xFFFF9A3C), Color(0xFFFF5A2A), Color(0xFFFFD166), Color(0xFFFFF3C4), Color(0xFFFF8A3D)],
    [Color(0xFFFF7A2F), Color(0xFFFF3D4A), Color(0xFFFFC24D), Color(0xFFFFF0B8), Color(0xFFFF5A3D)],
    [Color(0xFF5CC8FF), Color(0xFF8B7CFF), Color(0xFFB9F0FF), Color(0xFFFFFFFF), Color(0xFF7C8BFF)],
  ];
}

/// گذار صفحه: سریع، سبک و بدون سایه‌ی شفاف‌روی‌هم
class SnappyTransitions extends PageTransitionsBuilder {
  const SnappyTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: animation,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      ),
      builder: (_, c) {
        // پس‌زمینه تا پایان گذار مات است تا صفحهٔ قبلی از پشت دیده نشود.
        final v = animation.value;
        final a = v < 0.85 ? 1.0 : (1 - (v - 0.85) / 0.15).clamp(0.0, 1.0);
        return ColoredBox(color: AppColors.bg.withOpacity(a), child: c);
      },
    );
  }
}

class AppRadius {
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double xl = 32;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    surface: AppColors.surface,
    primary: AppColors.primary,
    secondary: AppColors.primary2,
    tertiary: AppColors.accent,
    error: AppColors.bad,
    onSurface: AppColors.text,
  );

  const family = 'Vazirmatn';
  const fallback = ['Vazirmatn', 'Vazir', 'IRANSans', 'Samim', 'Roboto'];
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final textTheme = base.textTheme
      .apply(
        fontFamily: family,
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
        fontFamilyFallback: fallback,
      )
      .copyWith(
        titleLarge: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.2),
        titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        bodyMedium: const TextStyle(fontSize: 14, height: 1.6),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: family,
    textTheme: textTheme,
    fontFamilyFallback: fallback,
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: InkRipple.splashFactory,
    dividerColor: AppColors.border,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: SnappyTransitions(),
      TargetPlatform.iOS: SnappyTransitions(),
    }),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surface3,
      contentTextStyle: const TextStyle(color: AppColors.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.surface3),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
    ),
  );
}
