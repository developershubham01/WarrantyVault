import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/sync_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_text_field.dart';
import '../../../auth/presentation/auth_controller.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  bool _loaded = false;
  bool _busy = false;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final profile = await ref.read(syncDaoProvider).profile(userId);
    if (!mounted) return;
    setState(() {
      _userId = userId;
      _name.text = profile?.displayName ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    if (_userId == null) return;
    setState(() => _busy = true);
    final existing = await ref.read(syncDaoProvider).profile(_userId!);
    final row = existing == null
        ? Profile(
            id: _userId!,
            displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
            preferredCurrency: 'INR',
            dateFormat: 'dd MMM yyyy',
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          )
        : Profile(
            id: existing.id,
            displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
            avatarPath: existing.avatarPath,
            preferredCurrency: existing.preferredCurrency,
            dateFormat: existing.dateFormat,
            email: existing.email,
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
    await ref.read(syncDaoProvider).upsertProfile(row);
    if (!mounted) return;
    setState(() => _busy = false);
    WvSnackbar.show(
      context,
      'Profile updated',
      icon: Icons.check_circle_outline,
    );
    context.pop();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Edit profile')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: AppSpacing.page,
              children: [
                WvTextField(
                  controller: _name,
                  label: 'Display name',
                  hint: auth.isGuest ? 'Guest' : 'How should we greet you?',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (auth.email != null)
                  WvTextField(
                    controller: TextEditingController(text: auth.email!),
                    label: 'Email',
                    enabled: false,
                    helperText: 'Account email cannot be changed here',
                  ),
                const SizedBox(height: AppSpacing.xl),
                WvButton(label: 'Save', isLoading: _busy, onPressed: _save),
              ],
            ),
    );
  }
}
