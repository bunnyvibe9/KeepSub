import 'package:flutter/material.dart';

/// Catalog Admin tokens mapped to Material roles so every screen shares them.
abstract final class AppColors {
  static ColorScheme scheme(Brightness brightness, {bool nord = false}) {
    final dark = brightness == Brightness.dark;
    Color token(int rainLight, int rainDark, int nordLight, int nordDark) =>
        Color(
          nord ? (dark ? nordDark : nordLight) : (dark ? rainDark : rainLight),
        );
    final accent = token(0xFF159BB5, 0xFF4EC4DC, 0xFF5E81AC, 0xFF88C0D0);
    final onAccent = nord && !dark ? Colors.white : const Color(0xFF061B22);
    final text = token(0xFF1A2A34, 0xFFEDF5FA, 0xFF2E3440, 0xFFECEFF4);
    final success = token(0xFF168D62, 0xFF3FD49B, 0xFF5D7E3F, 0xFFA3BE8C);
    return ColorScheme(
      brightness: brightness,
      // Nord Light's accent needs the strong variant for white button text.
      primary: nord && !dark ? pressed(brightness, nord: true) : accent,
      onPrimary: onAccent,
      primaryContainer: token(0xFFD6EEF3, 0xFF12323C, 0xFFDCE5F2, 0xFF425463),
      onPrimaryContainer: text,
      secondary: nord && !dark ? pressed(brightness, nord: true) : accent,
      onSecondary: onAccent,
      tertiary: success,
      onTertiary: const Color(0xFF08232B),
      tertiaryContainer: success.withValues(alpha: .16),
      onTertiaryContainer: success,
      error: token(0xFFCC4655, 0xFFEC6F79, 0xFFBF616A, 0xFFBF616A),
      onError: dark ? const Color(0xFF08232B) : Colors.white,
      surface: token(0xFFFFFFFF, 0xFF111B25, 0xFFF8FAFC, 0xFF3B4252),
      onSurface: text,
      surfaceContainerLowest: token(
        0xFFFFFFFF,
        0xFF0A141C,
        0xFFF8FAFC,
        0xFF343B48,
      ),
      surfaceContainerLow: token(
        0xFFF6FBFD,
        0xFF0E1720,
        0xFFF2F5F8,
        0xFF343B47,
      ),
      surfaceContainer: background(brightness, nord: nord),
      surfaceContainerHigh: token(
        0xFFE8F3F7,
        0xFF162430,
        0xFFE5EAF1,
        0xFF465164,
      ),
      surfaceContainerHighest: token(
        0xFFE7EEF2,
        0xFF223247,
        0xFFE7EBF2,
        0xFF4B586E,
      ),
      onSurfaceVariant: token(0xFF4E6573, 0xFFA8BAC7, 0xFF4C566A, 0xFFD8DEE9),
      outline: token(0xFFCBD9E0, 0xFF223240, 0xFFCBD3DF, 0xFF4C566A),
      outlineVariant: token(0xFFDCE7EB, 0xFF1A2833, 0xFFDCE2EA, 0xFF424B5D),
      inverseSurface: text,
      onInverseSurface: token(0xFFFFFFFF, 0xFF111B25, 0xFFF8FAFC, 0xFF3B4252),
      surfaceTint: Colors.transparent,
    );
  }

  static Color background(Brightness brightness, {bool nord = false}) => Color(
    nord
        ? (brightness == Brightness.dark ? 0xFF2E3440 : 0xFFECEFF4)
        : (brightness == Brightness.dark ? 0xFF0B1218 : 0xFFEAF4F8),
  );

  static Color sidebar(Brightness brightness, {bool nord = false}) => Color(
    nord
        ? (brightness == Brightness.dark ? 0xFF2B313C : 0xFFE2E8F0)
        : (brightness == Brightness.dark ? 0xFF091016 : 0xFFDCEAF0),
  );

  static Color pressed(Brightness brightness, {bool nord = false}) => Color(
    nord
        ? (brightness == Brightness.dark ? 0xFF81B6C5 : 0xFF50749F)
        : (brightness == Brightness.dark ? 0xFF3AB8D1 : 0xFF0E8FA9),
  );
}
