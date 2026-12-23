import 'package:flutter/material.dart';

class OpsColors {
  static const bg = Color(0xFF0A0F14);
  static const surface = Color(0xFF111922);
  static const surfaceAlt = Color(0xFF16212D);
  static const surfaceElevated = Color(0xFF1C2938);
  static const border = Color(0xFF243447);
  static const borderBright = Color(0xFF324962);

  static const emerald = Color(0xFF10E59A);
  static const emeraldDim = Color(0xFF0E3A2F);
  static const cyan = Color(0xFF38BDF8);
  static const amber = Color(0xFFFBBF24);
  static const amberDim = Color(0xFF3D2E10);
  static const rose = Color(0xFFFB7185);
  static const roseDim = Color(0xFF3E1822);
  static const violet = Color(0xFFA78BFA);

  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted = Color(0xFF64748B);
  static const terminalBg = Color(0xFF070B0F);
}

ThemeData buildOpsTheme() {
  const baseText = TextStyle(fontFamily: 'Inter', color: OpsColors.textPrimary);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: OpsColors.bg,
    fontFamily: 'Inter',
    colorScheme: const ColorScheme.dark(
      primary: OpsColors.emerald,
      onPrimary: Color(0xFF032116),
      secondary: OpsColors.cyan,
      onSecondary: Color(0xFF042030),
      tertiary: OpsColors.amber,
      error: OpsColors.rose,
      surface: OpsColors.surface,
      onSurface: OpsColors.textPrimary,
      outline: OpsColors.border,
    ),
    textTheme: TextTheme(
      displaySmall: baseText.copyWith(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineMedium: baseText.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: baseText.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
      titleMedium: baseText.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      bodyMedium: baseText.copyWith(fontSize: 14, color: OpsColors.textSecondary, height: 1.4),
      bodySmall: baseText.copyWith(fontSize: 12, color: OpsColors.textMuted, height: 1.35),
      labelLarge: baseText.copyWith(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.2),
    ),
    cardTheme: CardThemeData(
      color: OpsColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: OpsColors.border),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: OpsColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: OpsColors.textPrimary,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: OpsColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: OpsColors.surfaceElevated,
      contentTextStyle: const TextStyle(fontFamily: 'Inter', color: OpsColors.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

const monoStyle = TextStyle(
  fontFamily: 'JetBrainsMono',
  fontSize: 12.5,
  height: 1.45,
  color: OpsColors.textPrimary,
);

Color moduleAccent(String mod) => switch (mod) {
      'linux' => OpsColors.emerald,
      'services' => OpsColors.cyan,
      'git' => const Color(0xFFF97316),
      'networking' => OpsColors.amber,
      'security' => const Color(0xFFF43F5E),
      'docker' => OpsColors.violet,
      'cloud' => const Color(0xFF38BDF8),
      'iac' => const Color(0xFF818CF8),
      'cicd' => OpsColors.rose,
      'k8s' => const Color(0xFF60A5FA),
      'obs' => const Color(0xFF2DD4BF),
      'sre' => const Color(0xFF2DD4BF),
      'code' => const Color(0xFFA3E635),
      'db' => const Color(0xFFFBBF24),
      _ => OpsColors.emerald,
    };

IconData moduleGlyph(String mod) => switch (mod) {
      'linux' => Icons.terminal_rounded,
      'services' => Icons.settings_suggest_rounded,
      'git' => Icons.call_split_rounded,
      'networking' => Icons.lan_rounded,
      'security' => Icons.shield_rounded,
      'docker' => Icons.inventory_2_rounded,
      'cloud' => Icons.cloud_rounded,
      'iac' => Icons.layers_rounded,
      'cicd' => Icons.rocket_launch_rounded,
      'k8s' => Icons.hub_rounded,
      'obs' => Icons.monitor_heart_rounded,
      'sre' => Icons.monitor_heart_rounded,
      'code' => Icons.code_rounded,
      'db' => Icons.storage_rounded,
      _ => Icons.code_rounded,
    };

BoxDecoration glassOpsCard({Color? accent, double radius = 18}) {
  final borderCol = accent != null ? accent.withValues(alpha: 0.36) : OpsColors.border;
  return BoxDecoration(
    gradient: LinearGradient(
      colors: [
        accent != null ? accent.withValues(alpha: 0.08) : const Color(0xFF131D28),
        OpsColors.surface,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderCol, width: 1.1),
    boxShadow: accent != null
        ? [
            BoxShadow(
              color: accent.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ]
        : const [],
  );
}
