import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// The standard content card: surface fill, hairline border, 20px radius.
///
/// docs/04: subtle borders carry structure — no shadows/gradients.
class WvCard extends StatelessWidget {
  const WvCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AppSpacing.cardPadding,
    this.color,
    this.borderColor,
    this.radius,
    this.margin,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double? radius;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius ?? AppSpacing.cardRadius),
      side: BorderSide(color: borderColor ?? c.border),
    );

    final content = Material(
      color: color ?? c.surface,
      borderRadius: BorderRadius.circular(radius ?? AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius ?? AppSpacing.cardRadius),
        child: Padding(padding: padding, child: child),
      ),
    );

    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape),
      child: content,
    );
  }
}

/// Section header with optional trailing action (docs/04 hierarchy).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.sectionTitle(c.textPrimary).size16(c),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                minimumSize: const Size(
                  AppSpacing.minTarget,
                  AppSpacing.minTarget,
                ),
              ),
              child: Text(actionLabel!, style: AppTypography.label(c.accent)),
            ),
        ],
      ),
    );
  }
}

extension _SizeX on TextStyle {
  TextStyle size16(AppColors c) => copyWith(fontSize: 16.5);
}
