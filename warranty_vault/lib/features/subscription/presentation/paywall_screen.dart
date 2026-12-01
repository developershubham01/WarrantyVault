import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/config/app_config.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/wv_button.dart';
import '../../../core/widgets/wv_card.dart';
import '../../../shared/models/user_profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../logic/entitlement_service.dart';

/// Paywall + subscription management (docs/10: Plus ₹99/mo or ₹799/yr test
/// prices). Shows current status when already subscribed.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  List<ProductDetails> _plans = const [];
  bool _loadingPlans = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    // No cloud project → no store connection (also keeps tests/headless clean).
    if (!AppConfig.cloudConfigured) {
      if (mounted) setState(() => _loadingPlans = false);
      return;
    }
    final plans = await ref.read(entitlementServiceProvider).loadPlans();
    if (!mounted) return;
    setState(() {
      _plans = plans;
      _loadingPlans = false;
    });
  }

  Future<void> _buy(ProductDetails plan) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final res = await ref.read(entitlementServiceProvider).buy(plan);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      onFailure: (f) => WvSnackbar.error(context, f.userMessage),
      onSuccess: (_) => WvSnackbar.show(
        context,
        'Complete the purchase in the store dialog — verification is automatic.',
        icon: Icons.workspace_premium_outlined,
      ),
    );
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final res = await ref.read(entitlementServiceProvider).restore();
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      onFailure: (f) => WvSnackbar.error(context, f.userMessage),
      onSuccess: (_) =>
          WvSnackbar.show(context, 'Checking the store for past purchases…'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entitlement = ref.watch(entitlementProvider);
    final isPlus = entitlement.isPlus;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(isPlus ? 'Subscription' : 'WarrantyVault Plus'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          40,
        ),
        children: [
          if (isPlus) ...[
            WvCard(
              color: c.accentSoft,
              borderColor: Colors.transparent,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(size: 44),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    entitlement.planLabel,
                    style: AppTypography.screenTitle(c.accent)
                        .copyWith(fontSize: 21),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Active — renews ${_renewalLabel(entitlement)}. Manage or '
                    'cancel in your store account settings.',
                    style: AppTypography.body(c.textPrimary)
                        .copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
          if (!isPlus) ...[
            Text(
              'Everything in the free plan, plus the room to protect everything you own.',
              style: AppTypography.body(c.textSecondary).copyWith(fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          Text(
            'What Plus includes',
            style: AppTypography.sectionTitle(c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (icon, title, sub) in const [
            (
              Icons.inventory_outlined,
              'Unlimited products',
              'Free keeps 15 — Plus removes the limit.',
            ),
            (
              Icons.cloud_outlined,
              '10 GB document storage',
              'Room for every invoice and card you own.',
            ),
            (
              Icons.document_scanner_outlined,
              'OCR receipt capture',
              'Snap receipts; confirm the details in seconds.',
            ),
            (
              Icons.folder_zip_outlined,
              'Advanced exports',
              'Full archives with document files.',
            ),
            (
              Icons.alarm_add_outlined,
              'Unlimited reminder schedules',
              'As many lead times per product as you like.',
            ),
            (
              Icons.support_agent_outlined,
              'Priority support',
              'Faster answers when something breaks.',
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: c.accent),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.bodyStrong(c.textPrimary)
                              .copyWith(fontSize: 14.5),
                        ),
                        Text(
                          sub,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          if (!isPlus) ...[
            const SizedBox(height: AppSpacing.xl),
            if (_loadingPlans)
              const Center(child: CircularProgressIndicator())
            else if (_plans.isEmpty)
              WvCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 28,
                      color: c.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppConfig.cloudConfigured
                          ? 'Store products could not be loaded on this build. '
                                'Billing works in store-installed builds.'
                          : 'Configure your Supabase project and store billing to '
                                'enable Plus in this build.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body(c.textSecondary)
                          .copyWith(fontSize: 13.5),
                    ),
                  ],
                ),
              )
            else
              for (final plan in _plans)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: WvCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.id == AppConfig.plusYearlyId
                                    ? 'Plus · Yearly'
                                    : 'Plus · Monthly',
                                style: AppTypography.bodyStrong(c.textPrimary)
                                    .copyWith(fontSize: 15),
                              ),
                              Text(
                                plan.id == AppConfig.plusYearlyId
                                    ? 'Two months free vs monthly'
                                    : 'Cancel anytime',
                                style: AppTypography.caption(c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          plan.price,
                          style: AppTypography.numeric(
                            c.textPrimary,
                            fontSize: 17,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        SizedBox(
                          width: 108,
                          child: WvButton(
                            label: 'Subscribe',
                            isLoading: _busy,
                            onPressed: () => _buy(plan),
                            expand: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: AppSpacing.md),
            WvButton(
              label: 'Restore purchases',
              variant: WvButtonVariant.outlined,
              isLoading: _busy,
              onPressed: _restore,
            ),
            if (_message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(_message!, style: AppTypography.caption(c.textSecondary)),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Subscriptions renew automatically until cancelled in your store '
              'account. Prices are test prices for validation (₹99/month, '
              '₹799/year) — confirm market pricing before launch.',
              style: AppTypography.caption(c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  String _renewalLabel(SubscriptionEntitlement entitlement) {
    final end = entitlement.currentPeriodEnd;
    if (end == null) return 'soon';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${end.day} ${months[end.month - 1]} ${end.year}';
  }
}
