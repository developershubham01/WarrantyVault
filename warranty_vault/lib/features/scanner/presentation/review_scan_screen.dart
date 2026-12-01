import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/services/analytics_service.dart';
import '../../auth/data/auth_repository.dart' show analyticsServiceProvider;
import '../../../core/utils/wv_date.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/wv_button.dart';
import '../../../core/widgets/wv_card.dart';
import '../../../shared/models/enums.dart';
import '../logic/receipt_parser.dart';

/// OCR review (docs/08 UX steps 5–7): suggestions with confidence cues,
/// every important field user-confirmed, multiple dates → explicit choice,
/// "Not found" never invented. Route target of /scan/review.
class ScanReviewScreen extends ConsumerStatefulWidget {
  const ScanReviewScreen({
    super.key,
    this.imagePath,
    this.pickFromGallery = false,
  });

  final String? imagePath;
  final bool pickFromGallery;

  @override
  ConsumerState<ScanReviewScreen> createState() => _ScanReviewScreenState();
}

class _ScanReviewScreenState extends ConsumerState<ScanReviewScreen> {
  bool _processing = true;
  String? _error;
  String? _imagePath;
  String? _rawText;
  OcrSuggestion _suggestion = const OcrSuggestion();

  // Confirmed values (start null = "not found / user must supply").
  OcrDate? _chosenDate;
  String? _merchant;
  String? _invoice;
  double? _total;
  String? _serial;
  int? _warrantyMonths;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Gallery path: pick first.
    if (widget.imagePath == null) {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
      );
      if (picked == null) {
        if (mounted) context.pop();
        return;
      }
      _imagePath = picked.path;
    } else {
      _imagePath = widget.imagePath;
    }

    try {
      final inputImage = InputImage.fromFilePath(_imagePath!);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final result = await recognizer.processImage(inputImage);
      await recognizer.close();

      final suggestion = const ReceiptParser().parse(result.text);
      ref
          .read(analyticsServiceProvider)
          .logEvent(
            'scan_ocr_complete',
            params: {'fields': suggestion.isEmpty ? 0 : 1},
          );

      if (!mounted) return;
      setState(() {
        _rawText = result.text;
        _suggestion = suggestion;
        _merchant = suggestion.merchant;
        _invoice = suggestion.invoiceNumber;
        _total = suggestion.totalAmount;
        _serial = suggestion.serials.isEmpty ? null : suggestion.serials.first;
        _warrantyMonths = suggestion.warrantyHints.isEmpty
            ? null
            : suggestion.warrantyHints.first.months;
        _chosenDate = suggestion.purchaseDates.isEmpty
            ? null
            : suggestion.purchaseDates.first;
        _processing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _error = 'Could not read the image. Retake the photo or type details manually.';
      });
    }
  }

  Map<String, dynamic> _prefill() => {
    'name': _merchant ?? 'New product',
    'brand': _merchant,
    'serial': _serial,
    'seller': _merchant,
    'purchaseDate': _chosenDate?.value,
    'price': _total,
    'warrantyStart': _chosenDate?.value,
    'warrantyEnd': _chosenDate != null && _warrantyMonths != null
        ? _addMonths(_chosenDate!.value, _warrantyMonths!)
        : null,
    'warrantyType': _warrantyMonths != null ? WarrantyType.manufacturer : null,
    'confirmed': false, // OCR suggestions require confirmation (docs/08)
  };

  DateTime _addMonths(DateTime d, int months) {
    final target = DateTime(d.year, d.month + months, d.day);
    return target;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          'Confirm details',
          style: AppTypography.screenTitle(c.textPrimary)
              .copyWith(fontSize: 19),
        ),
      ),
      body: _processing
          ? _ProcessingView(imagePath: _imagePath)
          : _error != null && _imagePath == null
          ? ErrorState(message: _error!, onRetry: _run)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                40,
              ),
              children: [
                if (_imagePath != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      AppSpacing.controlRadius,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 210),
                      child: Image.file(
                        File(_imagePath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(
                      AppSpacing.controlRadius,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 18,
                        color: c.warning,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'These are suggestions from the photo. Check each field '
                          'and edit anything that looks wrong — nothing is saved '
                          'until you confirm.',
                          style: AppTypography.caption(c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // ---- Purchase date: choice list when multiple (docs/08).
                _SectionLabel('Purchase date'),
                if (_suggestion.purchaseDates.isEmpty)
                  _NotFoundRow(onRetry: _run)
                else ...[
                  RadioGroup<OcrDate>(
                    groupValue: _chosenDate,
                    onChanged: (v) => setState(() => _chosenDate = v),
                    child: Column(
                      children: _suggestion.purchaseDates
                          .map(
                            (d) => RadioListTile<OcrDate>(
                              value: d,
                              activeColor: c.accent,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                d.label,
                                style: AppTypography.numeric(
                                  c.textPrimary,
                                  fontSize: 14.5,
                                ),
                              ),
                              subtitle: Text(
                                d.confidence > 0.8
                                    ? 'Found near "Date" on the receipt'
                                    : 'Possible date on receipt',
                                style: AppTypography.caption(c.textSecondary)
                                    .copyWith(fontSize: 11.5),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.md),
                _SectionLabel('Store / product'),
                _FieldRow(
                  label: 'Store',
                  value: _merchant,
                  hint: 'Not found',
                  onChanged: (v) => setState(() => _merchant = v),
                ),
                _FieldRow(
                  label: 'Invoice no.',
                  value: _invoice,
                  hint: 'Not found',
                  onChanged: (v) => setState(() => _invoice = v),
                ),
                _FieldRow(
                  label: 'Serial / IMEI',
                  value: _serial,
                  hint: 'Not found',
                  onChanged: (v) => setState(() => _serial = v),
                ),
                _FieldRow(
                  label: 'Total amount',
                  value: _total?.toStringAsFixed(2),
                  hint: 'Not found',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (v) => setState(() => _total = double.tryParse(v)),
                ),

                if (_suggestion.warrantyHints.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SectionLabel('Warranty on receipt (suggestion only)'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final hint in _suggestion.warrantyHints)
                        ChoiceChip(
                          label: Text(hint.label),
                          selected: _warrantyMonths == hint.months,
                          onSelected: (on) => setState(
                            () => _warrantyMonths = on ? hint.months : null,
                          ),
                          labelStyle: AppTypography.label(c.textPrimary)
                              .copyWith(fontSize: 13),
                        ),
                      ChoiceChip(
                        label: const Text('None'),
                        selected: _warrantyMonths == null,
                        onSelected: (_) =>
                            setState(() => _warrantyMonths = null),
                        labelStyle: AppTypography.label(c.textSecondary)
                            .copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Warranty length is set only if you pick it — the expiry date '
                    'is calculated from your chosen purchase date.',
                    style: AppTypography.caption(c.textSecondary),
                  ),
                ],

                const SizedBox(height: AppSpacing.xxl),
                WvButton(
                  label: 'Continue to product details',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () {
                    context.pushReplacement('/products/new', extra: _prefill());
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                WvButton(
                  label: 'Retake photo',
                  variant: WvButtonVariant.subtle,
                  onPressed: () => context.pushReplacement('/scan'),
                ),
                if (_rawText != null && _rawText!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxl),
                  SectionHeader(title: 'Raw text (for reference)'),
                  WvCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: SelectableText(
                      _rawText!,
                      style: AppTypography.caption(c.textSecondary)
                          .copyWith(height: 1.5),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ProcessingView extends StatelessWidget {
  const _ProcessingView({required this.imagePath});

  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 160,
                height: 200,
                child: Opacity(
                  opacity: 0.6,
                  child: Image.file(File(imagePath!), fit: BoxFit.cover),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          const CircularProgressIndicator(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Reading the receipt…',
            style: AppTypography.body(c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        title,
        style: AppTypography.sectionTitle(context.colors.textPrimary)
            .copyWith(fontSize: 16),
      ),
    );
  }
}

class _NotFoundRow extends StatelessWidget {
  const _NotFoundRow({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Icon(Icons.search_off, size: 18, color: c.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'No date found on the image. You can add it on the next screen.',
              style: AppTypography.caption(c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
    this.keyboardType,
  });

  final String label;
  final String? value;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final controller = TextEditingController(text: value ?? '');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: AppTypography.caption(c.textSecondary)),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              style: AppTypography.body(c.textPrimary).copyWith(fontSize: 14),
              decoration: InputDecoration(
                hintText: value == null ? hint : '',
                hintStyle: AppTypography.body(c.textSecondary)
                    .copyWith(fontSize: 14),
                isDense: true,
                suffixIcon: value == null
                    ? Icon(Icons.help_outline, size: 16, color: c.textSecondary)
                    : null,
              ),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
