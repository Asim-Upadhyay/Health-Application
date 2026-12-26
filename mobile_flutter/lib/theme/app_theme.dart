import 'package:material_ui/material_ui.dart';

/// Locked Health App Clinical System v4 color tokens (Cool Alabaster Light & Midnight Obsidian Slate Dark).
abstract final class AppColors {
  // Light Mode tokens — Cool Alabaster & Refined Ocean Teal
  static const Color scaffoldBg = Color(0xFFF6F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);

  static const Color primary = Color(0xFF0D7A72);
  static const Color secondary = Color(0xFF0F968C);
  static const Color primaryDark = Color(0xFF0A5E58);
  static const Color primaryTint = Color(0xFFE6F4F3);

  static const Color success = Color(0xFF15803D);
  static const Color successTint = Color(0xFFECFDF3);

  static const Color warning = Color(0xFFB45309);
  static const Color draftAmber = warning;
  static const Color draftAmberTint = Color(0xFFFFFBEB);

  static const Color error = Color(0xFFBE123C);
  static const Color alert = error;
  static const Color alertTint = Color(0xFFFFF1F2);

  // Dark Mode tokens — Midnight Obsidian Slate (neutral dark with zero murky green cast)
  static const Color darkScaffoldBg = Color(0xFF090E14);
  static const Color darkSurface = Color(0xFF111821);
  static const Color darkSurfaceVariant = Color(0xFF18222F);
  static const Color darkSurfaceSubtle = darkSurfaceVariant;
  static const Color darkBorder = Color(0xFF243244);

  static const Color darkInkPrimary = Color(0xFFF1F5F9);
  static const Color darkInkMuted = Color(0xFF94A3B8);

  static const Color darkPrimary = Color(0xFF14B8A6);
  static const Color darkSecondary = Color(0xFF2DD4BF);
  static const Color darkPrimaryBright = darkSecondary;
  static const Color darkPrimaryTint = Color(0xFF112C30);

  static const Color darkSuccess = Color(0xFF4ADE80);
  static const Color darkSuccessTint = Color(0xFF0F291E);

  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkDraftAmber = darkWarning;
  static const Color darkDraftAmberTint = Color(0xFF2D210B);

  static const Color darkError = Color(0xFFFB7185);
  static const Color darkAlert = darkError;
  static const Color darkAlertTint = Color(0xFF33121B);
}

/// Context-resolved semantic color palette that adapts seamlessly to Light & Dark modes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.secondary,
    required this.primaryEmphasis,
    required this.primaryTint,
    required this.scaffoldBg,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.inkPrimary,
    required this.inkMuted,
    required this.success,
    required this.successTint,
    required this.alert,
    required this.alertTint,
    required this.draftAmber,
    required this.draftAmberTint,
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.isDark,
  });

  final Color primary;
  final Color secondary;
  final Color primaryEmphasis;
  final Color primaryTint;
  final Color scaffoldBg;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color inkPrimary;
  final Color inkMuted;
  final Color success;
  final Color successTint;
  final Color alert;
  final Color alertTint;
  final Color draftAmber;
  final Color draftAmberTint;
  final Color heroGradientStart;
  final Color heroGradientEnd;
  final bool isDark;

  /// Alias getters aligned with Health App Clinical System v4 semantic naming.
  Color get surfaceSubtle => surfaceVariant;
  Color get warning => draftAmber;
  Color get warningTint => draftAmberTint;
  Color get error => alert;
  Color get errorTint => alertTint;

  static const AppPalette light = AppPalette(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    primaryEmphasis: AppColors.primaryDark,
    primaryTint: AppColors.primaryTint,
    scaffoldBg: AppColors.scaffoldBg,
    surface: AppColors.surface,
    surfaceVariant: AppColors.surfaceVariant,
    border: AppColors.border,
    inkPrimary: AppColors.inkPrimary,
    inkMuted: AppColors.inkMuted,
    success: AppColors.success,
    successTint: AppColors.successTint,
    alert: AppColors.error,
    alertTint: AppColors.alertTint,
    draftAmber: AppColors.warning,
    draftAmberTint: AppColors.draftAmberTint,
    heroGradientStart: Color(0xFF0D3B3E),
    heroGradientEnd: AppColors.primary,
    isDark: false,
  );

  static const AppPalette dark = AppPalette(
    primary: AppColors.darkPrimary,
    secondary: AppColors.darkSecondary,
    primaryEmphasis: AppColors.darkSecondary,
    primaryTint: AppColors.darkPrimaryTint,
    scaffoldBg: AppColors.darkScaffoldBg,
    surface: AppColors.darkSurface,
    surfaceVariant: AppColors.darkSurfaceVariant,
    border: AppColors.darkBorder,
    inkPrimary: AppColors.darkInkPrimary,
    inkMuted: AppColors.darkInkMuted,
    success: AppColors.darkSuccess,
    successTint: AppColors.darkSuccessTint,
    alert: AppColors.darkError,
    alertTint: AppColors.darkAlertTint,
    draftAmber: AppColors.darkWarning,
    draftAmberTint: AppColors.darkDraftAmberTint,
    heroGradientStart: Color(0xFF0B2A2E),
    heroGradientEnd: Color(0xFF0D5C58),
    isDark: true,
  );

  static AppPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<AppPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppPalette copyWith({
    Color? primary,
    Color? secondary,
    Color? primaryEmphasis,
    Color? primaryTint,
    Color? scaffoldBg,
    Color? surface,
    Color? surfaceVariant,
    Color? border,
    Color? inkPrimary,
    Color? inkMuted,
    Color? success,
    Color? successTint,
    Color? alert,
    Color? alertTint,
    Color? draftAmber,
    Color? draftAmberTint,
    Color? heroGradientStart,
    Color? heroGradientEnd,
    bool? isDark,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      primaryEmphasis: primaryEmphasis ?? this.primaryEmphasis,
      primaryTint: primaryTint ?? this.primaryTint,
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      border: border ?? this.border,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkMuted: inkMuted ?? this.inkMuted,
      success: success ?? this.success,
      successTint: successTint ?? this.successTint,
      alert: alert ?? this.alert,
      alertTint: alertTint ?? this.alertTint,
      draftAmber: draftAmber ?? this.draftAmber,
      draftAmberTint: draftAmberTint ?? this.draftAmberTint,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      primaryEmphasis:
          Color.lerp(primaryEmphasis, other.primaryEmphasis, t) ??
              primaryEmphasis,
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t) ?? primaryTint,
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t) ?? scaffoldBg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceVariant:
          Color.lerp(surfaceVariant, other.surfaceVariant, t) ?? surfaceVariant,
      border: Color.lerp(border, other.border, t) ?? border,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t) ?? inkPrimary,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t) ?? inkMuted,
      success: Color.lerp(success, other.success, t) ?? success,
      successTint: Color.lerp(successTint, other.successTint, t) ?? successTint,
      alert: Color.lerp(alert, other.alert, t) ?? alert,
      alertTint: Color.lerp(alertTint, other.alertTint, t) ?? alertTint,
      draftAmber: Color.lerp(draftAmber, other.draftAmber, t) ?? draftAmber,
      draftAmberTint:
          Color.lerp(draftAmberTint, other.draftAmberTint, t) ?? draftAmberTint,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t) ??
              heroGradientStart,
      heroGradientEnd:
          Color.lerp(heroGradientEnd, other.heroGradientEnd, t) ??
              heroGradientEnd,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Strictly unified Material 3 production themes ("Health App Clinical System v4").
