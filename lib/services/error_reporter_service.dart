import 'dart:async';
import 'database_sync_service.dart';

/// Signature for the transport function that dispatches an error report.
typedef ErrorReportSender = Future<bool> Function({
  required String serverUrl,
  required String area,
  required String title,
  required String description,
  required String appVersion,
  required String userName,
  required String userEmail,
  required String recipientEmail,
  String? bearerToken,
});

class _QueuedErrorReport {
  final String area;
  final String title;
  final String description;

  const _QueuedErrorReport({
    required this.area,
    required this.title,
    required this.description,
  });
}

/// Automatically emails critical app errors to the maintainer via `/api/v1/feedback`
/// with deduplication, rate limiting, and a small offline retry queue.
class ErrorReporterService {
  static const String defaultRecipientEmail = 'robert.hofer.zuerich@bluewin.ch';
  static const String appVersion = '1.2.4';
  static const Duration duplicateCooldown = Duration(minutes: 30);
  static const int maxReportsPerSession = 5;
  static const int maxQueuedReports = 3;

  static final Map<String, DateTime> _lastSentByKey = {};
  static final List<_QueuedErrorReport> _pendingQueue = [];
  static int _sentCountThisSession = 0;

  static String _serverUrl = 'https://rhz.internet-box.ch:8449';
  static String _userName = '';
  static String _userEmail = '';
  static String _bearerToken = '';

  /// Can be set to false in unit/widget tests to avoid background network traffic.
  static bool enabled = true;

  /// Injectable sender for unit tests; defaults to [DatabaseSyncService.sendFeedbackToServer]
  /// across all [DatabaseSyncService.candidateBaseUrls].
  static ErrorReportSender sender = _defaultSender;

  static void configureContext({
    required String serverUrl,
    required String userName,
    required String userEmail,
    required String bearerToken,
  }) {
    if (serverUrl.trim().isNotEmpty) {
      _serverUrl = serverUrl.trim();
    }
    _userName = userName.trim();
    _userEmail = userEmail.trim();
    _bearerToken = bearerToken.trim();
  }

  /// Resets in-memory rate limits and queue (mainly for tests).
  static void resetForTesting() {
    _lastSentByKey.clear();
    _pendingQueue.clear();
    _sentCountThisSession = 0;
    enabled = true;
    sender = _defaultSender;
  }

  static Future<bool> _defaultSender({
    required String serverUrl,
    required String area,
    required String title,
    required String description,
    required String appVersion,
    required String userName,
    required String userEmail,
    required String recipientEmail,
    String? bearerToken,
  }) async {
    final urls = DatabaseSyncService.candidateBaseUrls(serverUrl);
    for (final baseUrl in urls) {
      final res = await DatabaseSyncService.sendFeedbackToServer(
        configuredServerUrl: baseUrl,
        type: 'bug',
        area: area,
        title: title,
        description: description,
        appVersion: appVersion,
        userName: userName,
        userEmail: userEmail,
        recipientEmail: recipientEmail,
        bearerToken: bearerToken,
      );
      if (res.success) return true;
    }
    return false;
  }

  /// Reports an important error silently in the background.
  /// Returns `true` if sent immediately, `false` if skipped (rate-limited/disabled) or queued.
  static Future<bool> reportError({
    required String area,
    required String title,
    required String details,
    StackTrace? stackTrace,
    DateTime? now,
  }) async {
    if (!enabled) return false;
    if (_sentCountThisSession >= maxReportsPerSession) return false;

    final cleanTitle = _truncate(title.trim(), 160);
    if (cleanTitle.isEmpty) return false;

    final currentTime = now ?? DateTime.now();
    final dedupeKey = '${area.trim().toLowerCase()}|${cleanTitle.toLowerCase()}';
    final lastSent = _lastSentByKey[dedupeKey];
    if (lastSent != null &&
        currentTime.difference(lastSent) < duplicateCooldown) {
      return false;
    }

    final buffer = StringBuffer()
      ..writeln('[Automatischer Fehlerbericht]')
      ..writeln('Zeitpunkt: ${currentTime.toIso8601String()}')
      ..writeln()
      ..writeln(details.trim());
    if (stackTrace != null) {
      final stackLines = stackTrace.toString().split('\n').take(12).join('\n');
      if (stackLines.trim().isNotEmpty) {
        buffer
          ..writeln()
          ..writeln('Stacktrace (Auszug):')
          ..writeln(stackLines);
      }
    }
    final description = _truncate(buffer.toString(), 4200);

    _lastSentByKey[dedupeKey] = currentTime;

    try {
      final ok = await sender(
        serverUrl: _serverUrl,
        area: area,
        title: '[Auto] $cleanTitle',
        description: description,
        appVersion: appVersion,
        userName: _userName,
        userEmail: _userEmail,
        recipientEmail: defaultRecipientEmail,
        bearerToken: _bearerToken,
      );

      if (ok) {
        _sentCountThisSession++;
        return true;
      }

      _enqueue(
        _QueuedErrorReport(
          area: area,
          title: '[Auto] $cleanTitle',
          description: description,
        ),
      );
      return false;
    } catch (_) {
      _enqueue(
        _QueuedErrorReport(
          area: area,
          title: '[Auto] $cleanTitle',
          description: description,
        ),
      );
      return false;
    }
  }

  /// Flushes previously queued error reports once the server is reachable again.
  static Future<int> flushQueuedReports() async {
    if (!enabled || _pendingQueue.isEmpty) return 0;
    var sent = 0;
    final remaining = <_QueuedErrorReport>[];

    for (final item in List<_QueuedErrorReport>.from(_pendingQueue)) {
      if (_sentCountThisSession >= maxReportsPerSession) {
        remaining.add(item);
        continue;
      }
      try {
        final ok = await sender(
          serverUrl: _serverUrl,
          area: item.area,
          title: item.title,
          description: item.description,
          appVersion: appVersion,
          userName: _userName,
          userEmail: _userEmail,
          recipientEmail: defaultRecipientEmail,
          bearerToken: _bearerToken,
        );
        if (ok) {
          _sentCountThisSession++;
          sent++;
        } else {
          remaining.add(item);
        }
      } catch (_) {
        remaining.add(item);
      }
    }

    _pendingQueue
      ..clear()
      ..addAll(remaining);
    return sent;
  }

  static int get queuedCount => _pendingQueue.length;

  static void _enqueue(_QueuedErrorReport item) {
    if (_pendingQueue.length >= maxQueuedReports) {
      _pendingQueue.removeAt(0);
    }
    _pendingQueue.add(item);
  }

  static String _truncate(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    return '${value.substring(0, maxLength - 3)}...';
  }
}
