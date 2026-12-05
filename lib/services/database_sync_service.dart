import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/recipe_models.dart';
import 'http_overrides_io.dart';
import 'recipe_services.dart';

/// Exception thrown when database login fails (e.g. 401 Invalid Credentials).
class DatabaseAuthException implements Exception {
  final String message;
  const DatabaseAuthException(this.message);

  @override
  String toString() => message;
}

/// Summary of a database synchronization run.
class DatabaseSyncResult {
  final bool success;
  final bool requiresAuth;
  final int fetchedCount;
  final int addedCount;
  final int updatedCount;
  final String serverUrlUsed;
  final String message;
  final String? token;
  final List<Recipe> recipes;
  final List<RecipeCategory> categories;

  const DatabaseSyncResult({
    required this.success,
    this.requiresAuth = false,
    this.fetchedCount = 0,
    this.addedCount = 0,
    this.updatedCount = 0,
    required this.serverUrlUsed,
    required this.message,
    this.token,
    this.recipes = const [],
    this.categories = const [],
  });
}

/// Information about an available Flutter app update from the server.
class AppUpdateInfo {
  final String latestVersion;
  final int buildNumber;
  final String downloadUrl;
  final String releaseNotes;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.buildNumber,
    required this.downloadUrl,
    this.releaseNotes = '',
  });
}

/// Service that synchronizes recipes and categories with the Laravel MySQL backend
/// (`/api/v1/auth/login`, `/api/v1/sync/pull`, `/api/v1/recipes`, `/api/v1/categories`).
class DatabaseSyncService {
  static const String currentAppVersion = '1.2.0';
  static const int currentBuildNumber = 8;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool isServerUuid(String id) => _uuidPattern.hasMatch(id.trim());

