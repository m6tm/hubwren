import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/presentation/glass.dart';

/// « Nid de verre », voir DESIGN.md : verre dépoli sur une forêt à la tombée du
/// jour, et une seule lumière, l'ambre, qui dit où l'on est.
const _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFFFC670),
  onPrimary: Color(0xFF2B1A00),
  primaryContainer: Color(0xFF714C14),
  onPrimaryContainer: Color(0xFFFFE4B8),
  secondary: Color(0xFFA9CDB9),
  onSecondary: Color(0xFF0C2A1D),
  secondaryContainer: Color(0xFF214737),
  onSecondaryContainer: Color(0xFFDCF3E6),
  tertiary: Color(0xFFF7B892),
  onTertiary: Color(0xFF42200B),
  tertiaryContainer: Color(0xFF6A3D22),
  onTertiaryContainer: Color(0xFFFFDDCA),
  error: Color(0xFFFFB4A4),
  onError: Color(0xFF561206),
  errorContainer: Color(0xFF672216),
  onErrorContainer: Color(0xFFFFDBD2),
  surface: Color(0xFF0B1B14),
  onSurface: Color(0xFFE8F2EB),
  onSurfaceVariant: Color(0xFFB3C7BB),
  outline: Color(0xFF728A7D),
  outlineVariant: Color(0xFF31493D),
  surfaceContainerLowest: Color(0xFF06110C),
  surfaceContainerLow: Color(0xFF0F2219),
  surfaceContainer: Color(0xFF142A20),
  surfaceContainerHigh: Color(0xFF193227),
  surfaceContainerHighest: Color(0xFF203C30),
  inverseSurface: Color(0xFFDCEBE2),
  onInverseSurface: Color(0xFF10241B),
  inversePrimary: Color(0xFF7A4F00),
);

const _light = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1A5440),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFFFD898),
  onPrimaryContainer: Color(0xFF2B1A00),
  secondary: Color(0xFF3F6252),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFCDE3D6),
  onSecondaryContainer: Color(0xFF0E2B1E),
  tertiary: Color(0xFF85430F),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFFFDDC4),
  onTertiaryContainer: Color(0xFF331500),
  error: Color(0xFFA02D18),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDBD2),
  onErrorContainer: Color(0xFF410900),
  surface: Color(0xFFE9F1EC),
  onSurface: Color(0xFF10211A),
  onSurfaceVariant: Color(0xFF3F5348),
  outline: Color(0xFF6B8075),
  outlineVariant: Color(0xFFBDCEC4),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF6FAF7),
  surfaceContainer: Color(0xFFEFF6F1),
  surfaceContainerHigh: Color(0xFFE2EDE6),
  surfaceContainerHighest: Color(0xFFD8E6DD),
  inverseSurface: Color(0xFF1C3228),
  onInverseSurface: Color(0xFFE8F2EB),
  inversePrimary: Color(0xFFFFC670),
);

const _display = 'Bricolage';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = dark ? _dark : _light;
  final base = ThemeData(colorScheme: colors, brightness: brightness);
  // Avec les tailles : les styles des composants ne les reçoivent pas seuls.
  final text = _type(
    Typography.material2021().englishLike.merge(base.textTheme),
  );
  final label = text.labelLarge!.copyWith(fontSize: 15);
  const stadium = StadiumBorder();
  RoundedRectangleBorder rounded(double radius, {bool edge = false}) =>
      RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: edge ? BorderSide(color: glassEdge(brightness)) : BorderSide.none,
      );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final MapEntry(:key, :value)
            in const PageTransitionsTheme().builders.entries)
          key: _OnBackdrop(value),
      },
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge!.copyWith(color: colors.onSurface),
      systemOverlayStyle: systemBars(brightness),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: stadium,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: stadium,
        side: BorderSide(color: colors.outline),
        foregroundColor: colors.onSurface,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: stadium, textStyle: label),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 6,
      highlightElevation: 2,
      shape: stadium,
      extendedTextStyle: label,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: glassFill(brightness),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: field(glassEdge(brightness)),
      enabledBorder: field(glassEdge(brightness)),
      disabledBorder: field(glassEdge(brightness)),
      focusedBorder: field(colors.primary, 1.6),
      errorBorder: field(colors.error),
      focusedErrorBorder: field(colors.error, 1.6),
    ),
    cardTheme: CardThemeData(
      color: glassFill(brightness),
      elevation: 0,
      shape: rounded(20, edge: true),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.titleMedium!.copyWith(color: colors.onSurface),
      iconColor: colors.onSurfaceVariant,
      selectedColor: colors.primary,
      minVerticalPadding: 14,
    ),
    dividerTheme: DividerThemeData(color: glassEdge(brightness), space: 1),
    chipTheme: ChipThemeData(
      backgroundColor: glassFill(brightness),
      side: BorderSide(color: glassEdge(brightness)),
      shape: stadium,
      labelStyle: text.labelLarge!.copyWith(color: colors.onSurface),
      iconTheme: IconThemeData(color: colors.onSurfaceVariant),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : colors.outline,
      ),
    ),
    // Même geste que la barre d'onglets : l'indicateur s'étire vers sa cible.
    tabBarTheme: TabBarThemeData(
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorAnimation: TabIndicatorAnimation.elastic,
      indicator: ShapeDecoration(
        shape: stadium,
        color: colors.primaryContainer,
      ),
      labelColor: colors.onPrimaryContainer,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: label,
      unselectedLabelStyle: label,
      splashBorderRadius: BorderRadius.circular(99),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceContainerHigh,
      elevation: 12,
      shape: rounded(18, edge: true),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainer,
      elevation: 24,
      shape: rounded(28, edge: true),
      titleTextStyle: text.titleLarge!.copyWith(color: colors.onSurface),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      dragHandleColor: colors.outline,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: rounded(18),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
  );
}

/// Barres du système transparentes : le fond va d'un bord à l'autre.
SystemUiOverlayStyle systemBars(Brightness brightness) {
  final icons = brightness == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: brightness,
    statusBarIconBrightness: icons,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
    systemNavigationBarContrastEnforced: false,
  );
}

/// Bricolage Grotesque pour ce qui nomme et ce qui s'appuie. Le texte à lire
/// garde la police du téléphone, qui a tous les alphabets.
TextTheme _type(TextTheme base) {
  TextStyle named(TextStyle? style, FontWeight weight, [double tight = 0]) =>
      style!.copyWith(
        fontFamily: _display,
        fontWeight: weight,
        letterSpacing: tight,
      );
  return base.copyWith(
    displaySmall: named(base.displaySmall, FontWeight.w700, -.8),
    headlineLarge: named(base.headlineLarge, FontWeight.w700, -.7),
    headlineMedium: named(base.headlineMedium, FontWeight.w700, -.6),
    headlineSmall: named(base.headlineSmall, FontWeight.w700, -.4),
    titleLarge: named(base.titleLarge, FontWeight.w600, -.3),
    titleMedium: named(base.titleMedium, FontWeight.w600, -.1),
    titleSmall: named(base.titleSmall, FontWeight.w600),
    labelLarge: named(base.labelLarge, FontWeight.w600),
    labelMedium: named(base.labelMedium, FontWeight.w500, .1),
    bodyLarge: base.bodyLarge!.copyWith(letterSpacing: .1, height: 1.5),
  );
}

/// Les écrans sont transparents : chaque page emporte son fond, sinon la
/// précédente se verrait à travers.
class _OnBackdrop extends PageTransitionsBuilder {
  const _OnBackdrop(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    Backdrop(child: child),
  );
}
