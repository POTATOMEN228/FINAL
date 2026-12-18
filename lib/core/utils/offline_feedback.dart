import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/connectivity_service.dart';

/// Shared user-facing text for connectivity failures.
const String kStillOfflineMessage =
    'Still offline. Please check your connection.';

/// Shows a snackbar replacing any currently visible one.
void showAppSnackBar(BuildContext context, String message) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Guards an online-only action (checkout, submitting a review, uploading an
/// image).  When offline it shows [message] and returns `false` without running
/// any network or local side effect.
Future<bool> requireOnline(
  BuildContext context, {
  required String message,
}) async {
  final ConnectivityService connectivity = context.read<ConnectivityService>();
  final bool online = connectivity.isOffline
      ? false
      : await connectivity.checkNow();
  if (!context.mounted) {
    return false;
  }
  if (!online) {
    showAppSnackBar(context, message);
  }
  return online;
}

/// Re-checks the actual connection; on failure shows the "still offline"
/// snackbar.  Used by Reload/Retry buttons on offline placeholder cards.
Future<bool> recheckConnectivity(BuildContext context) async {
  final ConnectivityService connectivity = context.read<ConnectivityService>();
  final bool online = await connectivity.checkNow();
  if (!context.mounted) {
    return online;
  }
  if (!online) {
    showAppSnackBar(context, kStillOfflineMessage);
  }
  return online;
}

/// Reloads online content after a successful re-check.  If the connection is
/// still unavailable, the offline placeholder stays on screen and a brief
/// snackbar is shown.
Future<void> retryOnlineContent(
  BuildContext context, {
  required Future<void> Function() reload,
}) async {
  final ConnectivityService connectivity = context.read<ConnectivityService>();
  final bool online = await connectivity.checkNow();
  if (!context.mounted) {
    return;
  }
  if (!online) {
    showAppSnackBar(context, kStillOfflineMessage);
    return;
  }
  await reload();
}
