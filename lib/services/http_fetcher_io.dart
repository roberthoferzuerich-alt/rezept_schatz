import 'dart:convert';
import 'dart:io';
import 'http_overrides_io.dart';

Future<String?> fetchUrlRaw(
  String url, {
  Map<String, String>? headers,
  Duration timeout = const Duration(seconds: 6),
}) async {
  final client = HttpClient()
    ..connectionTimeout = timeout
    // Allow self-signed certificates only for trusted home/dev hosts
    ..badCertificateCallback = (X509Certificate cert, String host, int port) =>
        isTrustedSelfSignedHost(host);

  try {
    final uri = Uri.parse(url);
    final request = await client.getUrl(uri).timeout(timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    headers?.forEach(request.headers.set);

    final response = await request.close().timeout(timeout);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return await response.transform(utf8.decoder).join();
    }
    return null;
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

