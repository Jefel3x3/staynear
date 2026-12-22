import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

/// The app-wide theme. Sizes follow the website's type scale (12, 14, 16, 18, 20, 24)
/// and controls are 48 px tall, the comfortable touch size on phones.
abstract final class AppTheme {
  static const fontFamily = 'Urbanist';

  /// Lining figures, so prices line up the same way as on the website.
  static final _features = [const FontFeature.liningFigures()];

  static const controlHeight = 48.0;

  /// Dark status bar icons on the white app.
  static const systemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.fog,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static TextStyle _t(
    double size,
    FontWeight weight, {
    double height = 1.4,
    Color color = AppColors.ink,
    double? spacing,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
    letterSpacing: spacing,
    fontFeatures: _features,
  );

  static final TextTheme textTheme = TextTheme(
    // Page titles
    headlineLarge: _t(28, FontWeight.w700, height: 1.12, spacing: -0.4),
    headlineMedium: _t(24, FontWeight.w700, height: 1.2, spacing: -0.3),
    headlineSmall: _t(20, FontWeight.w600, height: 1.3, spacing: -0.2),
    // Section and card titles
    titleLarge: _t(18, FontWeight.w600, height: 1.3, spacing: -0.1),
    titleMedium: _t(16, FontWeight.w600, height: 1.35),
    titleSmall: _t(14, FontWeight.w600, height: 1.4),
    // Body
    bodyLarge: _t(16, FontWeight.w400, height: 1.5),
    bodyMedium: _t(14, FontWeight.w400, height: 1.5),
    bodySmall: _t(12, FontWeight.w400, height: 1.45, color: AppColors.muted),
    // Buttons, tabs, chips
    labelLarge: _t(15, FontWeight.w600, height: 1.2),
    labelMedium: _t(14, FontWeight.w600, height: 1.2),
    labelSmall: _t(12, FontWeight.w600, height: 1.2, spacing: 0.1),
  );

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.charcoal,
      onPrimary: Colors.white,
      primaryContainer: AppColors.fogDeep,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.charcoal,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.stone,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.available,
      onTertiary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.danger,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.panelSolid,
      surfaceContainer: AppColors.fog,
      surfaceContainerHigh: AppColors.fog,
      surfaceContainerHighest: AppColors.fogDeep,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      shadow: Color(0xFF28241E),
      scrim: Color(0x801F2222),
      inverseSurface: AppColors.ink,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.fogDeep,
      surfaceTint: Colors.transparent,
    );

    // Buttons are pills, like the reference.
    const shape = StadiumBorder();
    const buttonSize = Size(64, controlHeight);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 22);

    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.fog,
      canvasColor: AppColors.fog,
      dividerColor: AppColors.line,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.fog,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        toolbarHeight: 56,
        systemOverlayStyle: systemUi,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.ink, size: 24),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.charcoal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.charcoal.withValues(alpha: 0.5),
          disabledForegroundColor: Colors.white,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0x99FFFFFF),
          foregroundColor: AppColors.ink,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          side: const BorderSide(color: AppColors.lineStrong),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink, minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: textTheme.bodyLarge!.copyWith(color: AppColors.muted),
        labelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.muted),
        floatingLabelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.charcoal),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: field(AppColors.lineStrong),
        enabledBorder: field(AppColors.lineStrong),
        focusedBorder: field(AppColors.charcoal, 1.5),
        errorBorder: field(AppColors.danger),
        focusedErrorBorder: field(AppColors.danger, 1.5),
        disabledBorder: field(AppColors.line),
        errorStyle: textTheme.bodySmall!.copyWith(color: AppColors.danger),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.charcoal,
        selectionColor: AppColors.fogDeep,
        selectionHandleColor: AppColors.charcoal,
      ),
      // Cards are the frosted panel: white at 72% with a white hairline, no blur.
      cardTheme: CardThemeData(
        color: AppColors.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: AppColors.panelBorder),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.charcoal,
        foregroundColor: Colors.white,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 2,
        shape: const StadiumBorder(),
        extendedTextStyle: textTheme.labelLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.charcoal,
        disabledColor: AppColors.fog,
        side: const BorderSide(color: AppColors.lineStrong),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(color: Colors.white),
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.panelSolid,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.panelSolid,
        showDragHandle: true,
        dragHandleColor: AppColors.lineStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.panelSolid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xxl)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium!.copyWith(color: AppColors.inkSoft),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.charcoal,
        contentTextStyle: textTheme.bodyMedium!.copyWith(color: Colors.white),
        actionTextColor: Colors.white,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.ink,
        textColor: AppColors.ink,
        titleTextStyle: textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: textTheme.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 12,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.charcoal,
        linearTrackColor: AppColors.fogDeep,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.charcoal : AppColors.line,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.charcoal : AppColors.lineStrong,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.charcoal : null),
        side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xs)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.charcoal : AppColors.lineStrong,
        ),
      ),
      // Page transitions stay Flutter's defaults: Android's own (with predictive back)
      // and the iOS slide, so each phone feels native.
    );
  }
}
