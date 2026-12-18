import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/config/api_config.dart';

/// Connectivity states used by the UI.
///
/// [checking] is the initial state while the first real reachability probe is
/// still running.  Treating it separately from [online] means the app never
/// shows cached/live content as if it were confirmed online before the check
/// has completed.
enum InternetStatus { checking, online, offline }

/// Monitors the device's network interfaces and performs an actual HTTP
/// reachability probe (a HEAD request to the catalog endpoint) so a connected
/// Wi-Fi hotspot without internet is still reported as offline.
///
/// The service is deliberately injectable: tests can provide fake interface
/// checks and a fake reachability probe without touching platform channels.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({
    Future<List<ConnectivityResult>> Function()? checkInterfaces,
    Stream<List<ConnectivityResult>>? interfaceChanges,
    Future<bool> Function()? reachabilityProbe,
    this.probeTimeout = const Duration(seconds: 3),
    this.refreshInterval = const Duration(seconds: 20),
    InternetStatus initialStatus = InternetStatus.checking,
    bool autoStart = true,
  }) : _checkInterfaces =
           checkInterfaces ?? Connectivity().checkConnectivity,
       _interfaceChanges =
           interfaceChanges ?? Connectivity().onConnectivityChanged,
       _reachabilityProbe =
           reachabilityProbe ?? (() => _defaultReachabilityProbe(probeTimeout)),
       _status = initialStatus {
    if (autoStart) {
      start();
    }
  }

  final Future<List<ConnectivityResult>> Function() _checkInterfaces;
  final Stream<List<ConnectivityResult>> _interfaceChanges;
  final Future<bool> Function() _reachabilityProbe;

  /// Maximum time allowed for one reachability request.
  final Duration probeTimeout;

  /// How often the service silently re-checks Internet access.
  final Duration refreshInterval;

  InternetStatus _status;
  bool _started = false;
  bool _disposed = false;
  Future<bool>? _inFlight;
  StreamSubscription<List<ConnectivityResult>>? _interfaceSubscription;
  Timer? _refreshTimer;

  InternetStatus get status => _status;

  bool get isOnline => _status == InternetStatus.online;

  bool get isOffline => _status == InternetStatus.offline;

  bool get isChecking => _status == InternetStatus.checking;

  /// Starts listening for interface changes, performs the first check and
  /// schedules periodic reachability probes.
  void start() {
    if (_started || _disposed) {
      return;
    }
    _started = true;
    try {
      _interfaceSubscription = _interfaceChanges.listen(
        _handleInterfaceChange,
        onError: (Object _) {
          // Some platforms/tests have no interface stream; the periodic
          // reachability probe still keeps the state up to date.
        },
      );
    } on Object {
      // Ignore: fall back to the HTTP probe only.
    }
    unawaited(checkNow());
    if (refreshInterval > Duration.zero) {
      _refreshTimer = Timer.periodic(refreshInterval, (_) {
        unawaited(checkNow());
      });
    }
  }

  /// Re-checks interfaces and Internet reachability.  Concurrent calls share
  /// the same in-flight check.  Returns `true` only when the app can actually
  /// reach the server.
  Future<bool> checkNow() {
    final Future<bool>? existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    final Future<bool> future = _runCheck();
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
    return future;
  }

  /// Waits for the initial check if it has not completed yet and returns the
  /// final online/offline result.
  Future<bool> ensureChecked() {
    if (_status == InternetStatus.checking) {
      return checkNow();
    }
    return Future<bool>.value(_status == InternetStatus.online);
  }

  Future<bool> _runCheck() async {
    bool hasTransport = true;
    try {
      final List<ConnectivityResult> results = await _checkInterfaces().timeout(
        const Duration(seconds: 2),
      );
      hasTransport = results.any(
        (ConnectivityResult result) => result != ConnectivityResult.none,
      );
    } on Object {
      // Plugin missing/unsupported: rely on the actual HTTP reachability check.
      hasTransport = true;
    }

    if (!hasTransport) {
      _updateStatus(InternetStatus.offline);
      return false;
    }

    bool reachable = false;
    try {
      reachable = await _reachabilityProbe().timeout(
        probeTimeout + const Duration(seconds: 1),
      );
    } on Object {
      reachable = false;
    }
    _updateStatus(reachable ? InternetStatus.online : InternetStatus.offline);
    return reachable;
  }

  void _handleInterfaceChange(List<ConnectivityResult> results) {
    if (results.isEmpty ||
        results.every(
          (ConnectivityResult result) => result == ConnectivityResult.none,
        )) {
      _updateStatus(InternetStatus.offline);
      return;
    }
    unawaited(checkNow());
  }

  void _updateStatus(InternetStatus next) {
    if (_disposed || _status == next) {
      return;
    }
    _status = next;
    notifyListeners();
  }

  /// Allows tests to drive connectivity transitions directly.
  @visibleForTesting
  void setStatusForTesting(InternetStatus status) => _updateStatus(status);

  static Future<bool> _defaultReachabilityProbe(Duration timeout) async {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: timeout,
        receiveTimeout: timeout,
        sendTimeout: timeout,
        headers: const <String, String>{
          'Accept': '*/*',
          'Cache-Control': 'no-cache',
        },
        validateStatus: (int? status) => status != null && status < 500,
      ),
    );
    try {
      final Response<void> response = await dio.head<void>(
        ApiConfig.catalogPath,
      );
      return response.statusCode != null && response.statusCode! < 500;
    } on Object {
      return false;
    } finally {
      dio.close(force: true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _refreshTimer?.cancel();
    _interfaceSubscription?.cancel();
    super.dispose();
  }
}
