import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/wv_card.dart';

/// Add method sheet (docs/04 signature component #6): manual, scan, upload.
/// Every path leads to a real, working flow — no dead options.
void showAddMethodSheet(BuildContext context) {
  final c = context.colors;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add a product',
              style: AppTypography.screenTitle(c.textPrimary)
                  .copyWith(fontSize: 21),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Start with what you have — you can complete the rest later.',
              style: AppTypography.body(c.textSecondary)
                  .copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: AppSpacing.xl),
            _MethodTile(
              icon: Icons.edit_note_outlined,
              title: 'Enter manually',
              subtitle: 'Type the details you know. Takes under a minute.',
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push('/products/new');
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _MethodTile(
              icon: Icons.document_scanner_outlined,
              title: 'Scan a receipt',
              subtitle:
                  'We suggest fields from the photo — you confirm each one.',
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push('/scan');
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _MethodTile(
              icon: Icons.upload_file_outlined,
              title: 'Upload a document',
              subtitle: 'Attach an invoice or warranty card from your files.',
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push('/products/new');
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 22, color: c.accent),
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
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.caption(c.textSecondary)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: c.textSecondary, size: 20),
        ],
      ),
    );
  }
}
