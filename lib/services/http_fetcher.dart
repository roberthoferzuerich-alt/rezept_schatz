import 'http_fetcher_stub.dart'
    if (dart.library.io) 'http_fetcher_io.dart' as fetcher;

Future<String?> fetchUrl(
  String url, {
  Map<String, String>? headers,
  Duration timeout = const Duration(seconds: 6),
}) {
  return fetcher.fetchUrlRaw(url, headers: headers, timeout: timeout);
}

