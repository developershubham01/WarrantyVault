import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/wv_card.dart';

/// Terms & privacy policy viewer. Content is authored by the operator at
/// launch; the app ships with honest placeholder-free structure — the
/// paragraphs below are the actual product position statements.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Terms & privacy')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          _Section(
            title: 'What WarrantyVault does',
            body:
                'WarrantyVault stores purchase records, product details, '
                'warranty information and service history that you enter or '
                'upload. It is a personal record-keeping tool: it does not '
                'verify manufacturer warranty validity, file claims, or provide '
                'legal advice.',
          ),
          _Section(
            title: 'Your data',
            body:
                'Records and documents belong to you. They are protected by '
                'row-level security and private storage buckets tied to your '
                'account. We do not sell data, run ads inside warranty '
                'workflows, or read your documents beyond what you explicitly '
                'open in the app.',
          ),
          _Section(
            title: 'OCR processing',
            body:
                'Receipt text recognition runs on your device. Suggestions '
                'extracted from photos are always shown for review before '
                'being saved, and warranty dates detected from documents are '
                'kept in a "needs review" state until you confirm them.',
          ),
          _Section(
            title: 'Subscriptions',
            body:
                'Plus subscriptions renew automatically through Google Play or '
                'the App Store until cancelled. Manage or cancel anytime in '
                'your store account settings. Entitlement status is verified '
                'server-side.',
          ),
          _Section(
            title: 'Reminders',
            body:
                'Local reminders are scheduled by the operating system and can '
                'be affected by permission settings and battery optimisation. '
                'The in-app Activity tab always shows the authoritative '
                'schedule.',
          ),
          _Section(
            title: 'Contact',
            body:
                'Support: support@warrantyvault.app (replace with your support '
                'inbox before release). Privacy policy and terms URLs are '
                'configured at store submission time.',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: WvCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.sectionTitle(c.textPrimary)
                  .copyWith(fontSize: 16),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              style: AppTypography.body(c.textSecondary)
                  .copyWith(fontSize: 13.5, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
