import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Token values live here. Widgets read [AppColors] and [AppSpace].

const motionFast = Duration(milliseconds: 120);
const motionBase = Duration(milliseconds: 180);

class AppSpace {
  static const s0 = 0.0;
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s48 = 48.0;
  static const rSm = 16.0;
  static const rMd = 20.0;
  static const rLg = 24.0;
  static const rPill = 999.0;
  static const minTarget = 48.0;
  static const header = 56.0;
  static const column = 720.0;
  static const keypadMax = 480.0;
  static const wide = 600.0;
  static const sideBySide = 640.0;
}

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.sunken,
    required this.border,
    required this.borderInput,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.accentInk,
    required this.onAccent,
    required this.peach,
    required this.sky,
    required this.butter,
    required this.mint,
    required this.danger,
    required this.success,
    required this.warning,
    required this.stepA,
    required this.stepB,
    required this.stepC,
    required this.cardShadow,
    required this.popShadow,
  });

  final Color bg;
  final Color surface;
  final Color sunken;
  final Color border;
  final Color borderInput;
  final Color text;
  final Color textMuted;
  final Color accent;
  final Color accentInk;
  final Color onAccent;
  final Color peach;
  final Color sky;
  final Color butter;
  final Color mint;
  final Color danger;
  final Color success;
  final Color warning;
  final Color stepA;
  final Color stepB;
  final Color stepC;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> popShadow;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  Color step(int index) {
    switch (index) {
      case 1:
        return stepA;
      case 2:
        return stepB;
      case 3:
        return stepC;
      default:
        return text;
    }
  }

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? sunken,
    Color? border,
    Color? borderInput,
    Color? text,
    Color? textMuted,
    Color? accent,
    Color? accentInk,
    Color? onAccent,
    Color? peach,
    Color? sky,
    Color? butter,
    Color? mint,
    Color? danger,
    Color? success,
    Color? warning,
    Color? stepA,
    Color? stepB,
    Color? stepC,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? popShadow,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      sunken: sunken ?? this.sunken,
      border: border ?? this.border,
      borderInput: borderInput ?? this.borderInput,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      onAccent: onAccent ?? this.onAccent,
      peach: peach ?? this.peach,
      sky: sky ?? this.sky,
      butter: butter ?? this.butter,
      mint: mint ?? this.mint,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      stepA: stepA ?? this.stepA,
      stepB: stepB ?? this.stepB,
      stepC: stepC ?? this.stepC,
      cardShadow: cardShadow ?? this.cardShadow,
      popShadow: popShadow ?? this.popShadow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderInput: Color.lerp(borderInput, other.borderInput, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      peach: Color.lerp(peach, other.peach, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      butter: Color.lerp(butter, other.butter, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      stepA: Color.lerp(stepA, other.stepA, t)!,
      stepB: Color.lerp(stepB, other.stepB, t)!,
      stepC: Color.lerp(stepC, other.stepC, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      popShadow: t < 0.5 ? popShadow : other.popShadow,
    );
  }
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const ink = Color(0xFF5C4A3A);
  final colors = dark
      ? const AppColors(
          bg: Color(0xFF241C16),
          surface: Color(0xFF2E261F),
          sunken: Color(0xFF261F19),
          border: Color(0xFF4A3E34),
          borderInput: Color(0xFFC9B5A2),
          text: Color(0xFFF6EFE6),
          textMuted: Color(0xFFD4C4B4),
          accent: Color(0xFF8ED9C8),
          accentInk: Color(0xFFB7EBDE),
          onAccent: Color(0xFF1C2824),
          peach: Color(0xFF4A3428),
          sky: Color(0xFF24343C),
          butter: Color(0xFF3E3420),
          mint: Color(0xFF24362C),
          danger: Color(0xFFE7B2AC),
          success: Color(0xFFA9D4BB),
          warning: Color(0xFFE4C48A),
          stepA: Color(0xFFE7B2A8),
          stepB: Color(0xFFA9D0E0),
          stepC: Color(0xFFB7D7B8),
          cardShadow: [],
          popShadow: [],
        )
      : AppColors(
          bg: const Color(0xFFFFF6EC),
          surface: const Color(0xFFFFFFFF),
          sunken: const Color(0xFFFFF1E4),
          border: const Color(0xFFF0E0D0),
          borderInput: const Color(0xFFC9B5A2),
          text: ink,
          textMuted: const Color(0xFF6E5A4A),
          accent: const Color(0xFF7ED9C6),
          accentInk: const Color(0xFF2F8F7C),
          onAccent: const Color(0xFF3E4A44),
          peach: const Color(0xFFFFE6D2),
          sky: const Color(0xFFE5F5FB),
          butter: const Color(0xFFFFF4CC),
          mint: const Color(0xFFE7F3EA),
          danger: const Color(0xFFD98980),
          success: const Color(0xFF3E9B78),
          warning: const Color(0xFFE0A15A),
          stepA: const Color(0xFFE7B2A8),
          stepB: const Color(0xFFA9D0E0),
          stepC: const Color(0xFFB7D7B8),
          cardShadow: [
            BoxShadow(
              color: ink.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
          popShadow: [
            BoxShadow(
              color: ink.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        );
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.accent,
    onPrimary: colors.onAccent,
    secondary: colors.accent,
    onSecondary: colors.onAccent,
    error: colors.danger,
    onError: colors.onAccent,
    surface: colors.surface,
    onSurface: colors.text,
    outline: colors.borderInput,
    outlineVariant: colors.border,
  );
  TextStyle style(double size, double line, FontWeight weight, Color color) {
    return TextStyle(
      fontFamily: 'Source Sans 3',
      fontSize: size,
      height: line / size,
      fontWeight: weight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.bg,
    fontFamily: 'Source Sans 3',
    splashFactory: InkRipple.splashFactory,
    splashColor: colors.accent.withValues(alpha: 0.22),
    highlightColor: colors.accent.withValues(alpha: 0.12),
    extensions: [colors],
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.peach,
      height: 72,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return style(
          12,
          16,
          FontWeight.w600,
          selected ? colors.text : colors.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? colors.text : colors.textMuted,
          size: 26,
        );
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.bg,
      foregroundColor: colors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: colors.bg,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: colors.bg,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
    ),
    textTheme: TextTheme(
      labelSmall: style(12, 16, FontWeight.w600, colors.text),
      bodySmall: style(14, 20, FontWeight.w400, colors.textMuted),
      bodyMedium: style(16, 24, FontWeight.w400, colors.text),
      titleMedium: style(20, 28, FontWeight.w600, colors.text),
      headlineSmall: style(28, 34, FontWeight.w600, colors.text),
      displaySmall: style(40, 48, FontWeight.w600, colors.text),
    ),
    focusColor: colors.borderInput,
  );
}
