import 'package:flutter/foundation.dart';

/// Privacy-conscious analytics (docs/09): no third-party SDK, no PII, no
/// document content. Events are counted locally only. Replace with a
/// privacy-reviewed sink when the product decides on one.
class AnalyticsService {
  final Map<String, int> _localCounts = {};

  void logEvent(String name, {Map<String, Object?> params = const {}}) {
    assert(() {
      debugPrint('[analytics] $name ${_safe(params)}');
      return true;
    }());
    _localCounts[name] = (_localCounts[name] ?? 0) + 1;
  }

  /// Never log serials, names, amounts, or file contents.
  Map<String, Object?> _safe(Map<String, Object?> params) => params.map(
    (k, v) => MapEntry(k, v is num || v is bool ? v : v.toString().length),
  );
}
