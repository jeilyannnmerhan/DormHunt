import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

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

const double kWideBreakpoint = 900;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideBreakpoint;

double scaleOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= kWideBreakpoint) return 1.2;
  if (width >= 600) return 1.1;
  return (width / 390).clamp(0.85, 1.2).toDouble();
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: false,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.blue),
    scaffoldBackgroundColor: Colors.white,
  );
  return base.copyWith(
    textTheme: GoogleFonts.nunitoTextTheme(base.textTheme),
  );
}

TextStyle headlineStyle(double size,
    {Color color = AppColors.ink, FontWeight weight = FontWeight.w700}) {
  return GoogleFonts.fredoka(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.05,
  );
}

TextStyle bodyStyle(double size,
    {Color color = AppColors.ink, FontWeight weight = FontWeight.w600}) {
  return GoogleFonts.nunito(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.15,
  );
}
