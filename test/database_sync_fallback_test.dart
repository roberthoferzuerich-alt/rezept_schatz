import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/services/database_sync_service.dart';

void main() {
  group('DatabaseSyncService Fallback & Friendly Errors', () {
    test('candidateBaseUrls falls back to Raspberry Pi LAN instead of Port 443 NAS', () {
      final urls = DatabaseSyncService.candidateBaseUrls(
        'https://rhz.internet-box.ch:8449',
      );
      expect(urls, [
        'https://rhz.internet-box.ch:8449',
        'https://192.168.1.119:8449',
      ]);
      expect(urls, isNot(contains('https://rhz.internet-box.ch')));
    });

    test('formatFriendlyError suppresses raw HTML 404 pages and explains port 8449', () {
      final msg = DatabaseSyncService.formatFriendlyError(
        Exception(
          'Login fehlgeschlagen (HTTP 404): <!DOCTYPE html><html><body>404</body></html>',
        ),
        configuredServerUrl: 'https://rhz.internet-box.ch:8449',
      );
      expect(msg, isNot(contains('<!DOCTYPE')));
      expect(msg, contains('HTTP 404'));
      expect(msg, contains('8449'));
    });

    test('formatFriendlyError explains timeout and port forwarding clearly', () {
      final timeoutMsg = DatabaseSyncService.formatFriendlyError(
        TimeoutException('Connection timed out'),
        configuredServerUrl: 'https://rhz.internet-box.ch:8449',
      );
      expect(timeoutMsg, contains('Zeitüberschreitung'));
      expect(timeoutMsg, contains('Portweiterleitung 8449'));

      final socketMsg = DatabaseSyncService.formatFriendlyError(
        const SocketException('Connection refused'),
        configuredServerUrl: 'https://rhz.internet-box.ch:8449',
      );
      expect(socketMsg, contains('Portweiterleitung 8449'));
    });
  });
}