  /// Checks `/api/v1/app-version` on the active server and returns [AppUpdateInfo] if a newer build exists.
  static Future<AppUpdateInfo?> checkForAppUpdate(
    String configuredServerUrl,
  ) async {
    for (final baseUrl in candidateBaseUrls(configuredServerUrl)) {
      try {
        final res = await _requestJson(
          method: 'GET',
          url: '$baseUrl/api/v1/app-version',
        );
        if (res.statusCode == 200 && res.json != null) {
          final data = res.json!['data'];
          if (data is Map<String, dynamic>) {
            final latestVersion = (data['latest_version'] ?? '').toString().trim();
            final buildNum = (data['build_number'] as num?)?.toInt() ?? 0;
            final downloadUrl = (data['download_url'] ?? '$baseUrl/download').toString().trim();
            final notes = (data['release_notes'] ?? '').toString().trim();
            if (buildNum > currentBuildNumber && latestVersion.isNotEmpty) {
              return AppUpdateInfo(
                latestVersion: latestVersion,
                buildNumber: buildNum,
                downloadUrl: downloadUrl,
                releaseNotes: notes,
              );
            }
            return null;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  /// Pushes a single created or edited recipe to the Laravel backend (2-way sync).
  static Future<({bool success, String? token, String? serverId, String message})>
      pushRecipeToServer({
    required String configuredServerUrl,
    required String email,
    required String password,
    String? existingToken,
    required Recipe recipe,
  }) async {
    final payload = <String, dynamic>{
      'title': recipe.title,
      'description': recipe.description,
      'portions': recipe.servings.clamp(1, 100),
      'prep_time_minutes': recipe.prepMinutes < 0 ? 0 : recipe.prepMinutes,
      'cook_time_minutes': recipe.cookMinutes < 0 ? 0 : recipe.cookMinutes,
      'rest_time_minutes': recipe.restMinutes < 0 ? 0 : recipe.restMinutes,
      'notes': recipe.notes,
      if (recipe.sourceUrl != null && recipe.sourceUrl!.startsWith('http'))
        'source_url': recipe.sourceUrl,
      'is_favorite': recipe.isFavorite,
      'is_shared': true,
      'ingredients': List.generate(recipe.ingredients.length, (i) {
        final ing = recipe.ingredients[i];
        return {
          'sort_order': i + 1,
          'name': ing.name,
          'amount_numeric': ing.amount,
          'unit': ing.unit,
          'amount_text': ing.quantityLabel,
        };
      }),
      'steps': List.generate(recipe.steps.length, (i) {
        return {
          'step_number': i + 1,
          'instruction': recipe.steps[i],
        };
      }),
    };

    final isExistingServerRecord = isServerUuid(recipe.id);

    for (final baseUrl in candidateBaseUrls(configuredServerUrl)) {
      try {
        var token = existingToken?.trim() ?? '';
        if (token.isEmpty) {
          if (email.trim().isEmpty || password.isEmpty) {
            return (
              success: false,
              token: null,
              serverId: null,
              message: 'Kein Login konfiguriert (nur lokal gespeichert).',
            );
          }
          token = await login(
            baseUrl: baseUrl,
            email: email,
            password: password,
          );
        }

        Future<({int statusCode, Map<String, dynamic>? json, String rawBody})>
            send(String activeToken) {
          return _requestJson(
            method: isExistingServerRecord ? 'PUT' : 'POST',
            url: isExistingServerRecord
                ? '$baseUrl/api/v1/recipes/${recipe.id}'
                : '$baseUrl/api/v1/recipes',
            bearerToken: activeToken,
            body: payload,
          );
        }

        var res = await send(token);
        if (res.statusCode == 401 && email.trim().isNotEmpty && password.isNotEmpty) {
          token = await login(
            baseUrl: baseUrl,
            email: email,
            password: password,
          );
          res = await send(token);
        }

        if (res.statusCode == 200 || res.statusCode == 201) {
          final serverId = res.json?['data']?['id']?.toString();
          return (
            success: true,
            token: token,
            serverId: (serverId != null && serverId.isNotEmpty)
                ? serverId
                : recipe.id,
            message: 'Rezept mit Server ($baseUrl) synchronisiert.',
          );
        }
      } catch (_) {}
    }

    return (
      success: false,
      token: existingToken,
      serverId: null,
      message: 'Offline gespeichert – Server-Upload fehlgeschlagen.',
    );
  }

  /// Deletes a recipe on the Laravel backend if it has a server UUID.
  static Future<bool> deleteRecipeOnServer({
    required String configuredServerUrl,
    required String email,
    required String password,
    String? existingToken,
    required String recipeId,
  }) async {
    if (!isServerUuid(recipeId)) return false;
    for (final baseUrl in candidateBaseUrls(configuredServerUrl)) {
      try {
        var token = existingToken?.trim() ?? '';
        if (token.isEmpty) {
          if (email.trim().isEmpty || password.isEmpty) return false;
          token = await login(baseUrl: baseUrl, email: email, password: password);
        }
        var res = await _requestJson(
          method: 'DELETE',
          url: '$baseUrl/api/v1/recipes/$recipeId',
          bearerToken: token,
        );
        if (res.statusCode == 401 && email.trim().isNotEmpty && password.isNotEmpty) {
          token = await login(baseUrl: baseUrl, email: email, password: password);
          res = await _requestJson(
            method: 'DELETE',
            url: '$baseUrl/api/v1/recipes/$recipeId',
            bearerToken: token,
          );
        }
        if (res.statusCode >= 200 && res.statusCode < 300) {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  /// Uploads a recipe photo (`multipart/form-data`, field `image`) to `POST /api/v1/recipes/{id}/image`.
  static Future<({bool success, String? imageUrl, String message})>
      uploadRecipeImage({
    required String configuredServerUrl,
    required String email,
    required String password,
    String? existingToken,
    required String recipeId,
    required List<int> imageBytes,
    String fileName = 'recipe_photo.jpg',
  }) async {
    if (!isServerUuid(recipeId) || imageBytes.isEmpty) {
      return (
        success: false,
        imageUrl: null,
        message: 'Ungültige Rezept-ID oder leeres Bild.',
      );
    }

    for (final baseUrl in candidateBaseUrls(configuredServerUrl)) {
      try {
        var token = existingToken?.trim() ?? '';
        if (token.isEmpty) {
          if (email.trim().isEmpty || password.isEmpty) {
            return (
              success: false,
              imageUrl: null,
              message: 'Nicht angemeldet.',
            );
          }
          token = await login(baseUrl: baseUrl, email: email, password: password);
        }

        Future<int> sendMultipart(String activeToken) async {
          final client = _createHttpClient();
          try {
            final uri = Uri.parse('$baseUrl/api/v1/recipes/$recipeId/image');
            final boundary =
                '----RezeptSchatzBoundary${DateTime.now().millisecondsSinceEpoch}';
            final req = await client.postUrl(uri);
            req.headers.set(HttpHeaders.acceptHeader, 'application/json');
            req.headers.set(
              HttpHeaders.authorizationHeader,
              'Bearer ${activeToken.trim()}',
            );
            req.headers.set(
              HttpHeaders.contentTypeHeader,
              'multipart/form-data; boundary=$boundary',
            );

            final headerBytes = utf8.encode(
              '--$boundary\r\n'
              'Content-Disposition: form-data; name="image"; filename="$fileName"\r\n'
              'Content-Type: image/jpeg\r\n\r\n',
            );
            final footerBytes = utf8.encode('\r\n--$boundary--\r\n');
            req.contentLength =
                headerBytes.length + imageBytes.length + footerBytes.length;
            req.add(headerBytes);
            req.add(imageBytes);
            req.add(footerBytes);

            final res = await req.close().timeout(const Duration(seconds: 25));
            await res.drain<void>();
            return res.statusCode;
          } finally {
            client.close(force: false);
          }
        }

        var status = await sendMultipart(token);
        if (status == 401 && email.trim().isNotEmpty && password.isNotEmpty) {
          token = await login(baseUrl: baseUrl, email: email, password: password);
          status = await sendMultipart(token);
        }

        if (status >= 200 && status < 300) {
          return (
            success: true,
            imageUrl: '${normalizeBaseUrl(baseUrl)}/api/v1/recipes/$recipeId/image',
            message: 'Rezeptfoto erfolgreich auf den Server hochgeladen.',
          );
        }
      } catch (_) {}
    }

    return (
      success: false,
      imageUrl: null,
      message: 'Foto-Upload zum Server fehlgeschlagen.',
    );
  }

  /// Changes the authenticated user's password on the Laravel server (`POST /api/v1/auth/password`).
  static Future<({bool success, String? token, String message})>
      changePasswordOnServer({
    required String configuredServerUrl,
    required String email,
    required String currentPassword,
    required String newPassword,
    String? existingToken,
  }) async {
    for (final baseUrl in candidateBaseUrls(configuredServerUrl)) {
      try {
        var token = existingToken?.trim() ?? '';
        if (token.isEmpty) {
          token = await login(
            baseUrl: baseUrl,
            email: email,
            password: currentPassword,
          );
        }

        Future<({int statusCode, Map<String, dynamic>? json, String rawBody})>
            send(String activeToken) {
          return _requestJson(
            method: 'POST',
            url: '$baseUrl/api/v1/auth/password',
            bearerToken: activeToken,
            body: {
              'current_password': currentPassword,
              'new_password': newPassword,
            },
          );
        }

        var res = await send(token);
        if (res.statusCode == 401) {
          token = await login(
            baseUrl: baseUrl,
            email: email,
            password: currentPassword,
          );
          res = await send(token);
        }

        if (res.statusCode == 200) {
          return (
            success: true,
            token: token,
            message: res.json?['message']?.toString() ??
                'Passwort erfolgreich auf dem Server geändert.',
          );
        }
        if (res.statusCode == 404) {
          return (
            success: false,
            token: token,
            message:
                'Bitte auf dem Raspberry Pi zuerst `git pull` ausführen, oder Passwort in der WebApp unter /account ändern.',
          );
        }
        final errMsg = res.json?['error']?['message']?.toString() ??
            res.json?['message']?.toString() ??
            'Passwortänderung fehlgeschlagen (HTTP ${res.statusCode}).';
        return (success: false, token: token, message: errMsg);
      } on DatabaseAuthException catch (authErr) {
        return (success: false, token: null, message: authErr.message);
      } catch (_) {}
    }
    return (
      success: false,
      token: existingToken,
      message: 'Server nicht erreichbar – Passwort wurde nicht geändert.',
    );
  }

  /// Sends a captured camera image (base64) to Google Gemini Vision API when an API key is configured.
  static Future<String?> analyzeImageWithGemini({
    required String apiKey,
    required String model,
    required List<int> imageBytes,
    required String mimeType,
    required String prompt,
  }) async {
    if (apiKey.trim().isEmpty) return null;
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}';
    final res = await _requestJson(
      method: 'POST',
      url: url,
      body: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Encode(imageBytes),
                },
              },
            ],
          },
        ],
      },
    );
    if (res.statusCode == 200 && res.json != null) {
      final candidates = res.json!['candidates'];
      if (candidates is List && candidates.isNotEmpty) {
        final parts = candidates.first['content']?['parts'];
        if (parts is List && parts.isNotEmpty) {
          return parts.first['text']?.toString();
        }
      }
    }
    return null;
  }
  static HttpClient _createHttpClient() {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);
    // Allow self-signed certificates only on trusted home/dev servers
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) =>
            isTrustedSelfSignedHost(host);
    return client;
  }

