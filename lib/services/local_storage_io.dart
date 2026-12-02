import 'dart:io';

Future<File> _resolveStorageFile(String key) async {
  Directory targetDir;

  try {
    if (Platform.isAndroid) {
      // On Android, Directory.systemTemp is typically /data/user/0/<package>/cache
      // Its parent is the app's private sandbox root (/data/user/0/<package>/)
      final parent = Directory.systemTemp.parent;
      final appFlutterDir = Directory('${parent.path}/app_flutter');
      if (await appFlutterDir.exists()) {
        targetDir = appFlutterDir;
      } else {
        final filesDir = Directory('${parent.path}/files');
        try {
          await filesDir.create(recursive: true);
          targetDir = filesDir;
        } catch (_) {
          targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz_storage');
        }
      }
    } else if (Platform.isIOS) {
      final parent = Directory.systemTemp.parent;
      final docsDir = Directory('${parent.path}/Documents');
      try {
        await docsDir.create(recursive: true);
        targetDir = docsDir;
      } catch (_) {
        targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz_storage');
      }
    } else if (Platform.isWindows) {
      final appData = Platform.environment['APPDATA'] ??
          Platform.environment['LOCALAPPDATA'];
      if (appData != null && appData.isNotEmpty) {
        targetDir = Directory('$appData/rezept_schatz');
      } else {
        targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz');
      }
    } else if (Platform.isMacOS) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        targetDir = Directory('$home/Library/Application Support/rezept_schatz');
      } else {
        targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz');
      }
    } else if (Platform.isLinux) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        targetDir = Directory('$home/.local/share/rezept_schatz');
      } else {
        targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz');
      }
    } else {
      targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz');
    }
  } catch (_) {
    targetDir = Directory('${Directory.systemTemp.path}/rezept_schatz');
  }

  try {
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
  } catch (_) {}

  return File('${targetDir.path}/$key.json');
}

Future<bool> saveRawData(String key, String content) async {
  try {
    final file = await _resolveStorageFile(key);
    await file.parent.create(recursive: true);
    // Write atomically via a temporary file so an interrupted write cannot corrupt saved credentials.
    final tmpFile = File('${file.path}.tmp');
    await tmpFile.writeAsString(content, flush: true);
    try {
      await tmpFile.rename(file.path);
    } catch (_) {
      // Fallback on Windows if target file is momentarily locked
      await file.writeAsString(content, flush: true);
      if (await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<String?> loadRawData(String key) async {
  try {
    final file = await _resolveStorageFile(key);
    if (await file.exists()) {
      final text = await file.readAsString();
      if (text.trim().isNotEmpty) {
        return text;
      }
    }
  } catch (_) {}
  return null;
}

Future<String> getStorageLocationDescription() async {
  try {
    final file = await _resolveStorageFile('rezept_schatz_storage');
    return file.path;
  } catch (_) {
    return 'Lokal (${Platform.operatingSystem})';
  }
}

