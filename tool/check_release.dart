import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final errors = <String>[];
  String? tagArg;

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--tag' && i + 1 < args.length) {
      tagArg = args[i + 1].trim();
      i++;
    } else if (args[i].startsWith('--tag=')) {
      tagArg = args[i].substring('--tag='.length).trim();
    }
  }

  final envRefName = Platform.environment['GITHUB_REF_NAME']?.trim();
  final effectiveTag = (tagArg != null && tagArg.isNotEmpty)
      ? tagArg
      : (envRefName != null && envRefName.startsWith('v') ? envRefName : null);

  stdout.writeln('=== Flutter Release-Prüfung ===');

  // 1. pubspec.yaml prüfen
  final pubspecFile = File('pubspec.yaml');
  String? pubspecVersion;
  String? pubspecRawVersion;

  if (!pubspecFile.existsSync()) {
    errors.add('pubspec.yaml wurde nicht gefunden.');
  } else {
    final content = pubspecFile.readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+(?:\+\d+)?)\s*$',
      multiLine: true,
    ).firstMatch(content);

    if (match == null) {
      errors.add(
        'Keine gültige Semver-Version (X.Y.Z oder X.Y.Z+B) in pubspec.yaml gefunden.',
      );
    } else {
      pubspecRawVersion = match.group(1)!;
      pubspecVersion = pubspecRawVersion.split('+').first;
      stdout.writeln(
        '[OK] pubspec.yaml Version: $pubspecRawVersion (Semver: $pubspecVersion)',
      );
    }
  }

  // 2. Git-Tag / GITHUB_REF_NAME prüfen (falls gesetzt)
  if (effectiveTag != null && pubspecVersion != null) {
    final normalizedTag =
        effectiveTag.startsWith('v') ? effectiveTag.substring(1) : effectiveTag;
    final tagSemver = normalizedTag.split('+').first;
    if (tagSemver != pubspecVersion) {
      errors.add(
        'Tag "$effectiveTag" stimmt nicht mit pubspec.yaml-Version "$pubspecVersion" überein.',
      );
    } else {
      stdout.writeln(
        '[OK] Tag "$effectiveTag" stimmt mit pubspec.yaml ($pubspecVersion) überein.',
      );
    }
  } else if (effectiveTag == null) {
    stdout.writeln('[OK] Kein Release-Tag angegeben (Tag-Abgleich übersprungen).');
  }

  // 3. assets/md/releases.json prüfen
  final releasesFile = File('assets/md/releases.json');
  const allowedTypes = {'feature', 'improvement', 'fix'};
  final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  final semverPattern = RegExp(r'^\d+\.\d+\.\d+$');

  if (!releasesFile.existsSync()) {
    errors.add('assets/md/releases.json wurde nicht gefunden.');
  } else {
    try {
      final decoded = jsonDecode(releasesFile.readAsStringSync());
      if (decoded is! List || decoded.isEmpty) {
        errors.add(
          'assets/md/releases.json muss ein nicht-leeres JSON-Array enthalten.',
        );
      } else {
        final seenVersions = <String>{};
        String? firstVersion;

        for (var i = 0; i < decoded.length; i++) {
          final item = decoded[i];
          if (item is! Map<String, dynamic>) {
            errors.add('releases.json[$i] ist kein JSON-Objekt.');
            continue;
          }

          final version = item['version'];
          final date = item['date'];
          final title = item['title'];
          final summary = item['summary'];
          final changes = item['changes'];

          if (version is! String || !semverPattern.hasMatch(version.trim())) {
            errors.add(
              'releases.json[$i].version fehlt oder ist keine gültige Semver-Version (X.Y.Z).',
            );
          } else {
            final v = version.trim();
            firstVersion ??= v;
            if (!seenVersions.add(v)) {
              errors.add('Doppelte Version "$v" in assets/md/releases.json.');
            }
          }

          if (date is! String || !datePattern.hasMatch(date.trim())) {
            errors.add(
              'releases.json[$i].date fehlt oder hat nicht das Format YYYY-MM-DD.',
            );
          }

          if (title is! String || title.trim().isEmpty) {
            errors.add('releases.json[$i].title fehlt oder ist leer.');
          }

          if (summary is! String || summary.trim().isEmpty) {
            errors.add('releases.json[$i].summary fehlt oder ist leer.');
          }

          if (changes is! List || changes.isEmpty) {
            errors.add(
              'releases.json[$i].changes muss eine nicht-leere Liste sein.',
            );
          } else {
            for (var j = 0; j < changes.length; j++) {
              final change = changes[j];
              if (change is! Map<String, dynamic>) {
                errors.add('releases.json[$i].changes[$j] ist kein Objekt.');
                continue;
              }
              final type = change['type'];
              final text = change['text'];
              if (type is! String || !allowedTypes.contains(type.trim())) {
                errors.add(
                  'releases.json[$i].changes[$j].type "$type" ist ungültig (erlaubt: feature, improvement, fix).',
                );
              }
              if (text is! String || text.trim().isEmpty) {
                errors.add(
                  'releases.json[$i].changes[$j].text fehlt oder ist leer.',
                );
              }
            }
          }
        }

        if (pubspecVersion != null && firstVersion != null) {
          if (firstVersion != pubspecVersion) {
            errors.add(
              'Neuester Eintrag in assets/md/releases.json ("$firstVersion") stimmt nicht mit pubspec.yaml ("$pubspecVersion") überein.',
            );
          } else {
            stdout.writeln(
              '[OK] assets/md/releases.json gültig (${decoded.length} Releases, aktuell: v$firstVersion).',
            );
          }
        }
      }
    } catch (e) {
      errors.add('assets/md/releases.json enthält ungültiges JSON: $e');
    }
  }

  // 4. RELEASE_NOTES.md prüfen
  final releaseNotesFile = File('RELEASE_NOTES.md');
  if (!releaseNotesFile.existsSync()) {
    errors.add('RELEASE_NOTES.md wurde nicht gefunden.');
  } else {
    final notes = releaseNotesFile.readAsStringSync().trim();
    if (notes.isEmpty) {
      errors.add('RELEASE_NOTES.md ist leer.');
    } else if (pubspecVersion != null && !notes.contains(pubspecVersion)) {
      errors.add(
        'RELEASE_NOTES.md erwähnt die aktuelle Version "$pubspecVersion" nicht.',
      );
    } else {
      stdout.writeln(
        '[OK] RELEASE_NOTES.md vorhanden und enthält Version $pubspecVersion.',
      );
    }
  }

  if (errors.isNotEmpty) {
    stderr.writeln('\nRelease-Prüfung fehlgeschlagen:');
    for (final error in errors) {
      stderr.writeln('[FEHLER] $error');
    }
    exit(1);
  }

  stdout.writeln('[OK] Alle Release-Prüfungen erfolgreich bestanden.');
}
