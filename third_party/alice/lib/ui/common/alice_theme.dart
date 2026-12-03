import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// All definitions for theming Alice.
class AliceTheme {
  static const Color red = Color(0xffff3f34);
  static const Color lightRed = Color(0xffff5e57);
  static const Color green = Color(0xff05c46b);
  static const Color grey = Color(0xff808e9b);
  static const Color orange = Color(0xffffa801);
  static const Color white = Color(0xffffffff);

  /// Current theme mode selected for Alice. Defaults to the system setting.
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  /// Resolves the effective [Brightness] for the given [mode].
  ///
  /// When [mode] is omitted the current [themeMode] value is used. A
  /// [ThemeMode.system] value is resolved using the reactive platform
  /// brightness from [MediaQuery].
  static Brightness resolveBrightness(BuildContext context, [ThemeMode? mode]) {
    switch (mode ?? themeMode.value) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return MediaQuery.platformBrightnessOf(context);
    }
  }

  /// Toggles Alice between light and dark mode based on the effective
  /// brightness for the current [context].
  static void toggleThemeMode(BuildContext context) {
    final brightness = resolveBrightness(context);
    themeMode.value =
        brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
  }

  /// Returns general theme data.
  ///
  /// When [brightness] is omitted the platform brightness is used to keep
  /// backward compatibility with callers that don't have a [BuildContext].
  static ThemeData getTheme({Brightness? brightness}) {
    final resolvedBrightness =
        brightness ?? (_isDarkMode ? Brightness.dark : Brightness.light);
    final colorScheme = _getColorScheme(resolvedBrightness);
    return ThemeData(
      useMaterial3: true,
      brightness: resolvedBrightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      cardColor: colorScheme.surfaceContainerLow,
      dividerColor: colorScheme.outlineVariant,
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        contentTextStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 14,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: colorScheme.primary),
        ),
      ),
      buttonTheme: const ButtonThemeData(
        buttonColor: lightRed,
        textTheme: ButtonTextTheme.primary,
      ),
    );
  }

  /// Checks whether is dark mode enabled.
  static bool get _isDarkMode =>
      SchedulerBinding.instance.platformDispatcher.platformBrightness ==
      Brightness.dark;

  /// Returns color scheme based on [brightness].
  static ColorScheme _getColorScheme(Brightness brightness) =>
      brightness == Brightness.dark
          ? const ColorScheme.dark(primary: AliceTheme.lightRed)
          : const ColorScheme.light(primary: AliceTheme.lightRed);

  /// Return log text color based on diagnostic [level].
  static Color getLogTextColor(BuildContext context, DiagnosticLevel level) =>
      switch (level) {
        DiagnosticLevel.hidden => Colors.grey,
        DiagnosticLevel.fine => Colors.grey,
        DiagnosticLevel.debug => Theme.of(context).colorScheme.onSurface,
        DiagnosticLevel.info => Theme.of(context).colorScheme.onSurface,
        DiagnosticLevel.warning => Colors.orange,
        DiagnosticLevel.hint => Colors.grey,
        DiagnosticLevel.summary => Theme.of(context).colorScheme.onSurface,
        DiagnosticLevel.error => Theme.of(context).colorScheme.error,
        DiagnosticLevel.off => Colors.purple,
      };
}
