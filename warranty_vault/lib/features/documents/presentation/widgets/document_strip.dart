import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../shared/models/enums.dart';
import '../../../../shared/models/product_document.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../documents/data/document_repository.dart';

/// Document strip (docs/04 signature component #4) + upload entry point.
class DocumentStripSection extends ConsumerStatefulWidget {
  const DocumentStripSection({
    super.key,
    required this.documents,
    required this.productId,
    required this.userId,
  });

  final List<ProductDocument> documents;
  final String productId;
  final String userId;

  @override
  ConsumerState<DocumentStripSection> createState() =>
      _DocumentStripSectionState();
}

class _DocumentStripSectionState extends ConsumerState<DocumentStripSection> {
  bool _uploading = false;

  Future<void> _upload() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'jpg',
        'jpeg',
        'png',
        'heic',
        'heif',
        'webp',
      ],
    );
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path == null) return;

    final type = await _pickType();
    if (type == null || !mounted) return;

    setState(() => _uploading = true);
    final res = await ref
        .read(documentRepositoryProvider)
        .addFromFile(
          file: File(path),
          userId: widget.userId,
          productId: widget.productId,
          type: type,
        );
    if (!mounted) return;
    setState(() => _uploading = false);

    res.fold(
      onFailure: (f) => WvSnackbar.error(context, f.userMessage),
      onSuccess: (doc) {
        WvSnackbar.show(
          context,
          'Document added — uploading in background',
          icon: Icons.cloud_upload_outlined,
        );
      },
    );
  }

  Future<DocumentType?> _pickType() {
    final c = context.colors;
    return showModalBottomSheet<DocumentType>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'What is this document?',
                style: AppTypography.sectionTitle(c.textPrimary),
              ),
            ),
            for (final t in DocumentType.values)
              ListTile(
                leading: Icon(t.icon),
                title: Text(t.label),
                onTap: () => Navigator.of(context).pop(t),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Documents',
          actionLabel: _uploading ? null : 'Add',
          onAction: _uploading ? null : _upload,
        ),
        if (_uploading)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: LinearProgressIndicator(minHeight: 3),
          ),
        if (widget.documents.isEmpty)
          WvCard(
            onTap: _uploading ? null : _upload,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  Icons.upload_file_outlined,
                  color: c.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Attach the invoice, warranty card or receipt — find them in '
                    'seconds when something breaks.',
                    style: AppTypography.body(c.textSecondary)
                        .copyWith(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.documents.length,
              separatorBuilder: (_, _2) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) {
                final doc = widget.documents[i];
                return _DocThumb(doc: doc);
              },
            ),
          ),
      ],
    );
  }
}

class _DocThumb extends StatelessWidget {
  const _DocThumb({required this.doc});

  final ProductDocument doc;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      onTap: () => context.push('/documents/${doc.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SizedBox(
        width: 128,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c.accentSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(doc.documentType.icon, size: 16, color: c.accent),
                ),
                const Spacer(),
                if (doc.uploadState == UploadState.failed)
                  Icon(Icons.cloud_off, size: 15, color: c.danger)
                else if (doc.uploadState == UploadState.uploading)
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (doc.uploadState == UploadState.localOnly)
                  Icon(Icons.cloud_upload_outlined, size: 15, color: c.warning)
                else
                  Icon(Icons.cloud_done_outlined, size: 15, color: c.accent),
              ],
            ),
            const Spacer(),
            Text(
              doc.documentType.label,
              style: AppTypography.label(c.textPrimary)
                  .copyWith(fontSize: 12.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              _sizeLabel(),
              style: AppTypography.caption(c.textSecondary)
                  .copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  String _sizeLabel() {
    final b = doc.fileSizeBytes;
    if (b == null) return doc.originalFileName;
    if (b < 1024 * 1024) return '${(b / 1024).round()} KB';
    return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
