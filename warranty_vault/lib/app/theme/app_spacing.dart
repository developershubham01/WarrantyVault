import 'package:flutter/material.dart';

/// 4 px base spacing scale (docs/04): 4, 8, 12, 16, 20, 24, 32.
@immutable
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Horizontal page padding used by every screen.
  static const EdgeInsets pageH = EdgeInsets.symmetric(horizontal: 20);

  /// Screen-level vertical rhythm: content starts 16 below the app bar row
  /// and 24 above the bottom.
  static const EdgeInsets page = EdgeInsets.fromLTRB(xl, lg, xl, xxl);

  /// Card internal padding.
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  /// Default radius for cards (docs/04: 18–24).
  static const double cardRadius = 20;

  /// Radius for inputs and buttons (docs/04: 14–18).
  static const double controlRadius = 15;

  /// Small radius for chips/pills.
  static const double pillRadius = 100;

  /// Minimum interactive target size (docs/04 accessibility: 48 dp).
  static const double minTarget = 48;
}
