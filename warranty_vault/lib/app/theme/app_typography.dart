import 'package:flutter/material.dart';

/// Type scale (docs/04): display 28–34 semibold, screen title 24–28,
/// section title 16–18, body 14–16, caption 12–13.
///
/// All text uses the bundled Inter family; numeric data uses tabular figures
/// via [WvTextStyles.tabular].
@immutable
class AppTypography {
  const AppTypography._();

  static const String family = 'Inter';

  static TextStyle display(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 1.16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.6,
    color: color,
  );

  static TextStyle screenTitle(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    color: color,
  );

  static TextStyle sectionTitle(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 16.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: color,
  );

  static TextStyle body(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle bodyStrong(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle caption(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 12.5,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle label(Color color) => TextStyle(
    fontFamily: family,
    fontSize: 13.5,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: color,
  );

  /// Date/price text: same metrics as body but with tabular figures so lists
  /// align (docs/04 "numeric dates and prices use tabular figures").
  static TextStyle numeric(
    Color color, {
    double? fontSize,
    FontWeight? weight,
  }) => TextStyle(
    fontFamily: family,
    fontSize: fontSize ?? 15,
    height: 1.35,
    fontWeight: weight ?? FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color,
  );
}
