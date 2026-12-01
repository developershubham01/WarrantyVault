import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Primary button with pressed-scale feedback (docs/04 motion: subtle).
class WvButton extends StatelessWidget {
  const WvButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.leading,
    this.variant = WvButtonVariant.filled,
    this.danger = false,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final WvButtonVariant variant;
  final bool danger;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !isLoading;

    final Color bg = danger
        ? c.dangerSoft
        : switch (variant) {
            WvButtonVariant.filled => c.accent,
            WvButtonVariant.outlined => Colors.transparent,
            WvButtonVariant.subtle => c.surfaceMuted,
          };
    final Color fg = danger
        ? c.danger
        : switch (variant) {
            WvButtonVariant.filled => c.accentOnAccent,
            WvButtonVariant.outlined => c.textPrimary,
            WvButtonVariant.subtle => c.textPrimary,
          };

    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(fg),
              ),
            ),
          )
        else if (leading != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: leading!,
          )
        else if (icon != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Icon(icon, size: 19, color: fg),
          ),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.label(fg).copyWith(fontSize: 15),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      label: label,
      child: AnimatedScale(
        scale: enabled ? 1.0 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
            child: Container(
              height: AppSpacing.minTarget,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              decoration: (variant == WvButtonVariant.outlined)
                  ? ShapeDecoration(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.controlRadius,
                        ),
                        side: BorderSide(
                          color: danger
                              ? c.danger.withValues(alpha: 0.5)
                              : c.border,
                        ),
                      ),
                    )
                  : null,
              alignment: Alignment.center,
              child: expand
                  ? SizedBox(
                      width: double.infinity,
                      child: Center(child: child),
                    )
                  : child,
            ),
          ),
        ),
      ),
    );
  }
}

enum WvButtonVariant { filled, outlined, subtle }

/// Compact icon button that always meets the 48 dp target (docs/04).
class WvIconButton extends StatelessWidget {
  const WvIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
        color: color ?? context.colors.textPrimary,
        splashRadius: 24,
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTarget,
          minHeight: AppSpacing.minTarget,
        ),
      ),
    );
  }
}
