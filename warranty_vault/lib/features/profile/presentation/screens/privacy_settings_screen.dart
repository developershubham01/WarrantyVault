import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/wv_card.dart';

/// Privacy & security summary (docs/09 privacy UX).
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Privacy & security')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          _Item(
            icon: Icons.lock_outline,
            title: 'Private by default',
            body:
                'Your documents live in private, encrypted-at-rest storage. '
                'Nobody — including us — can read them without your account. '
                'Every record is protected by row-level security bound to your user id.',
          ),
          _Item(
            icon: Icons.link_off,
            title: 'Short-lived access links',
            body:
                'When you preview or share a document, the app requests a signed '
                'link that expires within minutes. Links cannot be reused later.',
          ),
          _Item(
            icon: Icons.camera_alt_outlined,
            title: 'Permissions are purposeful',
            body:
                'Camera is used only when you scan a receipt. Notifications only '
                'for warranty reminders. We never request contacts, location, or '
                'microphone.',
          ),
          _Item(
            icon: Icons.document_scanner_outlined,
            title: 'OCR runs on your device',
            body:
                'Receipt text recognition happens on-device. Invoice text is '
                'never sent to analytics or third-party services.',
          ),
          _Item(
            icon: Icons.delete_sweep_outlined,
            title: 'Deletion is real',
            body:
                'Account deletion removes your database records and storage '
                'objects server-side, then revokes your sessions. See Profile → '
                'Delete account.',
          ),
          const SizedBox(height: AppSpacing.lg),
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Questions about your data? Contact support — details on the '
              'Terms & policy page.',
              style: AppTypography.caption(c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: WvCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: c.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: c.accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyStrong(c.textPrimary)
                        .copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: AppTypography.caption(c.textSecondary)
                        .copyWith(height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
