import 'local_storage_stub.dart'
    if (dart.library.io) 'local_storage_io.dart' as storage;

Future<bool> saveRawData(String key, String content) {
  return storage.saveRawData(key, content);
}

Future<String?> loadRawData(String key) {
  return storage.loadRawData(key);
}

Future<String> getStorageLocationDescription() {
  return storage.getStorageLocationDescription();
}

