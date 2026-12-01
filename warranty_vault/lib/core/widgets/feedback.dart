import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Snackbar + confirmation dialog helpers. All copy is user-safe; technical
/// failure details are never surfaced (docs/09).
class WvSnackbar {
  const WvSnackbar._();

  static void show(BuildContext context, String message, {IconData? icon}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: Colors.white70),
                const SizedBox(width: 10),
              ],
              Expanded(child: Text(message)),
            ],
          ),
          duration: const Duration(milliseconds: 2600),
        ),
      );
  }

  static void error(BuildContext context, String message) =>
      show(context, message, icon: Icons.error_outline);
}

/// Confirmation dialog used for destructive actions (delete product, etc.).
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final c = context.colors;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel, style: TextStyle(color: c.textSecondary)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: destructive ? c.danger : c.accent,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
