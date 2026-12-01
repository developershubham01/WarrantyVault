import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConnectivityStatus { online, offline, unknown }

/// Network state that verifies real reachability, not just interface presence
/// (docs/03: explicit offline state on every screen).
class ConnectivityService {
  ConnectivityService(this._connectivity);

  final Connectivity _connectivity;
  final _controller = StreamController<ConnectivityStatus>.broadcast();
  ConnectivityStatus _current = ConnectivityStatus.unknown;
  Timer? _debounce;

  ConnectivityStatus get current => _current;

  Stream<ConnectivityStatus> get stream => _controller.stream;

  void start() {
    try {
      _connectivity.onConnectivityChanged.listen(_onChange);
      checkNow();
    } catch (e) {
      // Platform channel unavailable (tests/headless): stay unknown, never crash.
      debugPrint('[connectivity] unavailable: $e');
      _emit(ConnectivityStatus.unknown);
    }
  }

  void _onChange(List<ConnectivityResult> results) {
    final hasInterface = results.any((r) => r != ConnectivityResult.none);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!hasInterface) {
        _emit(ConnectivityStatus.offline);
      } else {
        checkNow();
      }
    });
  }

  /// Probes the configured backend (or a fallback endpoint) with a short
  /// timeout to distinguish "has Wi-Fi but no internet" from online.
  Future<void> checkNow() async {
    try {
      final online = await _probe();
      _emit(online ? ConnectivityStatus.online : ConnectivityStatus.offline);
    } catch (_) {
      _emit(ConnectivityStatus.unknown);
    }
  }

  Future<bool> _probe() async {
    try {
      final result = await Future.any([
        _rawProbe(),
        Future<bool>.delayed(const Duration(seconds: 4), () => false),
      ]);
      return result;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _rawProbe() async {
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      try {
        final request = await client.headUrl(Uri.parse('https://supabase.co'));
        final response = await request.close();
        return response.statusCode > 0;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  void _emit(ConnectivityStatus status) {
    if (_current == status) return;
    _current = status;
    if (!_controller.isClosed) _controller.add(status);
  }

  void dispose() {
    _debounce?.cancel();
    _controller.close();
  }
}

final Provider<ConnectivityService> connectivityServiceProvider =
    Provider<ConnectivityService>((ref) {
      final service = ConnectivityService(Connectivity());
      ref.onDispose(service.dispose);
      service.start();
      return service;
    });

final StreamProvider<ConnectivityStatus> connectivityStreamProvider =
    StreamProvider<ConnectivityStatus>(
      (ref) => ref.watch(connectivityServiceProvider).stream,
    );