  /// Normalizes a base server URL (removes trailing slash and `/api/v1` suffix if present).
  static String normalizeBaseUrl(String rawUrl) {
    var url = rawUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/api/v1')) {
      url = url.substring(0, url.length - 7);
    } else if (url.endsWith('/api')) {
      url = url.substring(0, url.length - 4);
    }
    return url;
  }

  /// Default LAN fallback for the Raspberry Pi (pironman) when external port forwarding :8449
  /// is temporarily missing (e.g. after a Swisscom Internet-Box firmware update).
  static const String defaultLanFallbackUrl = 'https://192.168.1.119:8449';

  /// Builds candidate base URLs:
  /// - If an `internet-box.ch` host is used without port, also tries `:8449`.
  /// - If an `internet-box.ch` host is configured, adds the local Raspberry Pi LAN fallback
  ///   (`https://192.168.1.119:8449`) so syncing at home on Wi-Fi continues to work even if
  ///   external port forwarding 8449 was reset by the router.
  static List<String> candidateBaseUrls(String configuredUrl) {
    final primary = normalizeBaseUrl(configuredUrl);
    final candidates = <String>[primary];

    final uri = Uri.tryParse(primary);
    if (uri != null && uri.host.contains('internet-box.ch')) {
      if (!uri.hasPort) {
        final withPort = '${uri.scheme}://${uri.host}:8449';
        if (!candidates.contains(withPort)) {
          candidates.add(withPort);
        }
      }
      if (!candidates.contains(defaultLanFallbackUrl)) {
        candidates.add(defaultLanFallbackUrl);
      }
    }

    return candidates;
  }

  /// Formats HTTP/network errors into concise German messages without dumping raw HTML pages.
  static String formatFriendlyError(
    Object? error, {
    required String configuredServerUrl,
  }) {
    final raw = (error?.toString() ?? '').replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();

    if (error is TimeoutException ||
        lower.contains('timed out') ||
        lower.contains('timeoutexception')) {
      return 'Server unter $configuredServerUrl nicht erreichbar (Zeitüberschreitung). '
          'Bitte Raspberry Pi und Portweiterleitung 8449 in der Internet-Box prüfen.';
    }

    if (error is SocketException ||
        lower.contains('connection refused') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable')) {
      return 'Verbindung zu $configuredServerUrl fehlgeschlagen. '
          'Bitte Internetverbindung, Raspberry Pi und Portweiterleitung 8449 prüfen.';
    }

    if (lower.contains('<!doctype') || lower.contains('<html')) {
      final codeMatch = RegExp(r'HTTP\s*(\d{3})').firstMatch(raw);
      final code = codeMatch != null ? ' (HTTP ${codeMatch.group(1)})' : '';
      return 'Rezeptschatz-API unter $configuredServerUrl nicht gefunden$code. '
          'Bitte Server-URL (inkl. :8449) und Portweiterleitung in der Internet-Box prüfen.';
    }

    if (raw.isEmpty) {
      return 'Server unter $configuredServerUrl nicht erreichbar.';
    }
    return raw.length > 260 ? '${raw.substring(0, 257)}...' : raw;
  }

  /// Performs an HTTP JSON request using `dart:io` [HttpClient].
  static Future<({int statusCode, Map<String, dynamic>? json, String rawBody})>
      _requestJson({
    required String method,
    required String url,
    String? bearerToken,
    Map<String, dynamic>? body,
  }) async {
    final client = _createHttpClient();
    try {
      final uri = Uri.parse(url);
      final HttpClientRequest request;
      switch (method.toUpperCase()) {
        case 'POST':
          request = await client.postUrl(uri);
        case 'PUT':
          request = await client.putUrl(uri);
        case 'DELETE':
          request = await client.deleteUrl(uri);
        default:
          request = await client.getUrl(uri);
      }

      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (bearerToken != null && bearerToken.trim().isNotEmpty) {
        request.headers
            .set(HttpHeaders.authorizationHeader, 'Bearer ${bearerToken.trim()}');
      }

      if (body != null) {
        final encoded = utf8.encode(jsonEncode(body));
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/json; charset=utf-8',
        );
        request.contentLength = encoded.length;
        request.add(encoded);
      }

      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final rawBody = await response.transform(utf8.decoder).join();

      Map<String, dynamic>? decodedJson;
      if (rawBody.trim().startsWith('{')) {
        try {
          decodedJson = jsonDecode(rawBody) as Map<String, dynamic>;
        } catch (_) {}
      }

      return (
        statusCode: response.statusCode,
        json: decodedJson,
        rawBody: rawBody,
      );
    } finally {
      client.close(force: false);
    }
  }

  /// Sends a bug report or feature request to `POST /api/v1/feedback` so Laravel can email it directly.
  static Future<({bool success, String message})> sendFeedbackToServer({
    required String configuredServerUrl,
    required String type,
    required String area,
    required String title,
    required String description,
    required String appVersion,
    required String userName,
    required String userEmail,
    required String recipientEmail,
    String? bearerToken,
  }) async {
    final baseUrl = normalizeBaseUrl(configuredServerUrl);
    if (baseUrl.isEmpty) {
      return (success: false, message: 'Keine Server-URL konfiguriert.');
    }

    try {
      final res = await _requestJson(
        method: 'POST',
        url: '$baseUrl/api/v1/feedback',
        bearerToken: bearerToken,
        body: {
          'type': type,
          'area': area,
          'title': title,
          'description': description,
          'app_version': appVersion,
          'user_name': userName,
          'user_email': userEmail,
          'recipient_email': recipientEmail,
        },
      );

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final serverMsg = res.json?['message']?.toString().trim();
        return (
          success: true,
          message: (serverMsg != null && serverMsg.isNotEmpty)
              ? serverMsg
              : 'Meldung wurde direkt per E-Mail über den Server versendet.',
        );
      }

      final errMsg = res.json?['message']?.toString().trim();
      return (
        success: false,
        message: (errMsg != null && errMsg.isNotEmpty)
            ? errMsg
            : 'Server-Antwort HTTP ${res.statusCode}',
      );
    } catch (e) {
      return (
        success: false,
        message: 'Server nicht erreichbar: $e',
      );
    }
  }

  /// Authenticates against `POST /api/v1/auth/login` and returns a Sanctum Bearer token.
  static Future<String> login({
    required String baseUrl,
    required String email,
    required String password,
    String deviceName = 'Rezeptschatz Flutter App',
  }) async {
    final loginUrl = '${normalizeBaseUrl(baseUrl)}/api/v1/auth/login';
    final res = await _requestJson(
      method: 'POST',
      url: loginUrl,
      body: {
        'email': email.trim(),
        'password': password,
        'device_name': deviceName,
      },
    );

    if (res.statusCode == 200 || res.statusCode == 201) {
      final token = res.json?['data']?['token']?.toString();
      if (token != null && token.isNotEmpty) {
        return token;
      }
    }

    if (res.statusCode == 401 || res.statusCode == 422) {
      var errMsg = res.json?['error']?['message']?.toString() ??
          res.json?['message']?.toString() ??
          'Anmeldedaten (E-Mail oder Passwort) ungültig.';
      if (errMsg.startsWith('validation.')) {
        errMsg = 'Bitte E-Mail und Passwort vollständig eingeben.';
      }
      throw DatabaseAuthException(errMsg);
    }

    final rawDetail = res.json?['message']?.toString() ?? res.rawBody;
    if (rawDetail.trimLeft().toLowerCase().startsWith('<!doctype') ||
        rawDetail.trimLeft().toLowerCase().startsWith('<html')) {
      throw Exception(
        'Rezeptschatz-API unter $baseUrl nicht gefunden (HTTP ${res.statusCode}). '
        'Bitte Port :8449 und die Portweiterleitung in der Internet-Box prüfen.',
      );
    }

    throw Exception(
      'Login fehlgeschlagen (HTTP ${res.statusCode}): $rawDetail',
    );
  }

  /// Fetches all categories and recipes from the Laravel database (`/api/v1/sync/pull` & `/api/v1/recipes`).
  static Future<DatabaseSyncResult> fetchAllFromServer({
    required String configuredServerUrl,
    required String email,
    required String password,
    String? existingToken,
    required List<RecipeCategory> existingCategories,
  }) async {
    final urlsToTry = candidateBaseUrls(configuredServerUrl);
    Object? primaryError;
    Object? lastError;

    for (var i = 0; i < urlsToTry.length; i++) {
      final baseUrl = urlsToTry[i];
      try {
        return await _fetchFromSingleBaseUrl(
          baseUrl: baseUrl,
          email: email,
          password: password,
          existingToken: existingToken,
          existingCategories: existingCategories,
        );
      } on DatabaseAuthException catch (authErr) {
        return DatabaseSyncResult(
          success: false,
          requiresAuth: true,
          serverUrlUsed: baseUrl,
          message: authErr.message,
        );
      } catch (e) {
        if (i == 0) primaryError = e;
        lastError = e;
      }
    }

    final friendly = formatFriendlyError(
      primaryError ?? lastError,
      configuredServerUrl: urlsToTry.first,
    );
    return DatabaseSyncResult(
      success: false,
      serverUrlUsed: urlsToTry.first,
      message: friendly,
    );
  }

  static Future<DatabaseSyncResult> _fetchFromSingleBaseUrl({
    required String baseUrl,
    required String email,
    required String password,
    String? existingToken,
    required List<RecipeCategory> existingCategories,
  }) async {
    var token = existingToken?.trim() ?? '';

    // 1. Obtain token if we don't have one yet
    if (token.isEmpty) {
      token = await login(
        baseUrl: baseUrl,
        email: email,
        password: password,
      );
    }

    final rawRecipes = <Map<String, dynamic>>[];
    final rawCategories = <Map<String, dynamic>>[];
    final knownRecipeIds = <String>{};

    void addRawRecipe(Map<String, dynamic> item) {
      final id = (item['id'] ?? '').toString();
      final title = (item['title'] ?? '').toString().trim().toLowerCase();
      final key = id.isNotEmpty ? id : title;
      if (key.isNotEmpty && !knownRecipeIds.contains(key)) {
        knownRecipeIds.add(key);
        rawRecipes.add(item);
      }
    }

    // 2. Fetch categories directly from /api/v1/categories
    try {
      var catRes = await _requestJson(
        method: 'GET',
        url: '$baseUrl/api/v1/categories',
        bearerToken: token,
      );
      if (catRes.statusCode == 401) {
        token = await login(
          baseUrl: baseUrl,
          email: email,
          password: password,
        );
        catRes = await _requestJson(
          method: 'GET',
          url: '$baseUrl/api/v1/categories',
          bearerToken: token,
        );
      }
      if (catRes.statusCode == 200 && catRes.json != null) {
        final list = catRes.json!['data'];
        if (list is List) {
          for (final item in list) {
            if (item is Map<String, dynamic>) {
              rawCategories.add(item);
            }
          }
        }
      }
    } catch (_) {}

    // 3. Primary recipe fetch: paginated /api/v1/recipes?per_page=100 (supports 794+ recipes)
    var usedPagedRecipesApi = false;
    try {
      var firstPageRes = await _requestJson(
        method: 'GET',
        url: '$baseUrl/api/v1/recipes?per_page=100&page=1',
        bearerToken: token,
      );
      if (firstPageRes.statusCode == 401) {
        token = await login(
          baseUrl: baseUrl,
          email: email,
          password: password,
        );
        firstPageRes = await _requestJson(
          method: 'GET',
          url: '$baseUrl/api/v1/recipes?per_page=100&page=1',
          bearerToken: token,
        );
      }

      if (firstPageRes.statusCode == 200 && firstPageRes.json != null) {
        final data = firstPageRes.json!['data'];
        if (data is List) {
          usedPagedRecipesApi = true;
          for (final item in data) {
            if (item is Map<String, dynamic>) {
              addRawRecipe(item);
            }
          }

          final meta = firstPageRes.json!['meta'] as Map<String, dynamic>?;
          final lastPage = (meta?['last_page'] as num?)?.toInt() ?? 1;

          for (var page = 2; page <= lastPage && page <= 50; page++) {
            final pageRes = await _requestJson(
              method: 'GET',
              url: '$baseUrl/api/v1/recipes?per_page=100&page=$page',
              bearerToken: token,
            );
            if (pageRes.statusCode == 200 && pageRes.json != null) {
              final pageData = pageRes.json!['data'];
              if (pageData is List) {
                for (final item in pageData) {
                  if (item is Map<String, dynamic>) {
                    addRawRecipe(item);
                  }
                }
              }
            }
          }
        }
      }
    } catch (_) {}

    // 4. Secondary / Fallback fetch: /api/v1/sync/pull (cursor-based sync)
    try {
      var pullRes = await _requestJson(
        method: 'GET',
        url: '$baseUrl/api/v1/sync/pull?limit=100',
        bearerToken: token,
      );

      if (pullRes.statusCode == 401) {
        token = await login(
          baseUrl: baseUrl,
          email: email,
          password: password,
        );
        pullRes = await _requestJson(
          method: 'GET',
          url: '$baseUrl/api/v1/sync/pull?limit=100',
          bearerToken: token,
        );
      }

      if (pullRes.statusCode == 200 && pullRes.json != null) {
        void collectFromPullData(Map<String, dynamic> data) {
          final recs = data['recipes'];
          if (recs is List) {
            for (final item in recs) {
              if (item is Map<String, dynamic>) {
                addRawRecipe(item);
              }
            }
          }
          final cats = data['categories'];
          if (cats is List) {
            for (final item in cats) {
              if (item is Map<String, dynamic>) {
                rawCategories.add(item);
              }
            }
          }
        }

        var currentData = pullRes.json!['data'] as Map<String, dynamic>? ?? {};
        collectFromPullData(currentData);

        var safetyPages = 0;
        String? previousCursor;
        while (currentData['has_more'] == true &&
            currentData['next_cursor'] != null &&
            currentData['next_cursor'] != previousCursor &&
            safetyPages < 50) {
          safetyPages++;
          previousCursor = currentData['next_cursor'].toString();
          final cursor = Uri.encodeQueryComponent(previousCursor);
          final nextRes = await _requestJson(
            method: 'GET',
            url: '$baseUrl/api/v1/sync/pull?limit=100&cursor=$cursor',
            bearerToken: token,
          );
          if (nextRes.statusCode != 200 || nextRes.json == null) break;
          currentData = nextRes.json!['data'] as Map<String, dynamic>? ?? {};
          collectFromPullData(currentData);
        }
      } else if (!usedPagedRecipesApi) {
        throw Exception(
          'Server antwortete mit HTTP ${pullRes.statusCode} bei /api/v1/sync/pull',
        );
      }
    } catch (e) {
      if (!usedPagedRecipesApi) rethrow;
    }

    // 3. Map server categories & build UUID -> local category ID lookup
    final categoryLookupByUuid = <String, String>{};
    final activeRawCats = rawCategories
        .where((c) => c['deleted_at'] == null)
        .toList();

    final List<RecipeCategory> mergedCategories;
    if (activeRawCats.isNotEmpty) {
      mergedCategories = <RecipeCategory>[];
      final seenServerIds = <String>{};
      for (final rawCat in activeRawCats) {
        final serverId = (rawCat['id'] ?? '').toString().trim();
        final name = (rawCat['name'] ?? '').toString().trim();
        if (serverId.isEmpty || name.isEmpty) continue;
        if (!seenServerIds.add(serverId)) continue;

        final existingMatch = existingCategories.cast<RecipeCategory?>().firstWhere(
              (c) =>
                  c!.id.toLowerCase() == serverId.toLowerCase() ||
                  c.name.toLowerCase() == name.toLowerCase(),
              orElse: () => null,
            );

        final effectiveId = existingMatch?.id ?? serverId;
        categoryLookupByUuid[serverId] = effectiveId;
        mergedCategories.add(
          RecipeCategory(
            id: effectiveId,
            name: name,
            group: existingMatch?.group ?? CategoryGroup.mainIngredient,
            colorValue: rawCat['color'] != null &&
                    rawCat['color'].toString().trim().isNotEmpty
                ? _parseHexColor(rawCat['color'].toString())
                : (existingMatch?.colorValue ?? 0xFF2E7D32),
            keywords: existingMatch?.keywords ?? [name.toLowerCase()],
            emoji: (rawCat['icon'] != null &&
                    rawCat['icon'].toString().trim().isNotEmpty)
                ? rawCat['icon'].toString().trim()
                : (existingMatch?.emoji ?? _emojiForCategoryName(name)),
          ),
        );
      }
      mergedCategories.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    } else {
      mergedCategories = List<RecipeCategory>.from(existingCategories);
    }

    // 4. Convert active server recipes to Flutter Recipe models
    final syncedRecipes = <Recipe>[];
    for (final rawRec in rawRecipes) {
      if (rawRec['deleted_at'] != null) continue;
      final mapped = mapServerRecipeToFlutter(
        rawRec: rawRec,
        baseUrl: baseUrl,
        categoryLookupByUuid: categoryLookupByUuid,
        availableCategories: mergedCategories,
      );
      syncedRecipes.add(mapped);
    }

    return DatabaseSyncResult(
      success: true,
      fetchedCount: syncedRecipes.length,
      serverUrlUsed: baseUrl,
      token: token,
      recipes: syncedRecipes,
      categories: mergedCategories,
      message:
          '${syncedRecipes.length} Rezepte erfolgreich aus der Datenbank ($baseUrl) geladen.',
    );
  }

  /// Maps a single Laravel `RecipeResource` JSON object to a Flutter [Recipe].
  static Recipe mapServerRecipeToFlutter({
    required Map<String, dynamic> rawRec,
    required String baseUrl,
    required Map<String, String> categoryLookupByUuid,
    required List<RecipeCategory> availableCategories,
  }) {
    final id = (rawRec['id'] ?? '').toString();
    final title = (rawRec['title'] ?? 'Unbenanntes Rezept').toString().trim();
    final description = (rawRec['description'] ?? '').toString().trim();
    final portions = (rawRec['portions'] as num?)?.toInt() ??
        (rawRec['servings'] as num?)?.toInt() ??
        4;
    final prepMinutes = (rawRec['prep_time_minutes'] as num?)?.toInt() ??
        (rawRec['prepMinutes'] as num?)?.toInt() ??
        15;
    final cookMinutes = (rawRec['cook_time_minutes'] as num?)?.toInt() ??
        (rawRec['cookMinutes'] as num?)?.toInt() ??
        20;
    final restMinutes = (rawRec['rest_time_minutes'] as num?)?.toInt() ??
        (rawRec['restMinutes'] as num?)?.toInt() ??
        0;
    final notes = (rawRec['notes'] ?? '').toString();
    final sourceUrl = rawRec['source_url']?.toString() ??
        rawRec['sourceUrl']?.toString();
    final isFavorite = (rawRec['is_favorite'] as bool?) ??
        (rawRec['isFavorite'] as bool?) ??
        false;

    // Parse ingredients
    final ingredients = <Ingredient>[];
    final rawIngList = rawRec['ingredients'];
    if (rawIngList is List) {
      for (final item in rawIngList) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] ?? '').toString().trim();
          if (name.isEmpty) continue;
          final amountNum = (item['amount_numeric'] as num?)?.toDouble() ??
              (item['amount'] as num?)?.toDouble();
          final unit = (item['unit'] ?? '').toString().trim();
          final amountText = (item['amount_text'] ?? '').toString().trim();

          if (amountNum != null || unit.isNotEmpty) {
            ingredients.add(
              Ingredient(
                amount: amountNum,
                unit: unit,
                name: name,
              ),
            );
          } else if (amountText.isNotEmpty) {
            final parsed =
                RecipeServices.parseIngredientLine('$amountText $name');
            ingredients.add(parsed);
          } else {
            ingredients.add(RecipeServices.parseIngredientLine(name));
          }
        }
      }
    }

    // Parse steps
    final steps = <String>[];
    final rawStepList = rawRec['steps'];
    if (rawStepList is List) {
      final sortedSteps = List<dynamic>.from(rawStepList);
      sortedSteps.sort((a, b) {
        if (a is Map && b is Map) {
          final sa = (a['step_number'] as num?)?.toInt() ?? 0;
          final sb = (b['step_number'] as num?)?.toInt() ?? 0;
          return sa.compareTo(sb);
        }
        return 0;
      });
      for (final st in sortedSteps) {
        if (st is Map<String, dynamic>) {
          final instr = (st['instruction'] ?? '').toString().trim();
          if (instr.isNotEmpty) steps.add(instr);
        } else if (st != null) {
          final instr = st.toString().trim();
          if (instr.isNotEmpty) steps.add(instr);
        }
      }
    }

    // Map categories
    final mappedCategoryIds = <String>{};
    final rawCatIds = rawRec['category_ids'] ?? rawRec['categoryIds'];
    if (rawCatIds is List) {
      for (final cid in rawCatIds) {
        final cidStr = cid.toString();
        if (categoryLookupByUuid.containsKey(cidStr)) {
          mappedCategoryIds.add(categoryLookupByUuid[cidStr]!);
        } else if (availableCategories.any((c) => c.id == cidStr)) {
          mappedCategoryIds.add(cidStr);
        }
      }
    }
    if (mappedCategoryIds.isEmpty) {
      mappedCategoryIds.addAll(
        RecipeServices.detectCategoryIds(
          title: title,
          description: description,
          ingredients: ingredients,
          availableCategories: availableCategories,
        ),
      );
    }

    // Parse or estimate nutrition
    final int calories = (rawRec['calories'] as num?)?.toInt() ??
        (rawRec['nutrition'] is Map
            ? ((rawRec['nutrition']['calories'] as num?)?.toInt() ?? 0)
            : 0);
    final int carbs = (rawRec['carbohydrates'] as num?)?.round() ??
        (rawRec['nutrition'] is Map
            ? ((rawRec['nutrition']['carbs'] as num?)?.toInt() ?? 0)
            : 0);
    final int fat = (rawRec['fat'] as num?)?.round() ??
        (rawRec['nutrition'] is Map
            ? ((rawRec['nutrition']['fat'] as num?)?.toInt() ?? 0)
            : 0);
    final int protein = (rawRec['protein'] as num?)?.round() ??
        (rawRec['nutrition'] is Map
            ? ((rawRec['nutrition']['protein'] as num?)?.toInt() ?? 0)
            : 0);

    final effectiveNutrition = calories > 0
        ? NutritionInfo(
            calories: calories,
            carbs: carbs > 0 ? carbs : 42,
            fat: fat > 0 ? fat : 18,
            protein: protein > 0 ? protein : 20,
          )
        : NutritionInfo(
            calories: (340 + ingredients.length * 28).clamp(240, 780),
            carbs: 44,
            fat: 18,
            protein: 21,
          );

    // Tags
    final tags = <String>{};
    final rawTags = rawRec['tags'];
    if (rawTags is List) {
      for (final t in rawTags) {
        final tStr = t is Map ? (t['name'] ?? '').toString() : t.toString();
        if (tStr.trim().isNotEmpty) {
          tags.add(tStr.trim().startsWith('#') ? tStr.trim() : '#${tStr.trim()}');
        }
      }
    }
    if ((prepMinutes + cookMinutes) <= 30) {
      tags.add('#Schnell (< 30 Min.)');
    }
    if (tags.isEmpty) {
      tags.add('#Rezeptschatz');
    }

    // Image URL resolution
    String? imageUrl;
    final rawImagePath = rawRec['image_path']?.toString().trim();
    final rawImageUrl = (rawRec['image_url'] ?? rawRec['imageUrl'] ?? rawRec['image'])?.toString().trim();
    final hasImage = (rawRec['has_image'] as bool?) ?? (rawImagePath != null && rawImagePath.isNotEmpty);

    if (rawImageUrl != null && rawImageUrl.startsWith('http')) {
      imageUrl = rawImageUrl;
    } else if (rawImagePath != null && rawImagePath.startsWith('http')) {
      imageUrl = rawImagePath;
    } else if (rawImagePath != null && rawImagePath.startsWith('/storage/')) {
      imageUrl = '${normalizeBaseUrl(baseUrl)}$rawImagePath';
    } else if (hasImage && id.isNotEmpty) {
      imageUrl = '${normalizeBaseUrl(baseUrl)}/api/v1/recipes/$id/image';
    }

    final createdAt = DateTime.tryParse(
          (rawRec['created_at'] ?? rawRec['createdAt'] ?? '').toString(),
        ) ??
        DateTime.now();

    return Recipe(
      id: id.isNotEmpty
          ? id
          : 'db-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      description: description.isNotEmpty
          ? description
          : 'Synchronisiert aus Ihrer Rezeptschatz-Datenbank.',
      imageUrl: imageUrl,
      visualTheme: _inferVisualTheme(title, mappedCategoryIds),
      prepMinutes: prepMinutes,
      cookMinutes: cookMinutes,
      restMinutes: restMinutes,
      servings: portions,
      nutrition: effectiveNutrition,
      ingredients: ingredients,
      steps: steps,
      categoryIds: mappedCategoryIds.toList(),
      tags: tags.toList(),
      notes: notes,
      sourceUrl: sourceUrl,
      isFavorite: isFavorite,
      createdAt: createdAt,
    );
  }

  static String _inferVisualTheme(String title, Set<String> categoryIds) {
    return Recipe.inferTheme(title, categoryIds);
  }

  static String _slugifyCategoryName(String name) {
    return name
        .toLowerCase()
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  static int _parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return 0xFF2E7D32;
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      return int.tryParse('FF$clean', radix: 16) ?? 0xFF2E7D32;
    }
    return 0xFF2E7D32;
  }

  static String _emojiForCategoryName(String name) {
    final l = name.toLowerCase();
    if (l.contains('fleisch')) return '🥩';
    if (l.contains('geflügel') || l.contains('poulet')) return '🍗';
    if (l.contains('fisch')) return '🐟';
    if (l.contains('teigwaren') || l.contains('pasta')) return '🍝';
    if (l.contains('reis')) return '🍚';
    if (l.contains('kartoffel')) return '🥔';
    if (l.contains('gemüse')) return '🥦';
    if (l.contains('pilz')) return '🍄';
    if (l.contains('käse')) return '🧀';
    if (l.contains('suppe')) return '🥣';
    if (l.contains('salat')) return '🥗';
    if (l.contains('backen') || l.contains('brot')) return '🥖';
    if (l.contains('dessert') || l.contains('süss')) return '🍰';
    return '🍽️';
  }
}
