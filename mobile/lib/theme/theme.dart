import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'colors.dart';

/// The app-wide theme. Sizes follow the website's type scale (12, 14, 16, 18, 20, 24)
/// and controls are 48 px tall, the comfortable touch size on phones.
abstract final class AppTheme {
  static const fontFamily = 'DMSans';

  /// DM Sans' alternate letterforms, switched on across the website too.
  static final _features = [FontFeature.stylisticSet(1)];

  static const controlHeight = 48.0;

  /// Dark status bar icons on the white app.
  static const systemUi = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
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
    headlineMedium: _t(24, FontWeight.w600, height: 1.25, spacing: -0.3),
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
    labelLarge: _t(15, FontWeight.w500, height: 1.2),
    labelMedium: _t(14, FontWeight.w500, height: 1.2),
    labelSmall: _t(12, FontWeight.w500, height: 1.2, spacing: 0.1),
  );

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.coral600,
      onPrimary: Colors.white,
      primaryContainer: AppColors.peach,
      onPrimaryContainer: AppColors.coral800,
      secondary: AppColors.navy800,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lavender,
      onSecondaryContainer: AppColors.navy800,
      tertiary: AppColors.navy700,
      onTertiary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.danger,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.page,
      surfaceContainer: AppColors.page,
      surfaceContainerHigh: AppColors.page,
      surfaceContainerHighest: AppColors.line,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      shadow: Color(0xFF141432),
      scrim: Color(0x66141432),
      inverseSurface: AppColors.ink,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.coral400,
      surfaceTint: Colors.transparent,
    );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm));
    const buttonSize = Size(64, controlHeight);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20);

    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      borderSide: BorderSide(color: color, width: width),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.surface,
      canvasColor: AppColors.surface,
      dividerColor: AppColors.line,
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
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
          backgroundColor: AppColors.coral600,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.coral600.withValues(alpha: 0.5),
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
          backgroundColor: AppColors.surface,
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
          foregroundColor: AppColors.coral700,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: 8),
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
        floatingLabelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.navy700),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: field(AppColors.lineStrong),
        enabledBorder: field(AppColors.lineStrong),
        focusedBorder: field(AppColors.navy700, 1.5),
        errorBorder: field(AppColors.danger),
        focusedErrorBorder: field(AppColors.danger, 1.5),
        disabledBorder: field(AppColors.line),
        errorStyle: textTheme.bodySmall!.copyWith(color: AppColors.danger),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.navy700,
        selectionColor: AppColors.lavenderStrong,
        selectionHandleColor: AppColors.navy700,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.navy800,
        disabledColor: AppColors.page,
        side: const BorderSide(color: AppColors.lineStrong),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(color: Colors.white),
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
        dragHandleColor: AppColors.lineStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium!.copyWith(color: AppColors.inkSoft),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: textTheme.bodyMedium!.copyWith(color: Colors.white),
        actionTextColor: AppColors.coral400,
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
        color: AppColors.navy800,
        linearTrackColor: AppColors.lavender,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy800 : AppColors.line,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy800 : AppColors.lineStrong,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.navy800 : null),
        side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xs)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy800 : AppColors.lineStrong,
        ),
      ),
      // Page transitions stay Flutter's defaults: Android's own (with predictive back)
      // and the iOS slide, so each phone feels native.
    );
  }
}
