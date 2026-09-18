import 'package:flutter/material.dart';

abstract final class AppColors {
  static ColorScheme scheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: Color(dark ? 0xFF238636 : 0xFF1F883D),
      onPrimary: Colors.white,
      secondary: Color(dark ? 0xFF58A6FF : 0xFF0969DA),
      onSecondary: Color(dark ? 0xFF0D1117 : 0xFFFFFFFF),
      error: Color(dark ? 0xFFF85149 : 0xFFCF222E),
      onError: Color(dark ? 0xFF0D1117 : 0xFFFFFFFF),
      surface: Color(dark ? 0xFF0D1117 : 0xFFFFFFFF),
      onSurface: Color(dark ? 0xFFF0F6FC : 0xFF1F2328),
      surfaceContainerLow: Color(dark ? 0xFF161B22 : 0xFFF6F8FA),
      surfaceContainerHigh: Color(dark ? 0xFF21262D : 0xFFFFFFFF),
      onSurfaceVariant: Color(dark ? 0xFF8B949E : 0xFF656D76),
      outline: Color(dark ? 0xFF30363D : 0xFFD0D7DE),
      outlineVariant: Color(dark ? 0xFF30363D : 0xFFD0D7DE),
      surfaceTint: Colors.transparent,
    );
  }

  static Color pressed(Brightness brightness) =>
      Color(brightness == Brightness.dark ? 0xFF2EA043 : 0xFF1C8139);
}
