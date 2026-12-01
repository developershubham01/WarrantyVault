import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../export/data/export_service.dart';

/// Export data (docs/02.G, docs/09): CSV, JSON, full archive with files.
class ExportDataScreen extends ConsumerWidget {
  const ExportDataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Export my data')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            'Your records are yours. Export product metadata as CSV or JSON, '
            'or take a full archive including document files you have on this '
            'device.',
            style: AppTypography.body(c.textSecondary).copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: AppSpacing.xl),
          _ExportCard(
            icon: Icons.table_chart_outlined,
            title: 'Spreadsheet (CSV)',
            subtitle: 'Products and service history, opens in Excel or Sheets.',
            onExport: userId == null
                ? null
                : () async {
                    final file = await ref
                        .read(exportServiceProvider)
                        .buildCsv(userId);
                    await ref.read(exportServiceProvider).share(file);
                  },
          ),
          const SizedBox(height: AppSpacing.md),
          _ExportCard(
            icon: Icons.data_object_outlined,
            title: 'Machine-readable (JSON)',
            subtitle: 'Complete structured copy for backups or moving data.',
            onExport: userId == null
                ? null
                : () async {
                    final file = await ref
                        .read(exportServiceProvider)
                        .buildJson(userId);
                    await ref.read(exportServiceProvider).share(file);
                  },
          ),
          const SizedBox(height: AppSpacing.md),
          _ExportCard(
            icon: Icons.folder_zip_outlined,
            title: 'Full archive (ZIP)',
            subtitle: 'CSV + JSON + every document cached on this device.',
            onExport: userId == null
                ? null
                : () async {
                    final file = await ref
                        .read(exportServiceProvider)
                        .buildFullArchive(userId);
                    await ref.read(exportServiceProvider).share(file);
                  },
          ),
          const SizedBox(height: AppSpacing.xl),
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 17, color: c.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Exports are created on your device and shared only through '
                    'the share sheet you choose. Nothing is uploaded.',
                    style: AppTypography.caption(c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onExport,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      onTap: onExport,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: c.accent),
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
          Icon(Icons.chevron_right, size: 20, color: c.textSecondary),
        ],
      ),
    );
  }
}
