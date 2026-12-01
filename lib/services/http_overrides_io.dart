import 'dart:io';

/// Hosts allowed to use self-signed TLS certificates (home Raspberry Pi, LAN & local Laragon dev).
bool isTrustedSelfSignedHost(String host) {
  final lower = host.toLowerCase();
  return lower == 'rhz.internet-box.ch' ||
      lower.endsWith('.internet-box.ch') ||
      lower.endsWith('.test') ||
      lower.endsWith('.local') ||
      lower == 'pironman' ||
      lower == 'localhost' ||
      lower == '127.0.0.1' ||
      lower.startsWith('192.168.') ||
      lower.startsWith('10.') ||
      lower.startsWith('172.');
}

class _RezeptSchatzHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) =>
              isTrustedSelfSignedHost(host);
  }
}

void configureHttpOverrides() {
  HttpOverrides.global = _RezeptSchatzHttpOverrides();
}
