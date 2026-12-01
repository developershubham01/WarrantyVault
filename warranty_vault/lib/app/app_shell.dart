import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_spacing.dart';
import '../app/theme/app_typography.dart';
import '../core/services/connectivity_service.dart';
import '../core/widgets/states.dart';

/// Bottom navigation shell (docs/03): Home, Vault, Activity, Profile +
/// a prominent Add action. Four destinations with a center FAB to avoid
/// overcrowding on compact devices.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity =
        ref.watch(connectivityStreamProvider).value ??
        ConnectivityStatus.unknown;
    final offline = connectivity == ConnectivityStatus.offline;

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: shell),
          if (offline) const OfflineBanner(),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _AddFab(onTap: () => context.push('/products/new')),
      bottomNavigationBar: _BottomBar(
        currentIndex: shell.currentIndex,
        onTap: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

class _AddFab extends StatelessWidget {
  const _AddFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Add product',
      child: Material(
        color: c.accent,
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        shadowColor: c.textPrimary.withValues(alpha: 0.25),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.add_rounded, color: c.accentOnAccent, size: 28),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              const Spacer(),
              _NavItem(
                icon: Icons.space_dashboard_outlined,
                activeIcon: Icons.space_dashboard,
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              const Spacer(),
              _NavItem(
                icon: Icons.inventory_2_outlined,
                activeIcon: Icons.inventory_2,
                label: 'Vault',
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              const Spacer(),
              const SizedBox(width: 56), // FAB notch
              const Spacer(),
              _NavItem(
                icon: Icons.notifications_outlined,
                activeIcon: Icons.notifications,
                label: 'Activity',
                selected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              const Spacer(),
              _NavItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profile',
                selected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.accent : c.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 64,
          height: AppSpacing.minTarget,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, color: color, size: 23),
              const SizedBox(height: 3),
              Text(
                label,
                style: AppTypography.caption(color).copyWith(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
