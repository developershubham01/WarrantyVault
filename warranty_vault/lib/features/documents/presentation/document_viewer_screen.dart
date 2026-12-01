import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/wv_date.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/wv_button.dart';
import '../../../core/widgets/wv_card.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/product_document.dart';
import '../data/document_repository.dart';

/// Document preview (docs/03): preview, file meta, related product,
/// download/share, rename/delete.
class DocumentViewerScreen extends ConsumerStatefulWidget {
  const DocumentViewerScreen({super.key, required this.documentId});

  final String documentId;

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  ProductDocument? _doc;
  bool _loading = true;
  String? _localPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final doc = await ref
        .read(documentRepositoryProvider)
        .getById(widget.documentId);
    if (doc == null) {
      setState(() {
        _loading = false;
        _error = 'This document no longer exists.';
      });
      return;
    }
    setState(() {
      _doc = doc;
      _loading = false;
      _localPath = doc.localPath;
    });
    // Ensure a viewable copy exists locally (downloads when cloud-only).
    if (doc.localPath == null) {
      final res = await ref
          .read(documentRepositoryProvider)
          .downloadToLocal(doc);
      res.fold(
        onFailure: (f) {
          if (mounted) setState(() => _error = f.userMessage);
        },
        onSuccess: (path) {
          if (mounted) setState(() => _localPath = path);
        },
      );
    }
  }

  Future<void> _share() async {
    final doc = _doc;
    if (doc == null) return;
    if (_localPath != null && await File(_localPath!).exists()) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(_localPath!)], text: doc.originalFileName),
      );
      return;
    }
    // Cloud-only: share a short-lived signed link (docs/06).
    final res = await ref.read(documentRepositoryProvider).signedUrl(doc);
    res.fold(
      onFailure: (f) => WvSnackbar.error(context, f.userMessage),
      onSuccess: (url) => SharePlus.instance.share(ShareParams(text: url)),
    );
  }

  Future<void> _rename() async {
    final doc = _doc;
    if (doc == null) return;
    final controller = TextEditingController(text: doc.originalFileName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename document'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'File name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty) return;
    final res = await ref
        .read(documentRepositoryProvider)
        .rename(doc.id, newName);
    res.fold(
      onFailure: (f) => WvSnackbar.error(context, f.userMessage),
      onSuccess: (d) {
        setState(() => _doc = d);
        WvSnackbar.show(context, 'Renamed', icon: Icons.check);
      },
    );
  }

  Future<void> _delete() async {
    final doc = _doc;
    if (doc == null) return;
    final confirmed = await confirmAction(
      context,
      title: 'Delete document?',
      message: '"${doc.originalFileName}" will be removed from your vault.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(documentRepositoryProvider).delete(doc);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final doc = _doc;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          doc?.documentType.label ?? 'Document',
          style: AppTypography.screenTitle(c.textPrimary)
              .copyWith(fontSize: 19),
        ),
        actions: [
          if (doc != null) ...[
            WvIconButton(
              icon: Icons.edit_outlined,
              tooltip: 'Rename',
              onPressed: _rename,
            ),
            WvIconButton(
              icon: Icons.share_outlined,
              tooltip: 'Share',
              onPressed: _share,
            ),
            WvIconButton(
              icon: Icons.delete_outline,
              tooltip: 'Delete',
              onPressed: _delete,
              color: c.danger,
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : doc == null
          ? ErrorState(
              message: _error ?? 'Document unavailable',
              onRetry: _load,
            )
          : ListView(
              padding: AppSpacing.page,
              children: [
                _Preview(doc: doc, localPath: _localPath, error: _error),
                const SizedBox(height: AppSpacing.lg),
                WvCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            doc.documentType.icon,
                            size: 19,
                            color: c.accent,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              doc.originalFileName,
                              style: AppTypography.bodyStrong(c.textPrimary)
                                  .copyWith(fontSize: 14.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _MetaRow(label: 'Type', value: doc.documentType.label),
                      if (doc.fileSizeBytes != null)
                        _MetaRow(
                          label: 'Size',
                          value: doc.fileSizeBytes! < 1024 * 1024
                              ? '${(doc.fileSizeBytes! / 1024).round()} KB'
                              : '${(doc.fileSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB',
                        ),
                      _MetaRow(
                        label: 'Added',
                        value: WvDate.display(doc.createdAt),
                      ),
                      _MetaRow(
                        label: 'Sync',
                        value: switch (doc.uploadState) {
                          UploadState.synced => 'Stored securely in the cloud',
                          UploadState.uploading => 'Uploading…',
                          UploadState.localOnly => 'On this device only',
                          UploadState.failed => 'Upload failed — will retry',
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (doc.isPdf || _localPath == null)
                  WvButton(
                    label: _localPath == null
                        ? 'Download to device'
                        : 'Open / share file',
                    icon: Icons.open_in_new,
                    onPressed: _share,
                  ),
              ],
            ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.doc,
    required this.localPath,
    required this.error,
  });

  final ProductDocument doc;
  final String? localPath;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (error != null && localPath == null) {
      return WvCard(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            Icon(Icons.cloud_off, size: 36, color: c.textSecondary),
            const SizedBox(height: AppSpacing.md),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: AppTypography.body(c.textSecondary),
            ),
          ],
        ),
      );
    }

    if (doc.isPdf) {
      return WvCard(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            Icon(Icons.picture_as_pdf_outlined, size: 44, color: c.danger),
            const SizedBox(height: AppSpacing.md),
            Text(
              'PDF document',
              style: AppTypography.bodyStrong(c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Use "Open / share file" below to view or share the original.',
              style: AppTypography.caption(c.textSecondary),
            ),
          ],
        ),
      );
    }

    Widget? image;
    if (localPath != null && File(localPath!).existsSync()) {
      image = Image.file(File(localPath!), fit: BoxFit.contain);
    } else if (error == null) {
      image = const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: Container(
        color: c.surfaceMuted,
        constraints: const BoxConstraints(minHeight: 220, maxHeight: 460),
        alignment: Alignment.center,
        child:
            image ??
            Icon(Icons.broken_image_outlined, size: 40, color: c.textSecondary),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: AppTypography.caption(c.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.body(c.textPrimary).copyWith(fontSize: 14),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
