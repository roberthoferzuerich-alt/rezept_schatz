import 'dart:io';
import 'dart:typed_data';
import 'http_overrides_io.dart';

final Map<String, Uint8List> _memoryCache = {};
final Map<String, Future<Uint8List?>> _inFlight = {};

Future<Directory> _resolveCacheDir() async {
  Directory base;
  try {
    if (Platform.isAndroid || Platform.isIOS) {
      base = Directory('${Directory.systemTemp.path}/rezept_schatz_img_cache');
    } else if (Platform.isWindows) {
      final local = Platform.environment['LOCALAPPDATA'] ??
          Platform.environment['APPDATA'] ??
          Directory.systemTemp.path;
      base = Directory('$local/rezept_schatz/img_cache');
    } else {
      base = Directory('${Directory.systemTemp.path}/rezept_schatz_img_cache');
    }
    if (!await base.exists()) {
      await base.create(recursive: true);
    }
  } catch (_) {
    base = Directory.systemTemp;
  }
  return base;
}

String _cacheFileName(String url) {
  // Stable FNV-1a 64-bit style hash for filename safety
  var hash = 0x811c9dc5;
  for (var i = 0; i < url.length; i++) {
    hash ^= url.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return 'img_${hash.toRadixString(16)}_${url.length}.bin';
}

Future<void> saveRecipeImageToCache(String url, Uint8List bytes) async {
  final cleanUrl = url.trim();
  if (cleanUrl.isEmpty || bytes.isEmpty) return;
  _memoryCache[cleanUrl] = bytes;
  try {
    final dir = await _resolveCacheDir();
    final file = File('${dir.path}/${_cacheFileName(cleanUrl)}');
    await file.writeAsBytes(bytes, flush: true);
  } catch (_) {}
}

Future<Uint8List?> loadCachedRecipeImage(
  String url, {
  String? authToken,
}) {
  final cleanUrl = url.trim();
  if (cleanUrl.isEmpty) return Future.value(null);
  if (_memoryCache.containsKey(cleanUrl)) {
    return Future.value(_memoryCache[cleanUrl]);
  }
  return _inFlight.putIfAbsent(cleanUrl, () async {
    try {
      // 1. Check local disk cache first (instant offline support!)
      final dir = await _resolveCacheDir();
      final file = File('${dir.path}/${_cacheFileName(cleanUrl)}');
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) {
          _memoryCache[cleanUrl] = bytes;
          return bytes;
        }
      }

      // 2. Download from server with Bearer token & cache to disk
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10)
        ..badCertificateCallback =
            (X509Certificate cert, String host, int port) =>
                isTrustedSelfSignedHost(host);
      try {
        final uri = Uri.parse(cleanUrl);
        final req = await client.getUrl(uri).timeout(const Duration(seconds: 10));
        if (authToken != null && authToken.trim().isNotEmpty) {
          req.headers.set(
            HttpHeaders.authorizationHeader,
            'Bearer ${authToken.trim()}',
          );
        }
        final res = await req.close().timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final chunks = <int>[];
          await for (final chunk in res) {
            chunks.addAll(chunk);
          }
          if (chunks.isNotEmpty) {
            final bytes = Uint8List.fromList(chunks);
            _memoryCache[cleanUrl] = bytes;
            try {
              await file.writeAsBytes(bytes, flush: true);
            } catch (_) {}
            return bytes;
          }
        }
      } finally {
        client.close();
      }
    } catch (_) {}
    return null;
  }).whenComplete(() => _inFlight.remove(cleanUrl));
}
