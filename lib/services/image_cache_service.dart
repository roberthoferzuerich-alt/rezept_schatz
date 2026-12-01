import 'dart:typed_data';
import 'image_cache_stub.dart'
    if (dart.library.io) 'image_cache_io.dart' as impl;

/// Loads a recipe image from local offline disk cache, or downloads & caches it.
Future<Uint8List?> loadCachedRecipeImage(
  String url, {
  String? authToken,
}) {
  return impl.loadCachedRecipeImage(url, authToken: authToken);
}

/// Immediately stores image bytes into the offline cache for [url].
Future<void> saveRecipeImageToCache(String url, Uint8List bytes) {
  return impl.saveRecipeImageToCache(url, bytes);
}
