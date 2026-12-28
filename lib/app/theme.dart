import 'package:material_ui/material_ui.dart';

/// Couleur provisoire, en attendant l'identité visuelle définitive.
const _seedColor = Color(0xFF4F46E5);

ThemeData buildTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: brightness,
  ),
);
