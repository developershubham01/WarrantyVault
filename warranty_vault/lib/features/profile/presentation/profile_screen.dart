import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/config/app_config.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/wv_button.dart';
import '../../../core/widgets/wv_card.dart';
import '../../auth/presentation/auth_controller.dart';

/// Profile / settings root (docs/02.G).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted)
        setState(() => _version = '${info.version} (${info.buildNumber})');
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Profile', style: AppTypography.screenTitle(c.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 40),
        children: [
          // Account card
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person_outline, color: c.accent, size: 26),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.isGuest
                            ? 'Guest vault'
                            : (auth.email ?? 'Signed in'),
                        style: AppTypography.bodyStrong(c.textPrimary)
                            .copyWith(fontSize: 15.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        auth.isGuest
                            ? 'Data stays on this device — create an account to sync'
                            : 'Vault synced to your account',
                        style: AppTypography.caption(c.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (auth.isGuest)
                  WvIconButton(
                    icon: Icons.sync_alt,
                    tooltip: 'Create account to sync',
                    onPressed: () => context.push('/sign-up'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          SectionHeader(title: 'Account & data'),
          _Group(
            children: [
              _Row(
                icon: Icons.person_outline,
                label: 'Edit profile',
                onTap: () => context.push('/profile/edit'),
              ),
              _Row(
                icon: Icons.workspace_premium_outlined,
                label: 'Subscription',
                onTap: () => context.push('/profile/subscription'),
              ),
              _Row(
                icon: Icons.download_outlined,
                label: 'Export my data',
                onTap: () => context.push('/profile/export'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          SectionHeader(title: 'Preferences'),
          _Group(
            children: [
              _Row(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                onTap: () => context.push('/profile/notifications'),
              ),
              _Row(
                icon: Icons.palette_outlined,
                label: 'Appearance',
                onTap: () => context.push('/profile/appearance'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          SectionHeader(title: 'Privacy & legal'),
          _Group(
            children: [
              _Row(
                icon: Icons.shield_outlined,
                label: 'Privacy & security',
                onTap: () => context.push('/profile/privacy'),
              ),
              _Row(
                icon: Icons.description_outlined,
                label: 'Terms & privacy policy',
                onTap: () => context.push('/profile/legal'),
              ),
              if (auth.isAuthenticated)
                _Row(
                  icon: Icons.delete_outline,
                  label: 'Delete account',
                  danger: true,
                  onTap: () => context.push('/profile/delete-account'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxxl),
          Center(
            child: Column(
              children: [
                const BrandMark(size: 34, showWordmark: true),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Version $_version${AppConfig.cloudConfigured ? '' : ' · offline build'}',
                  style: AppTypography.caption(c.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextButton(
                  onPressed: () => _signOut(context),
                  child: Text(
                    auth.isGuest ? 'Leave demo mode' : 'Sign out',
                    style: AppTypography.label(c.danger).copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final auth = ref.read(authControllerProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(auth.isGuest ? 'Leave demo mode?' : 'Sign out?'),
        content: Text(
          auth.isGuest
              ? 'Products saved in this demo will be removed from this device.'
              : 'Your data stays safely in the cloud. Sign out clears it from '
                    'this device and re-syncs next time you sign in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(auth.isGuest ? 'Leave' : 'Sign out'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) context.go('/sign-in');
    }
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        title,
        style: AppTypography.sectionTitle(context.colors.textPrimary),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return WvCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xs,
        horizontal: AppSpacing.md,
      ),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(indent: 46),
            child,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: AppSpacing.minTarget,
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.sm),
            Icon(icon, size: 20, color: danger ? c.danger : c.textSecondary),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                label,
                style: AppTypography.body(c.textPrimary)
                    .copyWith(fontSize: 14.5, color: danger ? c.danger : null),
              ),
            ),
            Icon(Icons.chevron_right, size: 19, color: c.textSecondary),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}
