import 'package:flutter/material.dart';

/// Semantic color tokens (docs/04 "Suggested palette").
///
/// Widgets must reference these tokens — never hardcode hex values.
@immutable
class AppColors {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.accentOnAccent,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.border,
    required this.overlayScrim,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color accentOnAccent;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color border;
  final Color overlayScrim;

  /// Light theme palette (docs/04).
  static const AppColors light = AppColors(
    background: Color(0xFFF6F5F1),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFECEBE5),
    textPrimary: Color(0xFF172126),
    textSecondary: Color(0xFF667176),
    accent: Color(0xFF176B62),
    accentSoft: Color(0xFFDDEDE8),
    accentOnAccent: Color(0xFFFFFFFF),
    warning: Color(0xFFB8752D),
    warningSoft: Color(0xFFF6EADB),
    danger: Color(0xFFB94B4B),
    dangerSoft: Color(0xFFF7E4E2),
    border: Color(0xFFE2E1DA),
    overlayScrim: Color(0x8A172126),
  );

  /// Dark theme palette (docs/04).
  static const AppColors dark = AppColors(
    background: Color(0xFF111416),
    surface: Color(0xFF1A2023),
    surfaceMuted: Color(0xFF242C30),
    textPrimary: Color(0xFFF2F4F1),
    textSecondary: Color(0xFFA8B1B2),
    accent: Color(0xFF73C9B5),
    accentSoft: Color(0xFF203D38),
    accentOnAccent: Color(0xFF10201D),
    warning: Color(0xFFE8B36E),
    warningSoft: Color(0xFF3A2E1E),
    danger: Color(0xFFF08C87),
    dangerSoft: Color(0xFF3B2423),
    border: Color(0xFF30393C),
    overlayScrim: Color(0xB2111416),
  );

  StatusColors statusFor(Brightness brightness) =>
      brightness == Brightness.light
      ? const StatusColors(
          active: Color(0xFF176B62),
          activeSoft: Color(0xFFDDEDE8),
          expiring: Color(0xFFB8752D),
          expiringSoft: Color(0xFFF6EADB),
          expired: Color(0xFFB94B4B),
          expiredSoft: Color(0xFFF7E4E2),
          none: Color(0xFF667176),
          noneSoft: Color(0xFFECEBE5),
          review: Color(0xFF8A6420),
          reviewSoft: Color(0xFFF3E8D3),
        )
      : const StatusColors(
          active: Color(0xFF73C9B5),
          activeSoft: Color(0xFF203D38),
          expiring: Color(0xFFE8B36E),
          expiringSoft: Color(0xFF3A2E1E),
          expired: Color(0xFFF08C87),
          expiredSoft: Color(0xFF3B2423),
          none: Color(0xFFA8B1B2),
          noneSoft: Color(0xFF242C30),
          review: Color(0xFFD8B36A),
          reviewSoft: Color(0xFF332B1C),
        );
}

/// Status colors are a semantic slice of the palette (docs/04 status pill).
@immutable
class StatusColors {
  const StatusColors({
    required this.active,
    required this.activeSoft,
    required this.expiring,
    required this.expiringSoft,
    required this.expired,
    required this.expiredSoft,
    required this.none,
    required this.noneSoft,
    required this.review,
    required this.reviewSoft,
  });

  final Color active;
  final Color activeSoft;
  final Color expiring;
  final Color expiringSoft;
  final Color expired;
  final Color expiredSoft;
  final Color none;
  final Color noneSoft;
  final Color review;
  final Color reviewSoft;
}

/// Theme accessors used across widgets.
extension AppColorsExtension on BuildContext {
  AppColors get colors {
    final brightness = Theme.of(this).brightness;
    return brightness == Brightness.light ? AppColors.light : AppColors.dark;
  }

  StatusColors get statusColors => colors.statusFor(Theme.of(this).brightness);
}
