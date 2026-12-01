import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/activity/presentation/activity_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/documents/presentation/document_viewer_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/products/presentation/add_product/add_product_screen.dart';
import '../../features/products/presentation/product_detail/product_detail_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/screens/appearance_settings_screen.dart';
import '../../features/profile/presentation/screens/delete_account_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/export_data_screen.dart';
import '../../features/profile/presentation/screens/legal_screen.dart';
import '../../features/profile/presentation/screens/notification_settings_screen.dart';
import '../../features/profile/presentation/screens/privacy_settings_screen.dart';
import '../../features/scanner/presentation/scan_flow_screen.dart';
import '../../features/scanner/presentation/review_scan_screen.dart';
import '../../features/subscription/presentation/paywall_screen.dart';
import '../../features/vault/presentation/vault_screen.dart';
import '../core/services/push_notification_service.dart' show RouterKeys;
import 'app_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = RouterKeys.rootNavigatorKey;

/// Route contract (docs/05).
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final mode = auth.mode;
      final loggingIn =
          state.matchedLocation.startsWith('/sign-') ||
          state.matchedLocation.startsWith('/auth') ||
          state.matchedLocation == '/forgot-password' ||
          state.matchedLocation == '/onboarding' ||
          state.matchedLocation == '/splash';

      if (mode == AuthMode.unknown) return null; // splash decides
      if (mode == AuthMode.signedOut) {
        return loggingIn ? null : '/sign-in';
      }
      // Authenticated: keep users out of auth screens.
      if (loggingIn) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Authenticated app shell with 4-tab bottom navigation (docs/03).
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vault',
                builder: (context, state) => const VaultScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (context, state) =>
                        const NotificationSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'appearance',
                    builder: (context, state) =>
                        const AppearanceSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'subscription',
                    builder: (context, state) => const PaywallScreen(),
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (context, state) => const PrivacySettingsScreen(),
                  ),
                  GoRoute(
                    path: 'export',
                    builder: (context, state) => const ExportDataScreen(),
                  ),
                  GoRoute(
                    path: 'delete-account',
                    builder: (context, state) => const DeleteAccountScreen(),
                  ),
                  GoRoute(
                    path: 'legal',
                    builder: (context, state) => const LegalScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Full-screen flows outside the shell.
      GoRoute(
        path: '/products/new',
        builder: (context, state) {
          final prefill = state.extra is Map<String, dynamic>
              ? state.extra! as Map<String, dynamic>
              : const <String, dynamic>{};
          return AddProductScreen(prefill: prefill);
        },
      ),
      GoRoute(
        path: '/products/:id',
        builder: (context, state) =>
            ProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/products/:id/edit',
        builder: (context, state) =>
            AddProductScreen(editProductId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/documents/:id',
        builder: (context, state) =>
            DocumentViewerScreen(documentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/scan',
        builder: (context, state) => const ScanFlowScreen(),
      ),
      GoRoute(
        path: '/scan/review',
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map<String, dynamic>) {
            return ScanReviewScreen(
              imagePath: extra['imagePath'] as String?,
              pickFromGallery: extra['gallery'] as bool? ?? false,
            );
          }
          return const ScanReviewScreen(pickFromGallery: true);
        },
      ),
    ],
  );
});
