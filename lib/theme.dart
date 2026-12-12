import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'services/app_repository.dart';

class AppColors {
  static const blue = Color(0xFF0B4EA2);
  static const darkBlue = Color(0xFF0A2A66);
  static const navy = Color(0xFF1E355A);
  static const slate = Color(0xFF2A3F5F);
  static const yellow = Color(0xFFFDB913);
  static const red = Color(0xFFDC2626);
  static const fieldFill = Color(0xFFE8EEFF);
  static const card = Color(0xFFF4F8FF);
  static const line = Color(0xFF0B0F1A);
  static const ink = Color(0xFF111827);
}

/// Colors that change between light and dark mode.
///
/// Read them with `context.pal` so a widget rebuilds when the theme flips.
/// Brand colors that look fine in both modes (blue headers, yellow, red
/// buttons) stay in [AppColors].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Page background (Scaffold).
  final Color bg;

  /// Cards, tiles, sheets, bottom bars.
  final Color surface;

  /// Text-field fill and chips.
  final Color fieldFill;

  /// Soft tinted panels.
  final Color card;

  /// Outline color of cards and tiles.
  final Color line;

  /// Main text color.
  final Color ink;

  /// Secondary text (was black54).
  final Color muted;

  /// Slightly softer main text (was black87).
  final Color soft;

  /// Hint text and disabled text (was black38).
  final Color hint;

  /// Blue used for text, icons and links on [surface] / [bg].
  final Color accent;

  /// Thin divider lines.
  final Color divider;

  /// Light red tint behind error / warning boxes.
  final Color redTint;

  /// Dark blue used for icons and headings (was [AppColors.darkBlue]).
  final Color deep;

  /// Blue-gray secondary text (was [AppColors.slate]).
  final Color slate;

  /// Navy logo / icon color (was [AppColors.navy]).
  final Color navy;

  /// Blue outline of panels and cards (was [AppColors.darkBlue] borders).
  final Color outline;

  const AppPalette({
    required this.bg,
    required this.surface,
    required this.fieldFill,
    required this.card,
    required this.line,
    required this.ink,
    required this.muted,
    required this.soft,
    required this.hint,
    required this.accent,
    required this.divider,
    required this.redTint,
    required this.deep,
    required this.slate,
    required this.navy,
    required this.outline,
  });

  static const light = AppPalette(
    bg: Colors.white,
    surface: Colors.white,
    fieldFill: AppColors.fieldFill,
    card: AppColors.card,
    line: AppColors.line,
    ink: AppColors.ink,
    muted: Colors.black54,
    soft: Colors.black87,
    hint: Colors.black38,
    accent: AppColors.blue,
    divider: Color(0xFFD9DFE9),
    redTint: Color(0xFFFFE6E6),
    deep: AppColors.darkBlue,
    slate: AppColors.slate,
    navy: AppColors.navy,
    outline: AppColors.darkBlue,
  );

  static const dark = AppPalette(
    bg: Color(0xFF0E1525),
    surface: Color(0xFF172036),
    fieldFill: Color(0xFF1F2B45),
    card: Color(0xFF1A263F),
    line: Color(0xFF5B6F96),
    ink: Color(0xFFF1F5FB),
    muted: Color(0xFFA9B5CC),
    soft: Color(0xFFDCE3F0),
    hint: Color(0xFF7C8AA6),
    accent: Color(0xFF8DB8FF),
    divider: Color(0xFF2A3754),
    redTint: Color(0xFF3A1F27),
    deep: Color(0xFFA9C6F5),
    slate: Color(0xFFB4C0D6),
    navy: Color(0xFFB7C8E6),
    outline: Color(0xFF4F6FA8),
  );

  @override
  AppPalette copyWith({
    Color? bg,
    Color? surface,
    Color? fieldFill,
    Color? card,
    Color? line,
    Color? ink,
    Color? muted,
    Color? soft,
    Color? hint,
    Color? accent,
    Color? divider,
    Color? redTint,
    Color? deep,
    Color? slate,
    Color? navy,
    Color? outline,
  }) {
    return AppPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      fieldFill: fieldFill ?? this.fieldFill,
      card: card ?? this.card,
      line: line ?? this.line,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      soft: soft ?? this.soft,
      hint: hint ?? this.hint,
      accent: accent ?? this.accent,
      divider: divider ?? this.divider,
      redTint: redTint ?? this.redTint,
      deep: deep ?? this.deep,
      slate: slate ?? this.slate,
      navy: navy ?? this.navy,
      outline: outline ?? this.outline,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      fieldFill: Color.lerp(fieldFill, other.fieldFill, t)!,
      card: Color.lerp(card, other.card, t)!,
      line: Color.lerp(line, other.line, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      hint: Color.lerp(hint, other.hint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      redTint: Color.lerp(redTint, other.redTint, t)!,
      deep: Color.lerp(deep, other.deep, t)!,
      slate: Color.lerp(slate, other.slate, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// The light or dark palette for the current theme. Falls back to light
  /// when there is no DormHunt theme above (plain `MaterialApp` in tests).
  AppPalette get pal =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// Holds the light/dark choice. The Settings switch calls [setDark] and the
/// whole app (see `DormHuntApp`) rebuilds right away.
class AppTheme {
  AppTheme._();

  static final ValueNotifier<ThemeMode> mode =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static bool get isDark => mode.value == ThemeMode.dark;

  /// Reads the saved choice. Call once before `runApp`.
  static Future<void> load() async {
    try {
      final settings = await AppRepository.getSettings();
      mode.value =
          (settings['dark'] ?? false) ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      mode.value = ThemeMode.light;
    }
  }

  /// Switches the theme immediately and remembers it.
  static Future<void> setDark(bool value) async {
    mode.value = value ? ThemeMode.dark : ThemeMode.light;
    await AppRepository.setSetting('dark', value);
  }
}

const double kWideBreakpoint = 900;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideBreakpoint;

double scaleOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= kWideBreakpoint) return 1.2;
  if (width >= 600) return 1.1;
  return (width / 390).clamp(0.85, 1.2).toDouble();
}

ThemeData buildTheme() => _build(Brightness.light, AppPalette.light);

ThemeData buildDarkTheme() => _build(Brightness.dark, AppPalette.dark);

ThemeData _build(Brightness brightness, AppPalette p) {
  final base = ThemeData(
    useMaterial3: false,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: brightness,
    ).copyWith(surface: p.surface),
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.surface,
    cardColor: p.surface,
    dividerColor: p.divider,
    dialogTheme: DialogThemeData(backgroundColor: p.surface),
    extensions: <ThemeExtension<dynamic>>[p],
  );
  final text = base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink);
  return base.copyWith(
    textTheme: GoogleFonts.nunitoTextTheme(text),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface),
    popupMenuTheme: PopupMenuThemeData(color: p.surface),
    iconTheme: IconThemeData(color: p.ink),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
    ),
  );
}

/// [color] defaults to the theme's text color, so it follows dark mode.
TextStyle headlineStyle(double size,
    {Color? color, FontWeight weight = FontWeight.w700}) {
  return GoogleFonts.fredoka(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.05,
  );
}

/// [color] defaults to the theme's text color, so it follows dark mode.
TextStyle bodyStyle(double size,
    {Color? color, FontWeight weight = FontWeight.w600}) {
  return GoogleFonts.nunito(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.15,
  );
}
