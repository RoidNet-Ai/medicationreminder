import 'package:material_ui/material_ui.dart';

import '../../spec.dart';

/// The one theme every app in the fleet builds from.
///
/// No style here is a bare `TextStyle(...)`: a style built from nothing has no
/// font family and no fallback chain, so a device whose default font cannot
/// draw Arabic shows empty boxes where the labels should be. Each style is
/// derived from the base text theme, which keeps the platform's own family and
/// adds named Arabic families to the fallback chain.
ThemeData buildTheme(AppSpec spec) {
  final scheme = ColorScheme.fromSeed(
    seedColor: spec.seedColor,
    brightness: Brightness.light,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = base.textTheme
      .copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      )
      .apply(fontFamilyFallback: const ['Noto Sans Arabic', 'Noto Naskh Arabic']);

  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xFFF7F8FA),
    textTheme: text,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        // Derived, not built: the button label keeps the same family and the
        // same Arabic fallback as the rest of the screen.
        textStyle: text.labelLarge?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.all(
        text.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
