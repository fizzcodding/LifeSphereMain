import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  AppTheme._();

  static const pine = Color(0xFF1F2B4D);
  static const pineMid = Color(0xFF303D67);
  static const sageTop = Color(0xFF7281A4);
  static const sageMid = Color(0xFF3B4B75);
  static const sageDeep = Color(0xFF202B4A);
  static const mintBg = Color(0xFFF3F5FA);
  static const glassFillTop = Color(0xFFE0E5F0);
  static const glassFillBottom = Color(0xFFC5CEE0);
  static const badgeOrange = Color(0xFF3E8299);
  static const badgeAmber = Color(0xFF5C4E4E);
  static const pillDark = Color(0xFF303D67);

  static const primary = pine;
  static const secondary = Color(0xFF3E8299);
  static const danger = Color(0xFFC94F4F);
  static const background = mintBg;
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF151E34);
  static const muted = Color(0xFF566078);
  static const border = Color(0xFFD5DCE9);

  static const heroStart = sageTop;
  static const heroEnd = sageDeep;
  static const obsidian = pine;
  static const obsidianCard = Color(0xFFE6EAF3);
  static const obsidianBorder = border;
  static const volt = Color(0xFFFFFFFF);
  static const mint = secondary;
  static const coral = danger;
  static const amber = badgeOrange;
  static const sageTint = Color(0xFFD9E0EE);
  static const lavenderTint = Color(0xFFE8ECF5);
  static const softPill = Color(0xFFE6EAF3);

  static const systemBlue = pine;
  static const systemIndigo = secondary;
  static const systemGreen = Color(0xFF3E8299);
  static const systemRed = danger;
  static const systemOrange = badgeAmber;

  static const surfaceElevated = surface;
  static const surfaceGlass = Color(0xCCFFFFFF);

  static const label = ink;
  static const labelSecondary = Color(0xFF47526E);
  static const labelTertiary = muted;
  static const labelQuaternary = Color(0xFF8892AA);
  static const separator = border;
  static const opaqueSeparator = border;

  static const accent = pine;
  static const success = systemGreen;

  static BoxShadow get softShadow => BoxShadow(
        color: pine.withValues(alpha: 0.1),
        blurRadius: 20,
        offset: const Offset(0, 8),
      );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: pine.withValues(alpha: 0.12),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get darkCardShadow => [
        BoxShadow(
          color: pine.withValues(alpha: 0.22),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get sheetShadow => [
        BoxShadow(
          color: pine.withValues(alpha: 0.14),
          blurRadius: 32,
          offset: const Offset(0, -4),
        ),
      ];

  static const double radiusSm = 14.0;
  static const double radiusMd = 20.0;
  static const double radiusLg = 24.0;
  static const double radiusXl = 30.0;

  static const double sp4 = 4.0;
  static const double sp8 = 8.0;
  static const double sp12 = 12.0;
  static const double sp16 = 16.0;
  static const double sp20 = 20.0;
  static const double sp24 = 24.0;
  static const double sp32 = 32.0;

  static BoxDecoration get glassMaterial => BoxDecoration(
        color: surfaceGlass,
        border: Border(
          top: BorderSide(color: border.withValues(alpha: 0.7), width: 0.8),
        ),
      );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: background,
      primaryColor: pine,
      colorScheme: const ColorScheme.light(
        primary: pine,
        secondary: secondary,
        error: danger,
        surface: surface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onError: Colors.white,
        onSurface: ink,
        surfaceContainerHighest: background,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 28,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          height: 1.18,
          color: ink,
        ),
        displayMedium: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 23,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.3,
          height: 1.22,
          color: ink,
        ),
        displaySmall: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          height: 1.24,
          color: ink,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 19,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        titleSmall: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14.5,
          fontWeight: FontWeight.w400,
          color: ink,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: labelSecondary,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: muted,
        ),
        labelLarge: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        labelMedium: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: muted,
        ),
        labelSmall: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w400,
          color: labelQuaternary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarBrightness: Brightness.dark,
          statusBarIconBrightness: Brightness.light,
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 16.5,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 17.5,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
        showDragHandle: true,
        dragHandleColor: border,
        dragHandleSize: Size(40, 4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: labelSecondary,
        ),
        hintStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13.5,
          color: muted,
        ),
        prefixIconColor: pine,
        border: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(999),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(999),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: pine, width: 1.4),
          borderRadius: BorderRadius.circular(999),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: danger),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: pine,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: pine,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          side: const BorderSide(color: border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: pine,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: pine,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        tileColor: surface,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? pine : border,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: pine,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.5),
        thumbColor: pine,
        overlayColor: pine.withValues(alpha: 0.14),
        trackHeight: 5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 0.8,
        indent: 16,
        endIndent: 16,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: pine),
      chipTheme: ChipThemeData(
        backgroundColor: background,
        selectedColor: pine,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: const BorderSide(color: border),
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
      ),
    );
  }
}
