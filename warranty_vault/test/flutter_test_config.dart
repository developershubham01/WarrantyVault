import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/app/theme/app_typography.dart';

/// Loads the bundled Inter family (and MaterialIcons) so widget tests and
/// goldens render with the real production typography (docs/04).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  final loader = FontLoader(AppTypography.family);
  for (final asset in [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load(asset));
  }
  await loader.load();

  // MaterialIcons is not auto-loaded in the flutter_test environment; load
  // it from the SDK cache so icon glyphs render in goldens. Best-effort:
  // on other machines the path differs and goldens simply keep tofu boxes.
  try {
    const sdkCandidates = [
      '/home/z/my-project/tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      '../flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ];
    for (final path in sdkCandidates) {
      final f = File(path);
      if (await f.exists()) {
        final icons = FontLoader('MaterialIcons')
          ..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
        await icons.load();
        break;
      }
    }
  } catch (_) {
    // Icons will render as boxes; layout is unaffected.
  }

  await testMain();
}
