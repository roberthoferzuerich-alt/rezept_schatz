import 'dart:convert';
import '../models/recipe_models.dart';
import 'local_storage.dart' as platform_storage;

class LocalStorageService {
  static const String _storageKey = 'rezept_schatz_storage';

  /// Saves the complete app state (recipes, categories, tags, shopping list, meal plan, server settings) to local disk.
  static Future<bool> saveAppState({
    required List<Recipe> recipes,
    required List<RecipeCategory> categories,
    required List<String> tags,
    required List<ShoppingItem> shoppingList,
    required List<PlannedMeal> mealPlan,
    required List<RecipeBookmark> bookmarks,
    required String userName,
    required String userEmail,
    required String userPassword,
    required String apiToken,
    Map<String, String> tokensByEmail = const {},
    Map<String, String> passwordsByEmail = const {},
    required String prodServerUrl,
    required String devServerUrl,
    required bool useProdServer,
    required String geminiModel,
    required String geminiApiKey,
    required bool kidAndKitchenMode,
    bool darkMode = false,
    DateTime? lastSyncedAt,
    int lastSyncedCount = 0,
  }) async {
    try {
      final payload = {
        'version': '1.0',
        'savedAt': DateTime.now().toIso8601String(),
        'recipes': recipes.map((r) => r.toJson()).toList(),
        'categories': categories.map((c) => c.toJson()).toList(),
        'tags': tags,
        'shoppingList': shoppingList.map((s) => s.toJson()).toList(),
        'mealPlan': mealPlan.map((m) => m.toJson()).toList(),
        'bookmarks': bookmarks.map((b) => b.toJson()).toList(),
        'settings': {
          'userName': userName,
          'userEmail': userEmail,
          'userPassword': userPassword,
          'apiToken': apiToken,
          'tokensByEmail': tokensByEmail,
          'passwordsByEmail': passwordsByEmail,
          'prodServerUrl': prodServerUrl,
          'devServerUrl': devServerUrl,
          'useProdServer': useProdServer,
          'geminiModel': geminiModel,
          'geminiApiKey': geminiApiKey,
          'kidAndKitchenMode': kidAndKitchenMode,
          'darkMode': darkMode,
          'lastSyncedAt': lastSyncedAt?.toIso8601String(),
          'lastSyncedCount': lastSyncedCount,
        },
      };

      final jsonString = jsonEncode(payload);
      return await platform_storage.saveRawData(_storageKey, jsonString);
    } catch (_) {
      return false;
    }
  }

  /// Loads the persisted app state from disk.
  /// Returns null if no local data exists yet or if parsing fails.
  static Future<Map<String, dynamic>?> loadAppState() async {
    try {
      final jsonString = await platform_storage.loadRawData(_storageKey);
      if (jsonString == null || jsonString.trim().isEmpty) {
        return null;
      }
      final decoded = jsonDecode(jsonString);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  /// Returns a human-readable description of where local data is stored on this device.
  static Future<String> getStoragePath() {
    return platform_storage.getStorageLocationDescription();
  }
}

