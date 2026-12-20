import 'package:material_ui/material_ui.dart';

class AurumColors extends ThemeExtension<AurumColors> {
  final Color bg, surface, surfaceAlt, border, text, muted, subtle;
  final Color accent, accent2, danger, success, warn;
  const AurumColors({
    required this.bg, required this.surface, required this.surfaceAlt, required this.border,
    required this.text, required this.muted, required this.subtle,
    required this.accent, required this.accent2,
    required this.danger, required this.success, required this.warn,
  });

  // Neon violet → blue (matches the app icon). For the old gold look use
  // accent: 0xFFF2C14E and accent2: 0xFFD4AF37.
  static const dark = AurumColors(
    bg: Color(0xFF0A0F1C), surface: Color(0xFF121B2D), surfaceAlt: Color(0xFF1A2438),
    border: Color(0xFF25314A), text: Color(0xFFF1F5F9), muted: Color(0xFFB4BFD1),
    subtle: Color(0xFF7F8CA3), accent: Color(0xFF8B5CF6), accent2: Color(0xFF3B82F6),
    danger: Color(0xFFF87171), success: Color(0xFF4ADE80), warn: Color(0xFFFBBF24),
  );
  static const light = AurumColors(
    bg: Color(0xFFF4F6FA), surface: Color(0xFFFFFFFF), surfaceAlt: Color(0xFFEDF1F7),
    border: Color(0xFFDCE2EC), text: Color(0xFF101828), muted: Color(0xFF475467),
    subtle: Color(0xFF667085), accent: Color(0xFF7C3AED), accent2: Color(0xFF2563EB),
    danger: Color(0xFFDC2626), success: Color(0xFF15803D), warn: Color(0xFFB45309),
  );

  LinearGradient get gradient => LinearGradient(
      colors: [accent, accent2], begin: Alignment.centerLeft, end: Alignment.centerRight);

  @override
  AurumColors copyWith() => this;
  @override
  AurumColors lerp(ThemeExtension<AurumColors>? other, double t) =>
      other is AurumColors ? (t < .5 ? this : other) : this;
}

extension AurumCtx on BuildContext {
  AurumColors get c => Theme.of(this).extension<AurumColors>()!;
}

ThemeData buildTheme(AurumColors c, Brightness b) {
  final base = ThemeData(useMaterial3: true, brightness: b);
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: c.accent, brightness: b)
        .copyWith(surface: c.surface, primary: c.accent),
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
    extensions: [c],
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}
