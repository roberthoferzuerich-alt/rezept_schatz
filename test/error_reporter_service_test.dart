import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/services/error_reporter_service.dart';

void main() {
  group('ErrorReporterService', () {
    setUp(() {
      ErrorReporterService.resetForTesting();
      ErrorReporterService.configureContext(
        serverUrl: 'https://rhz.internet-box.ch:8449',
        userName: 'Robert Hofer',
        userEmail: 'robert.hofer.zuerich@bluewin.ch',
        bearerToken: 'test-token',
      );
    });

    tearDown(() {
      ErrorReporterService.resetForTesting();
    });

    test('sends error once and deduplicates identical errors within 30 minutes', () async {
      final sentTitles = <String>[];
      ErrorReporterService.sender = ({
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
        expect(recipientEmail, ErrorReporterService.defaultRecipientEmail);
        sentTitles.add(title);
        return true;
      };

      final t0 = DateTime(2026, 12, 5, 8, 0);
      final first = await ErrorReporterService.reportError(
        area: 'Datenbank-Sync & Server',
        title: 'Sync Timeout',
        details: 'Port 8449 timeout',
        now: t0,
      );
      final duplicate = await ErrorReporterService.reportError(
        area: 'Datenbank-Sync & Server',
        title: 'Sync Timeout',
        details: 'Port 8449 timeout',
        now: t0.add(const Duration(minutes: 10)),
      );
      final afterCooldown = await ErrorReporterService.reportError(
        area: 'Datenbank-Sync & Server',
        title: 'Sync Timeout',
        details: 'Port 8449 timeout',
        now: t0.add(const Duration(minutes: 31)),
      );

      expect(first, isTrue);
      expect(duplicate, isFalse);
      expect(afterCooldown, isTrue);
      expect(sentTitles.length, 2);
    });

    test('queues failed report when offline and flushes when server recovers', () async {
      var serverOnline = false;
      final sentTitles = <String>[];

      ErrorReporterService.sender = ({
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
        if (!serverOnline) return false;
        sentTitles.add(title);
        return true;
      };

      final okOffline = await ErrorReporterService.reportError(
        area: 'Datenbank-Sync & Server',
        title: 'Port 8449 nicht erreichbar',
        details: 'Zeitüberschreitung',
      );
      expect(okOffline, isFalse);
      expect(ErrorReporterService.queuedCount, 1);

      // Server recovers -> flush delivers the queued error report
      serverOnline = true;
      final flushed = await ErrorReporterService.flushQueuedReports();
      expect(flushed, 1);
      expect(ErrorReporterService.queuedCount, 0);
      expect(sentTitles, ['[Auto] Port 8449 nicht erreichbar']);
    });
  });
}
