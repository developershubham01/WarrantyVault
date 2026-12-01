import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../auth/presentation/auth_controller.dart';

/// Account deletion flow (docs/09): explain → confirm → delete → sign out.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmText = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _confirmText.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_confirmText.text.trim().toUpperCase() != 'DELETE') {
      WvSnackbar.error(context, 'Type DELETE to confirm.');
      return;
    }
    // Final confirmation dialog.
    final go = await confirmAction(
      context,
      title: 'Delete account permanently?',
      message:
          'All products, documents and history will be deleted from the '
          'servers and this device. This cannot be undone.',
      confirmLabel: 'Delete everything',
      destructive: true,
    );
    if (!go) return;

    setState(() => _busy = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .deleteAccount();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      WvSnackbar.error(context, error);
      return;
    }
    context.go('/sign-in');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Delete account')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          WvCard(
            color: c.dangerSoft,
            borderColor: Colors.transparent,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_outlined, color: c.danger, size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'This permanently deletes:\n\n'
                    '• Your account and profile\n'
                    '• All products and warranty records\n'
                    '• All uploaded documents (invoices, cards, receipts)\n'
                    '• Service history and reminder preferences\n'
                    '• Active subscriptions are cancelled at the store',
                    style: AppTypography.body(c.textPrimary)
                        .copyWith(fontSize: 14, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Type DELETE to confirm',
            style: AppTypography.label(c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _confirmText,
            style: AppTypography.numeric(c.textPrimary, fontSize: 16),
            decoration: const InputDecoration(hintText: 'DELETE'),
          ),
          const SizedBox(height: AppSpacing.xl),
          WvButton(
            label: 'Permanently delete my account',
            danger: true,
            isLoading: _busy,
            onPressed: _delete,
          ),
          const SizedBox(height: AppSpacing.md),
          WvButton(
            label: 'Keep my account',
            variant: WvButtonVariant.subtle,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
