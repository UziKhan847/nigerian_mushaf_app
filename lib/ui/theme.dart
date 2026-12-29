import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import '../mushaf/render/page_palette.dart';

/// App chrome theme. [system] follows the OS / browser brightness.
enum AppTheme { system, light, dark, oledBlack }

/// Nigerian-heritage palette: adire indigo, ochre, and a deep green, on warm
/// paper. Dark mode is an indigo-black night rather than Material grey.
abstract final class Heritage {
  static const indigo = Color(0xFF23305E);
  static const indigoDeep = Color(0xFF151D3D);
  static const ochre = Color(0xFFC7782A);
  static const ochreBright = Color(0xFFE39B4C);
  static const green = Color(0xFF1F6B4A);
  static const paper = Color(0xFFF4EEE2);
  static const ink = Color(0xFF2A2418);
  static const night = Color(0xFF10131F);
  static const nightInk = Color(0xFFE9E2D3);
}

abstract final class AppThemes {
  static final ColorScheme _light = const ColorScheme(
    brightness: Brightness.light,
    primary: Heritage.indigo,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFDDE2F3),
    onPrimaryContainer: Color(0xFF131B3A),
    secondary: Heritage.green,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFD2E8DB),
    onSecondaryContainer: Color(0xFF0B2E1F),
    tertiary: Heritage.ochre,
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFF6DFC5),
    onTertiaryContainer: Color(0xFF4A2A08),
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: Heritage.paper,
    onSurface: Heritage.ink,
    onSurfaceVariant: Color(0xFF5E5546),
    outline: Color(0xFF9A8F7C),
    outlineVariant: Color(0xFFD9D0BF),
    surfaceContainerLowest: Color(0xFFFFFDF8),
    surfaceContainerLow: Color(0xFFFAF6EC),
    surfaceContainer: Color(0xFFF0E9DB),
    surfaceContainerHigh: Color(0xFFEAE2D2),
    surfaceContainerHighest: Color(0xFFE3DAC8),
    inverseSurface: Color(0xFF2F2A22),
    onInverseSurface: Color(0xFFF4EEE2),
    inversePrimary: Heritage.ochreBright,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static final ColorScheme _dark = const ColorScheme(
    brightness: Brightness.dark,
    primary: Heritage.ochreBright,
    onPrimary: Color(0xFF2A1600),
    primaryContainer: Color(0xFF4F3413),
    onPrimaryContainer: Color(0xFFFFDDB8),
    secondary: Color(0xFFAAB8F0),
    onSecondary: Color(0xFF16204A),
    secondaryContainer: Color(0xFF2A3566),
    onSecondaryContainer: Color(0xFFDCE1FF),
    tertiary: Color(0xFF7FCFA4),
    onTertiary: Color(0xFF003822),
    tertiaryContainer: Color(0xFF13503A),
    onTertiaryContainer: Color(0xFFB2F0CC),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    surface: Heritage.night,
    onSurface: Heritage.nightInk,
    onSurfaceVariant: Color(0xFFB9B2A3),
    outline: Color(0xFF6F6A60),
    outlineVariant: Color(0xFF2E3346),
    surfaceContainerLowest: Color(0xFF0B0D16),
    surfaceContainerLow: Color(0xFF151929),
    surfaceContainer: Color(0xFF191E30),
    surfaceContainerHigh: Color(0xFF1E2336),
    surfaceContainerHighest: Color(0xFF252B40),
    inverseSurface: Heritage.nightInk,
    onInverseSurface: Heritage.night,
    inversePrimary: Heritage.indigo,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static final ColorScheme _oled = _dark.copyWith(
    surface: Colors.black,
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: const Color(0xFF0A0A0B),
    surfaceContainer: const Color(0xFF101012),
    surfaceContainerHigh: const Color(0xFF151518),
    surfaceContainerHighest: const Color(0xFF1C1C20),
    outlineVariant: const Color(0xFF26262B),
  );

  static final ThemeData light = _build(_light);
  static final ThemeData dark = _build(_dark);
  static final ThemeData oled = _build(_oled);

  static ThemeData darkFor(AppTheme t) => t == AppTheme.oledBlack ? oled : dark;

  /// Resolves [AppTheme.system] against the platform brightness.
  static AppTheme resolve(AppTheme t, Brightness platform) {
    if (t != AppTheme.system) return t;
    return platform == Brightness.dark ? AppTheme.dark : AppTheme.light;
  }

  static ThemeData _build(ColorScheme cs) {
    final base = ThemeData(
      colorScheme: cs,
      useMaterial3: true,
      // (Inter has every letter of the app's languages; Ruwudu, the Arabic.)
      fontFamily: 'Inter',
      fontFamilyFallback: const ['Ruwudu'],
      scaffoldBackgroundColor: cs.surface,
      // InkRipple: InkSparkle compiles a shader on first tap and is heavy on
      // desktop / web.
      splashFactory: InkRipple.splashFactory,
    );
    const transitions = PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
    });
    return base.copyWith(
      pageTransitionsTheme: transitions,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['Ruwudu'],
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: cs.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cs.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selectedColor: cs.primary,
        selectedTileColor: cs.primary.withValues(alpha: 0.08),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: cs.primary,
        inactiveTrackColor: cs.primary.withValues(alpha: 0.18),
        thumbColor: cs.primary,
        trackHeight: 6,
      ),
      dividerTheme: DividerThemeData(color: cs.outlineVariant, thickness: 0.8),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: cs.primary,
          selectedForegroundColor: cs.onPrimary,
          side: BorderSide(color: cs.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  // ── Mushaf page palettes ──────────────────────────────────────────────────

  static bool _nearWhite(Color c) => c.r > 0.97 && c.g > 0.97 && c.b > 0.97;

  /// Page colours for the resolved theme and the user's page colour (which
  /// only applies in the light theme).
  static PagePalette pagePalette(AppTheme resolved, Color pageColor) {
    switch (resolved) {
      case AppTheme.dark:
      case AppTheme.system:
        return const PagePalette(
          paper: Color(0xFF141826),
          ink: Color(0xFFE9E2D3),
          surround: Color(0xFF0E111B),
          chroma: 0.85,
        );
      case AppTheme.oledBlack:
        return const PagePalette(
          paper: Colors.black,
          ink: Color(0xFFCFCFCF),
          surround: Colors.black,
          chroma: 0.8,
        );
      case AppTheme.light:
        if (_nearWhite(pageColor)) {
          return const PagePalette(
            paper: PagePalette.defaultPaper,
            ink: Colors.black,
            surround: Color(0xFFECE5D6),
          );
        }
        final hsl = HSLColor.fromColor(pageColor);
        final dark = hsl.lightness < 0.5;
        return PagePalette(
          paper: pageColor.withAlpha(255),
          ink: dark ? const Color(0xFFEDE6D8) : const Color(0xFF15110C),
          surround: hsl
              .withLightness((hsl.lightness + (dark ? -0.04 : -0.07)).clamp(0.0, 1.0))
              .toColor(),
          chroma: dark ? 0.85 : 1.0,
        );
    }
  }
}
