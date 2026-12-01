import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/uuid.dart' as uuid_pkg;
import '../../../../core/utils/wv_date.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_text_field.dart';
import '../../../../shared/models/enums.dart';
import '../../../../shared/models/product_document.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/service_event_repository.dart';

/// Add / edit a service event (docs/02.F fields).
Future<void> showServiceEventSheet(
  BuildContext context, {
  required String productId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ServiceEventSheet(productId: productId),
  );
}

class _ServiceEventSheet extends ConsumerStatefulWidget {
  const _ServiceEventSheet({required this.productId});

  final String productId;

  @override
  ConsumerState<_ServiceEventSheet> createState() => _ServiceEventSheetState();
}

class _ServiceEventSheetState extends ConsumerState<_ServiceEventSheet> {
  final _issue = TextEditingController();
  final _center = TextEditingController();
  final _reference = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();

  DateTime _date = DateTime.now();
  ServiceEventStatus _status = ServiceEventStatus.completed;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_issue, _center, _reference, _cost, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_issue.text.trim().isEmpty) {
      WvSnackbar.error(context, 'Describe the issue briefly.');
      return;
    }
    setState(() => _busy = true);
    final userId = ref.read(currentUserIdProvider) ?? 'local-guest';
    final now = DateTime.now().toUtc();
    final event = ServiceEvent(
      id: uuid_pkg.uuid.v4(),
      userId: userId,
      productId: widget.productId,
      serviceDate: _date,
      serviceCenter: _center.text.trim().isEmpty ? null : _center.text.trim(),
      issueDescription: _issue.text.trim(),
      referenceNumber: _reference.text.trim().isEmpty
          ? null
          : _reference.text.trim(),
      status: _status.value,
      cost: double.tryParse(_cost.text.trim()),
      currency: 'INR',
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(serviceEventRepositoryProvider).save(event);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pop();
    WvSnackbar.show(context, 'Service event saved', icon: Icons.build_outlined);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
          top: 0,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add service event',
                style: AppTypography.screenTitle(c.textPrimary)
                    .copyWith(fontSize: 20),
              ),
              const SizedBox(height: AppSpacing.lg),
              WvTextField(
                controller: _issue,
                label: 'What was the issue? *',
                hint: 'e.g. Compressor not cooling',
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _DateTile(
                      label: 'Date',
                      value: _date,
                      onPick: (d) => setState(() => _date = d ?? _date),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xs,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            'Status',
                            style: AppTypography.label(c.textSecondary),
                          ),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: _status.value,
                          isExpanded: true,
                          decoration: const InputDecoration(),
                          style: AppTypography.body(c.textPrimary),
                          dropdownColor: c.surface,
                          items: [
                            for (final s in ServiceEventStatus.values)
                              DropdownMenuItem(
                                value: s.value,
                                child: Text(s.label),
                              ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(
                              () => _status = ServiceEventStatus.tryParse(v),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              WvTextField(
                controller: _center,
                label: 'Service centre',
                hint: 'Optional',
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: WvTextField(
                      controller: _reference,
                      label: 'Claim / reference no.',
                      hint: 'Optional',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: WvTextField(
                      controller: _cost,
                      label: 'Cost',
                      hint: 'Optional',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              WvTextField(
                controller: _notes,
                label: 'Notes',
                hint: 'What happened, what was replaced…',
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.xl),
              WvButton(label: 'Save event', isLoading: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onPick,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime?> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: DateTime(now.year - 30),
          lastDate: now,
        );
        onPick(picked);
      },
      borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          floatingLabelStyle: AppTypography.label(c.accent)
              .copyWith(fontSize: 12),
          suffixIcon: Icon(
            Icons.calendar_today_outlined,
            size: 17,
            color: c.textSecondary,
          ),
        ),
        child: Text(
          WvDate.display(value),
          style: AppTypography.numeric(c.textPrimary),
        ),
      ),
    );
  }
}
