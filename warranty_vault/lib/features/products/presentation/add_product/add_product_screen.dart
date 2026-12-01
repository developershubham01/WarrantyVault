import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/wv_date.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../core/widgets/wv_text_field.dart';
import '../../../../shared/models/enums.dart';
import '../../../../shared/models/product.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../data/product_repository.dart';
import 'product_form_state.dart';

/// Add/Edit flow (docs/03): details → purchase → warranty → review.
/// Partial saves are allowed; incomplete fields are marked "Add later".
class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({
    super.key,
    this.editProductId,
    this.prefill = const {},
  });

  final String? editProductId;
  final Map<String, dynamic> prefill;

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _serial = TextEditingController();
  final _price = TextEditingController();
  final _seller = TextEditingController();
  final _warrantyProvider = TextEditingController();
  final _notes = TextEditingController();

  ProductCategory? _category;
  DateTime? _purchaseDate;
  DateTime? _warrantyStart;
  DateTime? _warrantyEnd;
  WarrantyType? _warrantyType;
  bool _datesConfirmed = true;

  Product? _existing;
  int _step = 0;
  bool _busy = false;
  bool _initialized = false;

  static const _steps = ['Product', 'Purchase', 'Warranty', 'Review'];

  @override
  void initState() {
    super.initState();
    _hydrateFromPrefill();
  }

  Future<void> _hydrateFromPrefill() async {
    // Edit mode loads the record once.
    final editId = widget.editProductId;
    if (editId != null) {
      final existing = await ref
          .read(productRepositoryProvider)
          .getById(editId);
      if (existing == null) {
        if (mounted) {
          WvSnackbar.error(context, 'That product no longer exists.');
          context.pop();
        }
        return;
      }
      _existing = existing;
      final f = ProductFormState.fromProduct(existing);
      _name.text = f.name;
      _brand.text = f.brand ?? '';
      _model.text = f.modelNumber ?? '';
      _serial.text = f.serialNumber ?? '';
      _price.text = f.purchasePrice?.toStringAsFixed(2) ?? '';
      _seller.text = f.sellerName ?? '';
      _warrantyProvider.text = f.warrantyProvider ?? '';
      _notes.text = f.notes ?? '';
      _category = f.category;
      _purchaseDate = f.purchaseDate;
      _warrantyStart = f.warrantyStartDate;
      _warrantyEnd = f.warrantyEndDate;
      _warrantyType = f.warrantyType;
      _datesConfirmed = f.datesConfirmed;
    } else {
      _applyPrefill(widget.prefill);
    }
    if (mounted) setState(() => _initialized = true);
  }

  void _applyPrefill(Map<String, dynamic> prefill) {
    // Values suggested by the OCR review flow arrive here; they keep
    // datesConfirmed=false until the user confirms them (docs/08).
    _name.text = prefill['name'] as String? ?? '';
    _brand.text = prefill['brand'] as String? ?? '';
    _model.text = prefill['model'] as String? ?? '';
    _serial.text = prefill['serial'] as String? ?? '';
    _seller.text = prefill['seller'] as String? ?? '';
    _purchaseDate = prefill['purchaseDate'] as DateTime?;
    _warrantyStart = prefill['warrantyStart'] as DateTime?;
    _warrantyEnd = prefill['warrantyEnd'] as DateTime?;
    _warrantyType = prefill['warrantyType'] as WarrantyType?;
    _datesConfirmed = prefill['confirmed'] as bool? ?? true;
    final price = prefill['price'] as double?;
    if (price != null) _price.text = price.toStringAsFixed(2);
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _brand,
      _model,
      _serial,
      _price,
      _seller,
      _warrantyProvider,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  ProductFormState get _formState => ProductFormState(
    name: _name.text,
    category: _category,
    brand: _brand.text,
    modelNumber: _model.text,
    serialNumber: _serial.text,
    purchaseDate: _purchaseDate,
    purchasePrice: double.tryParse(_price.text.trim()),
    currency: _currencyLabel,
    sellerName: _seller.text,
    warrantyStartDate: _warrantyStart,
    warrantyEndDate: _warrantyEnd,
    warrantyType: _warrantyType,
    warrantyProvider: _warrantyProvider.text,
    notes: _notes.text,
    datesConfirmed: _datesConfirmed,
  );

  String? get _currencyLabel {
    final auth = ref.read(authControllerProvider);
    return auth.isGuest ? 'INR' : 'INR';
  }

  bool get _isEditing => _existing != null;

  Future<void> _save() async {
    final state = _formState;
    final warrantyError = state.validateWarranty();
    if (warrantyError != null) {
      WvSnackbar.error(context, warrantyError);
      setState(() => _step = 2);
      return;
    }
    if (state.name.trim().isEmpty) {
      WvSnackbar.error(context, 'Product name is required.');
      setState(() => _step = 0);
      return;
    }

    final auth = ref.read(authControllerProvider);
    if (!auth.isAuthenticated) {
      WvSnackbar.error(context, 'Sign in first to save products.');
      return;
    }

    // Free-plan gate (docs/10) — communicate BEFORE losing anything.
    if (!_isEditing) {
      final repo = ref.read(productRepositoryProvider);
      final count = await repo.countNonArchived(auth.userId!);
      if (count >= AllowedFileTypes.freeProductLimit) {
        if (mounted) {
          final upgrade = await confirmAction(
            context,
            title: 'Free plan limit reached',
            message:
                'The free plan keeps ${AllowedFileTypes.freeProductLimit} products. '
                'Upgrade to Plus for unlimited products, or archive something first.',
            confirmLabel: 'See Plus',
            cancelLabel: 'Close',
          );
          if (upgrade && mounted) context.push('/profile/subscription');
        }
        return;
      }
    }

    setState(() => _busy = true);
    final repo = ref.read(productRepositoryProvider);
    final product = state.build(
      id: _existing?.id ?? const Uuid().v4(),
      userId: _existing?.userId ?? auth.userId!,
      createdAt: _existing?.createdAt ?? DateTime.now().toUtc(),
    );
    await repo.save(product);
    if (!mounted) return;
    setState(() => _busy = false);

    WvSnackbar.show(
      context,
      _isEditing ? 'Product updated' : 'Product saved to your vault',
      icon: Icons.check_circle_outline,
    );
    context.go('/products/${product.id}');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!_initialized) {
      return Scaffold(
        backgroundColor: c.background,
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit product' : 'Add product',
          style: AppTypography.screenTitle(c.textPrimary)
              .copyWith(fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          _StepIndicator(steps: _steps, current: _step),
          Expanded(
            child: switch (_step) {
              0 => _buildDetailsStep(c),
              1 => _buildPurchaseStep(c),
              2 => _buildWarrantyStep(c),
              _ => _buildReviewStep(c),
            },
          ),
          _NavBar(
            step: _step,
            isLast: _step == _steps.length - 1,
            busy: _busy,
            onBack: () =>
                setState(() => _step = (_step - 1).clamp(0, _steps.length - 1)),
            onNext: _nextStep,
            onSave: _save,
          ),
        ],
      ),
    );
  }

  Future<void> _nextStep() async {
    if (_step == 0) {
      final error = _formState.validateDetails();
      if (error != null) {
        WvSnackbar.error(context, error);
        return;
      }
    }
    if (_step == 2) {
      final error = _formState.validateWarranty();
      if (error != null) {
        WvSnackbar.error(context, error);
        return;
      }
    }
    setState(() => _step = _step + 1);
  }

  // ------------------------------------------------------------------ steps

  Widget _buildDetailsStep(AppColors c) => ListView(
    padding: AppSpacing.page,
    children: [
      WvTextField(
        controller: _name,
        label: 'Product name *',
        hint: 'e.g. Samsung Galaxy S24',
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: AppSpacing.lg),
      _CategoryPicker(
        selected: _category,
        onChanged: (v) => setState(() => _category = v),
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _brand,
        label: 'Brand',
        hint: 'Add later',
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(controller: _model, label: 'Model number', hint: 'Add later'),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _serial,
        label: 'Serial number',
        hint: 'Add later',
      ),
    ],
  );

  Widget _buildPurchaseStep(AppColors c) => ListView(
    padding: AppSpacing.page,
    children: [
      _DateField(
        label: 'Purchase date',
        value: _purchaseDate,
        allowFuture: true,
        onPick: (d) => setState(() => _purchaseDate = d),
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _price,
        label: 'Purchase price',
        hint: 'Add later',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: Formatters.amount(),
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _seller,
        label: 'Seller / store',
        hint: 'Add later',
        textCapitalization: TextCapitalization.words,
      ),
    ],
  );

  Widget _buildWarrantyStep(AppColors c) => ListView(
    padding: AppSpacing.page,
    children: [
      Row(
        children: [
          Expanded(
            child: _DateField(
              label: 'Warranty start',
              value: _warrantyStart,
              allowFuture: true,
              onPick: (d) => setState(() {
                _warrantyStart = d;
                _datesConfirmed = true;
              }),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _DateField(
              label: 'Warranty end',
              value: _warrantyEnd,
              allowFuture: true,
              onPick: (d) => setState(() {
                _warrantyEnd = d;
                _datesConfirmed = true;
              }),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      _WarrantyDurationHelper(
        purchaseDate: _purchaseDate,
        onStart: (d) => setState(() {
          _warrantyStart = d;
          _datesConfirmed = true;
        }),
        onEnd: (d) => setState(() {
          _warrantyEnd = d;
          _datesConfirmed = true;
        }),
      ),
      const SizedBox(height: AppSpacing.lg),
      _WarrantyTypePicker(
        selected: _warrantyType,
        onChanged: (v) => setState(() => _warrantyType = v),
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _warrantyProvider,
        label: 'Warranty provider',
        hint: 'Who honours it, if not the store',
      ),
      const SizedBox(height: AppSpacing.lg),
      WvTextField(
        controller: _notes,
        label: 'Notes',
        hint: 'Anything useful later — condition, accessories…',
        maxLines: 3,
      ),
    ],
  );

  Widget _buildReviewStep(AppColors c) {
    final f = _formState;
    final rows = <(String, String)>[
      ('Name', f.name),
      ('Category', f.category?.label ?? '—'),
      ('Brand', f.brand ?? '—'),
      ('Model', f.modelNumber ?? '—'),
      ('Serial', f.serialNumber ?? '—'),
      ('Purchased', _dateLabel(f.purchaseDate)),
      (
        'Price',
        f.purchasePrice == null
            ? '—'
            : '${f.currency} ${f.purchasePrice!.toStringAsFixed(2)}',
      ),
      ('Seller', f.sellerName ?? '—'),
      ('Warranty start', _dateLabel(f.warrantyStartDate)),
      ('Warranty end', _dateLabel(f.warrantyEndDate)),
      ('Warranty type', f.warrantyType?.label ?? '—'),
      ('Dates confirmed', f.datesConfirmed ? 'Yes' : 'Needs review'),
    ];
    return ListView(
      padding: AppSpacing.page,
      children: [
        Text(
          'Check everything before saving. You can edit any time.',
          style: AppTypography.body(c.textSecondary).copyWith(fontSize: 13.5),
        ),
        const SizedBox(height: AppSpacing.lg),
        WvCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 118,
                        child: Text(
                          row.$1,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          row.$2,
                          style: AppTypography.body(c.textPrimary)
                              .copyWith(fontSize: 14),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!_datesConfirmed) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: c.warningSoft,
              borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: c.warning, size: 19),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'These dates were detected, not confirmed. '
                    'Saving keeps the product marked "Needs review" until you confirm them.',
                    style: AppTypography.caption(c.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        WvTextField(
          controller: _notes,
          label: 'Notes',
          hint: 'Anything useful later',
          maxLines: 2,
        ),
      ],
    );
  }

  String _dateLabel(DateTime? d) => d == null ? '—' : WvDate.display(d);
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          for (final (i, label) in steps.indexed) ...[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 3,
                    decoration: BoxDecoration(
                      color: i <= current ? c.accent : c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style:
                        AppTypography.caption(
                          i <= current ? c.accent : c.textSecondary,
                        ).copyWith(
                          fontSize: 11.5,
                          fontWeight: i == current
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.step,
    required this.isLast,
    required this.busy,
    required this.onBack,
    required this.onNext,
    required this.onSave,
  });

  final int step;
  final bool isLast;
  final bool busy;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          MediaQuery.of(context).padding.bottom == 0 ? AppSpacing.xl : 8,
        ),
        child: Row(
          children: [
            if (step > 0)
              Expanded(
                flex: 2,
                child: WvButton(
                  label: 'Back',
                  variant: WvButtonVariant.subtle,
                  onPressed: busy ? null : onBack,
                  expand: true,
                ),
              ),
            if (step > 0) const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 3,
              child: isLast
                  ? WvButton(
                      label: 'Save product',
                      icon: Icons.check_rounded,
                      isLoading: busy,
                      onPressed: onSave,
                    )
                  : WvButton(
                      label: 'Continue',
                      onPressed: busy ? null : onNext,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.selected, required this.onChanged});

  final ProductCategory? selected;
  final ValueChanged<ProductCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text('Category', style: AppTypography.label(c.textSecondary)),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final cat in ProductCategory.values)
              ChoiceChip(
                label: Text(cat.label),
                selected: selected == cat,
                onSelected: (on) => onChanged(on ? cat : null),
                avatar: Icon(
                  cat.icon,
                  size: 16,
                  color: selected == cat ? c.accent : c.textSecondary,
                ),
                labelStyle: AppTypography.label(
                  selected == cat ? c.accent : c.textSecondary,
                ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ],
    );
  }
}

class _WarrantyTypePicker extends StatelessWidget {
  const _WarrantyTypePicker({required this.selected, required this.onChanged});

  final WarrantyType? selected;
  final ValueChanged<WarrantyType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            'Warranty type',
            style: AppTypography.label(c.textSecondary),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final t in WarrantyType.values)
              ChoiceChip(
                label: Text(t.label),
                selected: selected == t,
                onSelected: (on) => onChanged(on ? t : null),
                labelStyle: AppTypography.label(
                  selected == t ? c.accent : c.textSecondary,
                ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onPick,
    this.allowFuture = false,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onPick;
  final bool allowFuture;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: allowFuture ? DateTime(now.year + 20) : now,
      builder: (context, child) =>
          Theme(data: Theme.of(context), child: child!),
    );
    if (picked != null) onPick(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '$label, ${value == null ? 'not set' : WvDate.display(value)}',
      button: true,
      child: InkWell(
        onTap: () => _pick(context),
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            floatingLabelStyle: AppTypography.label(c.accent)
                .copyWith(fontSize: 12),
            suffixIcon: value == null
                ? Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: c.textSecondary,
                  )
                : IconButton(
                    icon: Icon(Icons.close, size: 17, color: c.textSecondary),
                    onPressed: () => onPick(null),
                  ),
          ),
          child: Text(
            value == null ? 'Add later' : WvDate.display(value),
            style: AppTypography.numeric(
              value == null ? c.textSecondary : c.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Fast helper: purchase date + typical durations (docs/02.D: never assume —
/// user taps to apply).
class _WarrantyDurationHelper extends StatelessWidget {
  const _WarrantyDurationHelper({
    required this.purchaseDate,
    required this.onStart,
    required this.onEnd,
  });

  final DateTime? purchaseDate;
  final ValueChanged<DateTime> onStart;
  final ValueChanged<DateTime> onEnd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = purchaseDate;
    return WvCard(
      color: c.surfaceMuted,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Start warranty from purchase date:',
            style: AppTypography.caption(c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (base != null) ...[
                for (final months in [12, 24, 36])
                  ActionChip(
                    label: Text('$months months'),
                    labelStyle: AppTypography.label(c.textPrimary)
                        .copyWith(fontSize: 12.5),
                    onPressed: () {
                      onStart(base);
                      onEnd(_addMonths(base, months));
                    },
                  ),
              ] else
                Text(
                  'Pick a purchase date to enable quick warranty durations.',
                  style: AppTypography.caption(c.textSecondary),
                ),
            ],
          ),
        ],
      ),
    );
  }

  DateTime _addMonths(DateTime d, int months) {
    final target = DateTime(d.year, d.month + months, d.day);
    // Month-end edge (e.g. Jan 31 + 1 month): clamp into the target month.
    var candidate = DateTime(target.year, target.month + 1, 0).day >= d.day
        ? DateTime(target.year, target.month, d.day)
        : DateTime(target.year, target.month + 1, 0);
    if (candidate.isBefore(d))
      candidate = DateTime(target.year, target.month + 1, 0);
    return candidate;
  }
}
