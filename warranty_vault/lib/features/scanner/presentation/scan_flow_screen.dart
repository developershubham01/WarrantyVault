import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/services/analytics_service.dart';
import '../../auth/data/auth_repository.dart' show analyticsServiceProvider;
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/wv_button.dart';

/// Camera capture (docs/08 UX steps 2–4): live camera with gallery import
/// fallback, preview + retake. Cropping is platform-level; we keep the flow
/// fast and always offer retake. Manual entry is always available.
class ScanFlowScreen extends ConsumerStatefulWidget {
  const ScanFlowScreen({super.key});

  @override
  ConsumerState<ScanFlowScreen> createState() => _ScanFlowScreenState();
}

class _ScanFlowScreenState extends ConsumerState<ScanFlowScreen> {
  CameraController? _controller;
  bool _cameraReady = false;
  bool _capturing = false;
  String? _message;
  File? _capturedFile;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    // docs/09: explain why before requesting.
    final status = await Permission.camera.request();
    if (status.isDenied || status.isPermanentlyDenied) {
      setState(
        () => _message =
            'Camera access is needed to scan receipts. You can also import from '
            'the gallery, or enter details manually.',
      );
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _message = 'No camera available on this device.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _cameraReady = true;
      });
    } on CameraException catch (e) {
      setState(
        () => _message = 'Camera could not start. Try gallery import instead.',
      );
      ref
          .read(analyticsServiceProvider)
          .logEvent('scan_camera_error', params: {'code': e.code?.length ?? 0});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      setState(() {
        _capturedFile = File(file.path);
        _capturing = false;
      });
    } on CameraException {
      if (!mounted) return;
      setState(() => _capturing = false);
      WvSnackbar.error(
        context,
        'Capture failed. Try again or import from gallery.',
      );
    }
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2400,
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() => _capturedFile = File(picked.path));
  }

  void _continueToReview() {
    final file = _capturedFile;
    if (file == null) return;
    context.push('/scan/review', extra: {'imagePath': file.path});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          'Scan receipt',
          style: AppTypography.screenTitle(Colors.white).copyWith(fontSize: 19),
        ),
      ),
      body: _message != null
          ? _PermissionFallback(message: _message!, onRetry: _initCamera)
          : _capturedFile != null
          ? _buildPreview(c)
          : _buildCamera(c),
    );
  }

  Widget _buildCamera(AppColors c) => Stack(
    fit: StackFit.expand,
    children: [
      if (_cameraReady && _controller != null)
        CameraPreview(_controller!)
      else
        const Center(child: CircularProgressIndicator(color: Colors.white)),
      SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Lay the receipt flat, fill the frame, avoid shadows.',
                textAlign: TextAlign.center,
                style: AppTypography.body(Colors.white)
                    .copyWith(fontSize: 13.5),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: _pickFromGallery,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Gallery'),
                ),
                const SizedBox(width: AppSpacing.xl),
                GestureDetector(
                  onTap: _capturing ? null : _capture,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.white54, width: 4),
                    ),
                    child: _capturing
                        ? const Padding(
                            padding: EdgeInsets.all(26),
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : Icon(
                            Icons.camera_alt,
                            color: Colors.grey.shade800,
                            size: 30,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                TextButton(
                  onPressed: () => context.push('/products/new'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Manual'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    ],
  );

  Widget _buildPreview(AppColors c) => Column(
    children: [
      Expanded(child: Image.file(_capturedFile!, fit: BoxFit.contain)),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            children: [
              Expanded(
                child: WvButton(
                  label: 'Retake',
                  variant: WvButtonVariant.outlined,
                  onPressed: () => setState(() => _capturedFile = null),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: WvButton(
                  label: 'Scan text',
                  icon: Icons.document_scanner_outlined,
                  onPressed: _continueToReview,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _PermissionFallback extends StatelessWidget {
  const _PermissionFallback({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: AppSpacing.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.camera_alt_outlined, size: 42, color: c.textSecondary),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body(c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            WvButton(label: 'Try again', onPressed: onRetry),
            const SizedBox(height: AppSpacing.md),
            WvButton(
              label: 'Import from gallery',
              variant: WvButtonVariant.outlined,
              onPressed: () =>
                  context.push('/scan/review', extra: const {'gallery': true}),
            ),
            const SizedBox(height: AppSpacing.md),
            WvButton(
              label: 'Enter details manually',
              variant: WvButtonVariant.subtle,
              onPressed: () => context.push('/products/new'),
            ),
          ],
        ),
      ),
    );
  }
}
