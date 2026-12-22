import 'package:flutter/material.dart';
import 'package:tiamat/config/custom_theme/custom_borders.dart';
import 'package:tiamat/config/custom_theme/custom_foundation.dart';
import 'package:tiamat/config/style/theme_base.dart';
import 'package:tiamat/config/style/theme_extensions.dart';

class ThemeDarkColors {
  static const Color surfaceContainerHigh = Color.fromARGB(255, 47, 51, 55);
  static const Color secondary = Color.fromARGB(255, 128, 128, 128);
  static const Color primary = Color.fromARGB(255, 106, 141, 255);
  static const Color surface = Color.fromARGB(255, 43, 46, 49);
  static const Color surfaceContainer = Color.fromARGB(255, 38, 41, 44);
  static const Color surfaceContainerLow = Color.fromARGB(255, 30, 34, 37);
  static const Color surfaceLow3 = Color.fromARGB(255, 25, 28, 31);
  static const Color surfaceContainerLowest = Color.fromARGB(255, 19, 21, 22);
  static const Color onSurface = Colors.white;
  static const Color highlightColor = Colors.white10;
  static const Color outlineColor = Color.fromARGB(255, 30, 34, 37);
}

class ThemeDark {
  static ThemeData get theme {
    var scheme = ColorScheme.fromSeed(
        seedColor: ThemeDarkColors.surface,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
        primary: ThemeDarkColors.primary,
        onPrimary: Colors.white,
        surface: ThemeDarkColors.surface,
        surfaceContainer: ThemeDarkColors.surfaceContainer,
        surfaceContainerLow: ThemeDarkColors.surfaceContainerLow,
        surfaceContainerLowest: ThemeDarkColors.surfaceContainerLowest,
        primaryContainer: ThemeDarkColors.primary,
        tertiary: Color.fromARGB(255, 252, 191, 73),
        tertiaryContainer: Color.fromARGB(255, 252, 191, 73),
        onTertiaryContainer: Colors.black,
        brightness: Brightness.dark,
        outline: ThemeDarkColors.surface);
    var base = ThemeBase.theme(scheme);

    return base.copyWith(extensions: [
      ThemeSettings(caulkBorders: true, caulkBorderRadius: 1),
      CustomThemeBorders({
        "tile": CustomBorders(outerPadding: EdgeInsets.all(3), borderRadius: 6)
      }),
      FoundationSettings(settings: CustomFoundation(color: Color.fromARGB(255, 32, 36, 39))),
      const ExtraColors(
          codeHighlight: Color(0xffc678dd),
          linkColor: Color.fromARGB(255, 120, 120, 255))
    ]);
  }
}