abstract final class AppTheme {
  static const double minTouchTarget = 48.0;
  static const double cardRadius = 18.0;
  static const double buttonRadius = 12.0;

  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static ThemeData get lightTheme => _buildTheme(AppPalette.light);

  static ThemeData get darkTheme => _buildTheme(AppPalette.dark);

  static ThemeData _buildTheme(AppPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final onPrimary = p.isDark ? const Color(0xFF042F2E) : Colors.white;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
      primary: p.primary,
      onPrimary: onPrimary,
      primaryContainer: p.primaryTint,
      onPrimaryContainer: p.primaryEmphasis,
      secondary: p.secondary,
      onSecondary: onPrimary,
      secondaryContainer: p.primaryTint,
      onSecondaryContainer: p.inkPrimary,
      surface: p.surface,
      onSurface: p.inkPrimary,
      surfaceContainerHighest: p.surfaceVariant,
      onSurfaceVariant: p.inkMuted,
      outline: p.border,
      outlineVariant: p.border,
      error: p.error,
      onError: Colors.white,
      errorContainer: p.errorTint,
      onErrorContainer: p.error,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[p],
      scaffoldBackgroundColor: p.scaffoldBg,
      canvasColor: p.surface,
      dividerColor: p.border,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: p.inkPrimary,
          letterSpacing: -0.5,
          fontFeatures: tabularFigures,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: p.inkPrimary,
          letterSpacing: -0.4,
          fontFeatures: tabularFigures,
        ),
        headlineSmall: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: p.inkPrimary,
          letterSpacing: -0.3,
          fontFeatures: tabularFigures,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: p.inkPrimary,
          letterSpacing: -0.25,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: p.inkPrimary,
          letterSpacing: -0.1,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: p.inkPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: p.inkPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: p.inkPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: p.inkMuted,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: p.inkPrimary,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.inkMuted,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.inkMuted,
          fontFeatures: tabularFigures,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primaryEmphasis,
          backgroundColor: p.surface,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: p.border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          foregroundColor: p.inkMuted,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        extendedTextStyle: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primaryTint,
        height: 70,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? p.primaryEmphasis : p.inkMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: isSelected ? p.primary : p.inkMuted,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: p.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: p.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: p.error, width: 1.6),
        ),
        labelStyle: TextStyle(
          color: p.inkMuted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: p.inkMuted,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        helperStyle: TextStyle(
          color: p.inkMuted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        errorStyle: TextStyle(
          color: p.error,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primaryTint,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
        labelStyle: TextStyle(
          color: p.inkPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
        dragHandleColor: p.border,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? p.surfaceVariant : AppColors.inkPrimary,
        contentTextStyle: TextStyle(
          color: p.isDark ? p.inkPrimary : Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          side: p.isDark ? BorderSide(color: p.border) : BorderSide.none,
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(p.surface),
        ),
      ),
    );
  }
}
