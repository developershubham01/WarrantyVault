import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/wv_card.dart';
import '../theme_controller.dart';

/// Appearance (docs/02.G): system/light/dark with live preview chips.
class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final mode = ref.watch(themeControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            'WarrantyVault follows a warm, editorial look designed for both '
            'bright kitchens and dim living rooms.',
            style: AppTypography.body(c.textSecondary).copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: AppSpacing.xl),
          for (final option in [
            (ThemeMode.system, 'Follow system', Icons.brightness_auto_outlined),
            (ThemeMode.light, 'Light', Icons.light_mode_outlined),
            (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: WvCard(
                onTap: () => ref
                    .read(themeControllerProvider.notifier)
                    .setMode(option.$1),
                color: mode == option.$1 ? c.accentSoft : null,
                borderColor: mode == option.$1 ? Colors.transparent : null,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(
                      option.$3,
                      size: 21,
                      color: mode == option.$1 ? c.accent : c.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        option.$2,
                        style: AppTypography.bodyStrong(
                          mode == option.$1 ? c.accent : c.textPrimary,
                        ).copyWith(fontSize: 14.5),
                      ),
                    ),
                    if (mode == option.$1)
                      Icon(Icons.check_circle, size: 20, color: c.accent),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
