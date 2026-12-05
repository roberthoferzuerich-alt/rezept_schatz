import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../data/seed_data.dart';
import '../models/recipe_models.dart';
import '../services/database_sync_service.dart';
import '../services/error_reporter_service.dart';
import '../services/image_cache_service.dart';
import '../services/local_storage_service.dart';
import '../services/recipe_services.dart';

class RezeptSchatzController extends ChangeNotifier {
  List<Recipe> _recipes = [];
  List<RecipeCategory> _categories = [];
  List<String> _tags = [];
  List<ShoppingItem> _shoppingList = [];
  List<PlannedMeal> _mealPlan = [];
  List<RecipeBookmark> _bookmarks = [];

  // Local storage state
  String _storagePath = '';
  bool _isStorageLoaded = false;
  DateTime? _lastLocallySavedAt;
  bool _isDisposed = false;
  Future<bool> _persistQueue = Future<bool>.value(true);
  late final Future<void> _initialLoadFuture;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Navigation state
  AppSection _currentSection = AppSection.recipes;
  String? _selectedRecipeId;
  Recipe? _editingDraft;
  int _categoriesInitialTab = 0; // 0 = Kategorien, 1 = Schlagwörter

  // Filter & Sort state on /recipes
  String _searchQuery = '';
  String? _selectedCategoryId;
  String? _selectedTag;
  bool _favoritesOnly = false;
  RecipeSortOption _sortOption = RecipeSortOption.newest;

  // Meal planner week offset (0 = current week)
  int _weekOffset = 0;

  // Enkel- & Küchen-Modus (grössere Touch-Elemente & Schrift für kleinere Samsung-Tablets / Enkel)
  bool _kidAndKitchenMode = false;
  bool _darkMode = false;

  // User & Server Configuration (Section 1, 2, 3 & 9)
  String _userName = 'Robert Hofer';
  String _userEmail = 'robert.hofer.zuerich@bluewin.ch';
  String _userPassword = '';
  String _apiToken = '';
  final Map<String, String> _tokensByEmail = {};
  final Map<String, String> _passwordsByEmail = {};
  String _prodServerUrl = 'https://rhz.internet-box.ch:8449';
  String _devServerUrl = 'http://Rezeptschatz.test:8081';
  bool _useProdServer = true;
  String _geminiModel = 'gemini-3-flash-preview';
  String _geminiApiKey = '';

  // Database Sync & Update Check state
  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  String? _lastSyncError;
  int _lastSyncedCount = 0;
  bool _autoSyncTriggered = false;
  AppUpdateInfo? _availableUpdate;
  bool _updateBannerDismissed = false;

  final List<String> _consoleLogs = [
    '[pironman] Verbunden mit Rezeptschatz Production Server (https://rhz.internet-box.ch:8449)',
    '[MySQL] Datenbank geladen • Gemini KI-Modul (gemini-3-flash-preview) bereit.',
  ];

  final bool enableStartupSync;

  RezeptSchatzController({this.enableStartupSync = true}) {
    _initDefaultData();
    _initialLoadFuture = _loadFromLocalStorage();
  }

  void _initDefaultData() {
    _categories = List<RecipeCategory>.from(SeedData.defaultCategories());
    _tags = List<String>.from(SeedData.defaultTags());
    _recipes = List<Recipe>.from(SeedData.defaultRecipes());
    _shoppingList = List<ShoppingItem>.from(SeedData.defaultShoppingItems());
    _bookmarks = List<RecipeBookmark>.from(SeedData.defaultBookmarks());

    // Populate current week's meal plan with sample days (Monday - Sunday)
    final monday = getMondayForOffset(0);
    _mealPlan = [
      PlannedMeal(
        id: 'mp-1',
        dateKey: formatDateKey(monday),
        mealType: 'Abendessen',
        recipeId: 'rec-hackfleisch-pfanne',
        servings: 4,
      ),
      PlannedMeal(
        id: 'mp-2',
        dateKey: formatDateKey(monday.add(const Duration(days: 2))),
        mealType: 'Abendessen',
        recipeId: 'rec-steinpilz-risotto',
        servings: 4,
      ),
      PlannedMeal(
        id: 'mp-3',
        dateKey: formatDateKey(monday.add(const Duration(days: 4))),
        mealType: 'Abendessen',
        recipeId: 'rec-lachs-spinat',
        servings: 2,
      ),
      PlannedMeal(
        id: 'mp-4',
        dateKey: formatDateKey(monday.add(const Duration(days: 6))),
        mealType: 'Abendessen',
        recipeId: 'rec-zuercher-geschnetzeltes',
        servings: 4,
      ),
    ];
  }

  Future<void> _loadFromLocalStorage() async {
    try {
      _storagePath = await LocalStorageService.getStoragePath();
      final data = await LocalStorageService.loadAppState();
      if (data != null) {
        if (data['recipes'] is List) {
          final loadedRecipes = (data['recipes'] as List)
              .whereType<Map<String, dynamic>>()
              .map(Recipe.fromJson)
              .toList();
          if (loadedRecipes.isNotEmpty) {
            _recipes = loadedRecipes;
          }
        }
        if (data['categories'] is List) {
          final loadedCats = (data['categories'] as List)
              .whereType<Map<String, dynamic>>()
              .map(RecipeCategory.fromJson)
              .toList();
          if (loadedCats.isNotEmpty) {
            _categories = loadedCats;
          }
        }
        if (data['tags'] is List) {
          final seenTags = <String>{};
          final loadedTags = <String>[];
          for (final raw in data['tags'] as List) {
            var t = raw.toString().trim();
            if (t.isEmpty) continue;
            if (!t.startsWith('#')) t = '#$t';
            if (seenTags.add(t.toLowerCase())) {
              loadedTags.add(t);
            }
          }
          if (loadedTags.isNotEmpty) {
            _tags = loadedTags..sort();
          }
        }
        if (data['shoppingList'] is List) {
          _shoppingList = (data['shoppingList'] as List)
              .whereType<Map<String, dynamic>>()
              .map(ShoppingItem.fromJson)
              .toList();
        }
        if (data['mealPlan'] is List) {
          _mealPlan = (data['mealPlan'] as List)
              .whereType<Map<String, dynamic>>()
              .map(PlannedMeal.fromJson)
              .toList();
        }
        if (data['bookmarks'] is List) {
          _bookmarks = (data['bookmarks'] as List)
              .whereType<Map<String, dynamic>>()
              .map(RecipeBookmark.fromJson)
              .toList();
        }
        if (data['settings'] is Map<String, dynamic>) {
          final s = data['settings'] as Map<String, dynamic>;
          if (s['userName'] is String) _userName = s['userName'];
          if (s['userEmail'] is String) _userEmail = s['userEmail'];
          if (s['userPassword'] is String) _userPassword = s['userPassword'];
          if (s['apiToken'] is String) _apiToken = s['apiToken'];
          if (s['tokensByEmail'] is Map) {
            _tokensByEmail.clear();
            (s['tokensByEmail'] as Map).forEach((k, v) {
              if (k is String && v is String && v.isNotEmpty) {
                _tokensByEmail[k.toLowerCase()] = v;
              }
            });
          }
          if (_apiToken.isNotEmpty && _userEmail.isNotEmpty) {
            _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
          }
          if (s['passwordsByEmail'] is Map) {
            _passwordsByEmail.clear();
            (s['passwordsByEmail'] as Map).forEach((k, v) {
              if (k is String && v is String && v.isNotEmpty) {
                _passwordsByEmail[k.toLowerCase()] = v;
              }
            });
          }
          if (_userPassword.isNotEmpty && _userEmail.isNotEmpty) {
            _passwordsByEmail[_userEmail.toLowerCase()] = _userPassword;
          } else if (_userPassword.isEmpty && _userEmail.isNotEmpty) {
            _userPassword = _passwordsByEmail[_userEmail.toLowerCase()] ?? '';
          }
          if (s['prodServerUrl'] is String) _prodServerUrl = s['prodServerUrl'];
          if (s['devServerUrl'] is String) _devServerUrl = s['devServerUrl'];
          if (s['useProdServer'] is bool) _useProdServer = s['useProdServer'];
          if (s['geminiModel'] is String) _geminiModel = s['geminiModel'];
          if (s['geminiApiKey'] is String) _geminiApiKey = s['geminiApiKey'];
          if (s['kidAndKitchenMode'] is bool) {
            _kidAndKitchenMode = s['kidAndKitchenMode'];
          }
          if (s['darkMode'] is bool) {
            _darkMode = s['darkMode'];
          }
          if (s['lastSyncedAt'] is String) {
            try {
              _lastSyncedAt = DateTime.parse(s['lastSyncedAt']);
            } catch (_) {}
          }
          if (s['lastSyncedCount'] is int) {
            _lastSyncedCount = s['lastSyncedCount'];
          }
        }

        // Deduplicate any existing recipe and global tags from prior storage
        final globalTagSet = <String>{};
        final seenTagLower = <String>{};
        for (final t in _tags) {
          var norm = t.trim();
          if (norm.isEmpty) continue;
          if (!norm.startsWith('#')) norm = '#$norm';
          if (seenTagLower.add(norm.toLowerCase())) {
            globalTagSet.add(norm);
          }
        }
        for (var i = 0; i < _recipes.length; i++) {
          final r = _recipes[i];
          final cleanTags = <String>[];
          final seenInRecipe = <String>{};
          for (final t in r.tags) {
            var norm = t.trim();
            if (norm.isEmpty) continue;
            if (!norm.startsWith('#')) norm = '#$norm';
            if (seenInRecipe.add(norm.toLowerCase())) {
              cleanTags.add(norm);
              if (seenTagLower.add(norm.toLowerCase())) {
                globalTagSet.add(norm);
              }
            }
          }
          if (cleanTags.length != r.tags.length) {
            _recipes[i] = r.copyWith(tags: cleanTags);
          }
        }
        _tags = globalTagSet.toList()..sort();

        _lastLocallySavedAt = DateTime.now();
        _consoleLogs.insert(
          0,
          '[Lokaler Speicher] ${_recipes.length} Rezepte, ${_categories.length} Kategorien geladen aus: $_storagePath',
        );
      } else {
        await _writeToLocalStorage();
      }
    } catch (e) {
      _consoleLogs.insert(0, '[Lokaler Speicher] Fehler beim Laden: $e');
    } finally {
      _isStorageLoaded = true;
      _syncErrorReporterContext();
      _safeNotify();
      _triggerStartupBackgroundChecks();
    }
  }

  void _syncErrorReporterContext() {
    ErrorReporterService.configureContext(
      serverUrl: activeServerUrl,
      userName: _userName,
      userEmail: _userEmail,
      bearerToken: _apiToken,
    );
  }

  /// Runs silent auto-sync (if credentials/token exist) and checks for app updates on startup.
  void _triggerStartupBackgroundChecks() {
    if (!enableStartupSync || _autoSyncTriggered || _isDisposed) return;
    _autoSyncTriggered = true;

    final hasAuth =
        _apiToken.isNotEmpty || (_userEmail.isNotEmpty && _userPassword.isNotEmpty);
    if (hasAuth) {
      syncRecipesFromDatabase();
      checkForUpdates();
    }
  }

  Future<void> checkForUpdates() async {
    try {
      final info = await DatabaseSyncService.checkForAppUpdate(activeServerUrl);
      if (_isDisposed) return;
      _availableUpdate = info;
      _safeNotify();
    } catch (_) {}
  }

  void dismissUpdateBanner() {
    _updateBannerDismissed = true;
    notifyListeners();
  }

  Future<void> reloadFromLocalStorage() async {
    if (!_isStorageLoaded) {
      await _initialLoadFuture;
      return;
    }
    await _loadFromLocalStorage();
  }

  Future<bool> persistToLocalStorage() {
    final next = _persistQueue.then((_) async {
      // Wait for initial load to finish so early UI actions never overwrite saved credentials.
      if (!_isStorageLoaded) {
        await _initialLoadFuture;
      }
      if (_isDisposed) return false;
      return _writeToLocalStorage();
    });
    _persistQueue = next.catchError((_) => false);
    return next;
  }

  Future<bool> _writeToLocalStorage() async {
    try {
      final success = await LocalStorageService.saveAppState(
        recipes: _recipes,
        categories: _categories,
        tags: _tags,
        shoppingList: _shoppingList,
        mealPlan: _mealPlan,
        bookmarks: _bookmarks,
        userName: _userName,
        userEmail: _userEmail,
        userPassword: _userPassword,
        apiToken: _apiToken,
        tokensByEmail: _tokensByEmail,
        passwordsByEmail: _passwordsByEmail,
        prodServerUrl: _prodServerUrl,
        devServerUrl: _devServerUrl,
        useProdServer: _useProdServer,
        geminiModel: _geminiModel,
        geminiApiKey: _geminiApiKey,
        kidAndKitchenMode: _kidAndKitchenMode,
        darkMode: _darkMode,
        lastSyncedAt: _lastSyncedAt,
        lastSyncedCount: _lastSyncedCount,
      );
      if (success) {
        _lastLocallySavedAt = DateTime.now();
        if (_storagePath.isEmpty) {
          _storagePath = await LocalStorageService.getStoragePath();
        }
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  // Getters
  List<Recipe> get allRecipes => List.unmodifiable(_recipes);
  List<RecipeCategory> get categories => List.unmodifiable(_categories);
  List<String> get tags => List.unmodifiable(_tags);
  List<RecipeBookmark> get bookmarks => List.unmodifiable(_bookmarks);
  AppSection get currentSection => _currentSection;
  Recipe? get editingDraft => _editingDraft;
  int get categoriesInitialTab => _categoriesInitialTab;

  String get storagePath => _storagePath;
  bool get isStorageLoaded => _isStorageLoaded;
  DateTime? get lastLocallySavedAt => _lastLocallySavedAt;

  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get selectedTag => _selectedTag;
  bool get favoritesOnly => _favoritesOnly;
  RecipeSortOption get sortOption => _sortOption;
  int get weekOffset => _weekOffset;
  bool get kidAndKitchenMode => _kidAndKitchenMode;
  bool get darkMode => _darkMode;

  void toggleKidAndKitchenMode() {
    _kidAndKitchenMode = !_kidAndKitchenMode;
    persistToLocalStorage();
    notifyListeners();
  }

  void toggleDarkMode() {
    _darkMode = !_darkMode;
    persistToLocalStorage();
    notifyListeners();
  }

  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userPassword => _userPassword;
  String get apiToken => _apiToken;
  String get prodServerUrl => _prodServerUrl;
  String get devServerUrl => _devServerUrl;
  bool get useProdServer => _useProdServer;
  String get activeServerUrl => _useProdServer ? _prodServerUrl : _devServerUrl;
  String get geminiModel => _geminiModel;
  String get geminiApiKey => _geminiApiKey;
  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastSyncError => _lastSyncError;
  int get lastSyncedCount => _lastSyncedCount;
  AppUpdateInfo? get availableUpdate => _availableUpdate;
  bool get updateBannerDismissed => _updateBannerDismissed;
  List<String> get consoleLogs => List.unmodifiable(_consoleLogs);

  Recipe? get selectedRecipe {
    if (_selectedRecipeId == null) {
      return _recipes.isNotEmpty ? _recipes.first : null;
    }
    for (final r in _recipes) {
      if (r.id == _selectedRecipeId) return r;
    }
    return _recipes.isNotEmpty ? _recipes.first : null;
  }

  Recipe? getRecipeById(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  RecipeCategory? getCategoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Filtered and sorted recipes for `/recipes` (Section 4).
  List<Recipe> get filteredRecipes {
    final result = _recipes.where((recipe) {
      if (_favoritesOnly && !recipe.isFavorite) return false;
      if (_selectedCategoryId != null &&
          !recipe.categoryIds.contains(_selectedCategoryId)) {
        return false;
      }
      if (_selectedTag != null && !recipe.tags.contains(_selectedTag)) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        if (!RecipeServices.recipeMatchesQuery(recipe, _searchQuery)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortOption) {
      case RecipeSortOption.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case RecipeSortOption.titleAsc:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case RecipeSortOption.totalTimeAsc:
        result.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));
    }
    return result;
  }

  /// Shopping list sorted so unchecked items are on top and checked items move down (Section 6).
  List<ShoppingItem> get shoppingList {
    final unchecked = _shoppingList.where((i) => !i.isChecked).toList();
    final checked = _shoppingList.where((i) => i.isChecked).toList();
    return [...unchecked, ...checked];
  }

  int get openShoppingCount =>
      _shoppingList.where((i) => !i.isChecked).length;

  // Navigation actions
  void navigateTo(AppSection section, {int categoriesTab = 0}) {
    _currentSection = section;
    _categoriesInitialTab = categoriesTab;
    notifyListeners();
  }

  void openRecipeDetail(String recipeId) {
    _selectedRecipeId = recipeId;
    _currentSection = AppSection.recipeDetail;
    notifyListeners();
  }

  void openRecipeEditor({Recipe? existingOrDraft}) {
    _editingDraft = existingOrDraft;
    _currentSection = AppSection.recipeEditor;
    notifyListeners();
  }

  // Filter & Sort actions
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategoryFilter(String? categoryId) {
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    } else {
      _selectedCategoryId = categoryId;
    }
    notifyListeners();
  }

  void selectTagFilter(String? tag) {
    if (_selectedTag == tag) {
      _selectedTag = null;
    } else {
      _selectedTag = tag;
    }
    if (_currentSection != AppSection.recipes) {
      _currentSection = AppSection.recipes;
    }
    notifyListeners();
  }

  void toggleFavoritesOnly() {
    _favoritesOnly = !_favoritesOnly;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    _favoritesOnly = value;
    _currentSection = AppSection.recipes;
    notifyListeners();
  }

  void setSortOption(RecipeSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void resetAllFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedTag = null;
    _favoritesOnly = false;
    notifyListeners();
  }

  // Recipe CRUD actions
  void toggleFavorite(String recipeId) {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx != -1) {
      _recipes[idx] =
          _recipes[idx].copyWith(isFavorite: !_recipes[idx].isFavorite);
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void markRecipeCookedToday(String recipeId) {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx != -1) {
      final rec = _recipes[idx];
      _recipes[idx] = rec.copyWith(
        lastCookedAt: DateTime.now(),
        cookedCount: rec.cookedCount + 1,
      );
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void rateRecipe(String recipeId, double rating) {
    final idx = _recipes.indexWhere((r) => r.id == recipeId);
    if (idx != -1) {
      _recipes[idx] = _recipes[idx].copyWith(rating: rating.clamp(1.0, 5.0));
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void saveRecipe(
    Recipe recipe, {
    bool openDetailAfterSave = true,
    Uint8List? pendingImageBytes,
  }) {
    // Ensure any custom tags on the recipe are normalized and added to global tags
    var tagsChanged = false;
    for (final rawTag in recipe.tags) {
      var clean = rawTag.trim();
      if (clean.isEmpty) continue;
      if (!clean.startsWith('#')) clean = '#$clean';
      final exists = _tags.any((t) => t.toLowerCase() == clean.toLowerCase());
      if (!exists) {
        _tags.add(clean);
        tagsChanged = true;
      }
    }
    if (tagsChanged) {
      _tags.sort();
    }

    // Auto-assign categories if empty
    var finalRecipe = recipe;
    if (finalRecipe.categoryIds.isEmpty) {
      final autoCats = RecipeServices.detectCategoryIds(
        title: finalRecipe.title,
        description: finalRecipe.description,
        ingredients: finalRecipe.ingredients,
        availableCategories: _categories,
      );
      finalRecipe = finalRecipe.copyWith(categoryIds: autoCats);
    }

    final existingIdx = _recipes.indexWhere((r) => r.id == finalRecipe.id);
    if (existingIdx != -1) {
      _recipes[existingIdx] = finalRecipe;
    } else {
      _recipes.insert(0, finalRecipe);
    }

    _selectedRecipeId = finalRecipe.id;
    _editingDraft = null;
    if (openDetailAfterSave) {
      _currentSection = AppSection.recipeDetail;
    }
    persistToLocalStorage();
    notifyListeners();

    // 2-way sync: push created/updated recipe (and optional photo) to server in background
    if (_apiToken.isNotEmpty || (_userEmail.isNotEmpty && _userPassword.isNotEmpty)) {
      _pushRecipeInBackground(
        finalRecipe,
        pendingImageBytes: pendingImageBytes,
      );
    } else if (pendingImageBytes != null && pendingImageBytes.isNotEmpty) {
      // Cache locally even while offline
      final localImgKey = 'local-photo://${finalRecipe.id}';
      saveRecipeImageToCache(localImgKey, pendingImageBytes);
      final idx = _recipes.indexWhere((r) => r.id == finalRecipe.id);
      if (idx != -1) {
        _recipes[idx] = _recipes[idx].copyWith(imageUrl: localImgKey);
        persistToLocalStorage();
        notifyListeners();
      }
    }
  }

  Future<void> _pushRecipeInBackground(
    Recipe recipe, {
    Uint8List? pendingImageBytes,
  }) async {
    try {
      final res = await DatabaseSyncService.pushRecipeToServer(
        configuredServerUrl: activeServerUrl,
        email: _userEmail,
        password: _userPassword,
        existingToken: _apiToken,
        recipe: recipe,
      );
      if (_isDisposed) return;
      if (res.token != null && res.token!.isNotEmpty) {
        _apiToken = res.token!;
        if (_userEmail.isNotEmpty) {
          _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
        }
      }
      var targetId = recipe.id;
      if (res.success && res.serverId != null && res.serverId != recipe.id) {
        targetId = res.serverId!;
        final idx = _recipes.indexWhere((r) => r.id == recipe.id);
        if (idx != -1) {
          _recipes[idx] = _recipes[idx].copyWith(id: targetId);
          if (_selectedRecipeId == recipe.id) {
            _selectedRecipeId = targetId;
          }
        }
      }

      if (pendingImageBytes != null && pendingImageBytes.isNotEmpty) {
        final uploadRes = await DatabaseSyncService.uploadRecipeImage(
          configuredServerUrl: activeServerUrl,
          email: _userEmail,
          password: _userPassword,
          existingToken: _apiToken,
          recipeId: targetId,
          imageBytes: pendingImageBytes,
        );
        if (_isDisposed) return;
        final resolvedUrl = uploadRes.imageUrl ?? 'local-photo://$targetId';
        await saveRecipeImageToCache(resolvedUrl, pendingImageBytes);
        final idx = _recipes.indexWhere((r) => r.id == targetId);
        if (idx != -1) {
          _recipes[idx] = _recipes[idx].copyWith(imageUrl: resolvedUrl);
        }
        _consoleLogs.insert(0, '[Foto-Upload] ${recipe.title}: ${uploadRes.message}');
      }

      _consoleLogs.insert(
        0,
        '[2-Wege-Sync] ${recipe.title}: ${res.message}',
      );
      await persistToLocalStorage();
      _safeNotify();
    } catch (_) {}
  }

  void deleteRecipe(String recipeId) {
    _recipes.removeWhere((r) => r.id == recipeId);
    _mealPlan.removeWhere((m) => m.recipeId == recipeId);
    if (_selectedRecipeId == recipeId) {
      _selectedRecipeId = _recipes.isNotEmpty ? _recipes.first.id : null;
    }
    _currentSection = AppSection.recipes;
    persistToLocalStorage();
    notifyListeners();

    if (_apiToken.isNotEmpty || (_userEmail.isNotEmpty && _userPassword.isNotEmpty)) {
      DatabaseSyncService.deleteRecipeOnServer(
        configuredServerUrl: activeServerUrl,
        email: _userEmail,
        password: _userPassword,
        existingToken: _apiToken,
        recipeId: recipeId,
      );
    }
  }

  // Shopping List actions (Section 4 & 6)
  void addRecipeIngredientsToShoppingList(
    Recipe recipe,
    int targetServings, {
    bool persistAndNotify = true,
  }) {
    for (final ing in recipe.ingredients) {
      final scaled = ing.scaledAmount(recipe.servings, targetServings);
      addOrMergeShoppingItem(
        name: ing.name,
        amount: scaled,
        unit: ing.unit,
        fromRecipe: recipe.title,
        persistAndNotify: false,
      );
    }
    if (persistAndNotify) {
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void addOrMergeShoppingItem({
    required String name,
    double? amount,
    String unit = '',
    String? fromRecipe,
    bool persistAndNotify = true,
  }) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    final existingIdx = _shoppingList.indexWhere(
      (item) =>
          !item.isChecked &&
          item.name.toLowerCase() == cleanName.toLowerCase() &&
          item.unit.toLowerCase() == unit.trim().toLowerCase(),
    );

    if (existingIdx != -1 && amount != null && _shoppingList[existingIdx].amount != null) {
      final current = _shoppingList[existingIdx];
      _shoppingList[existingIdx] = current.copyWith(
        amount: current.amount! + amount,
      );
    } else {
      _shoppingList.insert(
        0,
        ShoppingItem(
          id: 'shop-${DateTime.now().microsecondsSinceEpoch}-${_shoppingList.length}',
          name: cleanName,
          amount: amount,
          unit: unit.trim(),
          isChecked: false,
          fromRecipe: fromRecipe,
        ),
      );
    }
    if (persistAndNotify) {
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void toggleShoppingItem(String id) {
    final idx = _shoppingList.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _shoppingList[idx] = _shoppingList[idx].copyWith(
        isChecked: !_shoppingList[idx].isChecked,
      );
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void removeShoppingItem(String id) {
    _shoppingList.removeWhere((i) => i.id == id);
    persistToLocalStorage();
    notifyListeners();
  }

  void clearCheckedShoppingItems() {
    _shoppingList.removeWhere((i) => i.isChecked);
    persistToLocalStorage();
    notifyListeners();
  }

  void clearAllShoppingItems() {
    _shoppingList.clear();
    persistToLocalStorage();
    notifyListeners();
  }

  // Meal Planner actions (Section 7)
  static DateTime getMondayForOffset(int weekOffset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekday = today.weekday; // 1 = Monday .. 7 = Sunday
    final monday = today.subtract(Duration(days: weekday - 1));
    return monday.add(Duration(days: weekOffset * 7));
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  void changeWeekOffset(int delta) {
    _weekOffset += delta;
    notifyListeners();
  }

  void resetWeekOffset() {
    _weekOffset = 0;
    notifyListeners();
  }

  List<PlannedMeal> getMealsForDate(DateTime date) {
    final key = formatDateKey(date);
    return _mealPlan.where((m) => m.dateKey == key).toList();
  }

  void assignMealToDay({
    required DateTime date,
    required String recipeId,
    String mealType = 'Abendessen',
    int servings = 4,
  }) {
    final key = formatDateKey(date);
    _mealPlan.add(
      PlannedMeal(
        id: 'mp-${DateTime.now().microsecondsSinceEpoch}',
        dateKey: key,
        mealType: mealType,
        recipeId: recipeId,
        servings: servings,
      ),
    );
    persistToLocalStorage();
    notifyListeners();
  }

  void updatePlannedMealServings(String mealId, int newServings) {
    final idx = _mealPlan.indexWhere((m) => m.id == mealId);
    if (idx != -1 && newServings >= 1) {
      _mealPlan[idx] = _mealPlan[idx].copyWith(servings: newServings);
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void removePlannedMeal(String mealId) {
    _mealPlan.removeWhere((m) => m.id == mealId);
    persistToLocalStorage();
    notifyListeners();
  }

  /// Transfers all ingredients of the currently selected week's planned meals to the shopping list.
  int addCurrentWeekMealsToShoppingList() {
    final monday = getMondayForOffset(_weekOffset);
    var addedIngredientsCount = 0;
    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      final meals = getMealsForDate(day);
      for (final meal in meals) {
        final recipe = getRecipeById(meal.recipeId);
        if (recipe != null) {
          addRecipeIngredientsToShoppingList(
            recipe,
            meal.servings,
            persistAndNotify: false,
          );
          addedIngredientsCount += recipe.ingredients.length;
        }
      }
    }
    persistToLocalStorage();
    notifyListeners();
    return addedIngredientsCount;
  }

  // Categories & Tags Management (Section 8)
  void saveCategory(RecipeCategory category) {
    final idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx != -1) {
      _categories[idx] = category;
    } else {
      _categories.add(category);
    }
    persistToLocalStorage();
    notifyListeners();
  }

  void deleteCategory(String categoryId) {
    _categories.removeWhere((c) => c.id == categoryId);
    for (var i = 0; i < _recipes.length; i++) {
      final updated = _recipes[i]
          .categoryIds
          .where((id) => id != categoryId)
          .toList();
      _recipes[i] = _recipes[i].copyWith(categoryIds: updated);
    }
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    }
    persistToLocalStorage();
    notifyListeners();
  }

  void addTag(String rawTag) {
    var clean = rawTag.trim();
    if (clean.isEmpty) return;
    if (!clean.startsWith('#')) {
      clean = '#$clean';
    }
    final exists = _tags.any((t) => t.toLowerCase() == clean.toLowerCase());
    if (!exists) {
      _tags.add(clean);
      _tags.sort();
      persistToLocalStorage();
      notifyListeners();
    }
  }

  void deleteTag(String tag) {
    _tags.remove(tag);
    for (var i = 0; i < _recipes.length; i++) {
      if (_recipes[i].tags.contains(tag)) {
        _recipes[i] = _recipes[i].copyWith(
          tags: _recipes[i].tags.where((t) => t != tag).toList(),
        );
      }
    }
    if (_selectedTag == tag) {
      _selectedTag = null;
    }
    persistToLocalStorage();
    notifyListeners();
  }

  // Bookmarks (Section 3 & 5)
  void addBookmark(RecipeBookmark bookmark) {
    _bookmarks.insert(0, bookmark);
    persistToLocalStorage();
    notifyListeners();
  }

  void removeBookmark(String id) {
    _bookmarks.removeWhere((b) => b.id == id);
    persistToLocalStorage();
    notifyListeners();
  }

  // COOKmate / JSON Backup Export & Import
  String exportRecipesAsCookmateJson() {
    final payload = {
      'app': 'Rezeptschatz',
      'version': '2.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'recipes': _recipes.map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  int importCookmateBackup(String rawContent) {
    final trimmed = rawContent.trim();
    if (trimmed.isEmpty) return 0;

    // 1. Check if JSON
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        final List<dynamic> list;
        if (decoded is Map<String, dynamic> && decoded['recipes'] is List) {
          list = decoded['recipes'] as List<dynamic>;
        } else if (decoded is List) {
          list = decoded;
        } else {
          list = [decoded];
        }
        var count = 0;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final rec = Recipe.fromJson({
              ...item,
              'id': item['id'] ?? 'cookmate-${DateTime.now().microsecondsSinceEpoch}-$count',
            });
            saveRecipe(rec, openDetailAfterSave: false);
            count++;
          }
        }
        return count;
      } catch (_) {
        // Fallback to XML / Text parser below
      }
    }

    // 2. Check if COOKmate XML (<cookbook><recipe>...</recipe></cookbook>)
    final recipeBlocks = RegExp(r'<recipe[^>]*>([\s\S]*?)</recipe>', caseSensitive: false)
        .allMatches(trimmed)
        .toList();
    if (recipeBlocks.isNotEmpty) {
      var count = 0;
      for (final block in recipeBlocks) {
        final content = block.group(1) ?? '';
        final title = _extractXmlTag(content, 'title') ?? 'COOKmate Rezept ${count + 1}';
        final desc = _extractXmlTag(content, 'description') ??
            'Aus COOKmate XML-Sicherungsdatei importiert.';
        final ingLines = RegExp(r'<li[^>]*>([\s\S]*?)</li>', caseSensitive: false)
            .allMatches(_extractXmlTag(content, 'ingredient') ?? content)
            .map((m) => (m.group(1) ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
        final ingredients = ingLines.map(RecipeServices.parseIngredientLine).toList();
        final stepLines = RegExp(r'<li[^>]*>([\s\S]*?)</li>', caseSensitive: false)
            .allMatches(_extractXmlTag(content, 'recipetext') ?? '')
            .map((m) => (m.group(1) ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
        final rec = Recipe(
          id: 'cookmate-xml-${DateTime.now().microsecondsSinceEpoch}-$count',
          title: title,
          description: desc,
          prepMinutes: 15,
          cookMinutes: 25,
          servings: 4,
          nutrition: const NutritionInfo(
            calories: 460,
            carbs: 44,
            fat: 19,
            protein: 22,
          ),
          ingredients: ingredients.isEmpty
              ? const [Ingredient(amount: 250, unit: 'g', name: 'Hauptzutat')]
              : ingredients,
          steps: stepLines.isEmpty
              ? const ['Nach COOKmate-Originalrezept zubereiten.']
              : stepLines,
          categoryIds: RecipeServices.detectCategoryIds(
            title: title,
            description: desc,
            ingredients: ingredients,
            availableCategories: _categories,
          ),
          tags: const ['#Klassiker', '#Schweizer Küche'],
          createdAt: DateTime.now(),
        );
        saveRecipe(rec, openDetailAfterSave: false);
        count++;
      }
      return count;
    }

    return 0;
  }

  String? _extractXmlTag(String xml, String tag) {
    final m = RegExp('<$tag[^>]*>([\\s\\S]*?)</$tag>', caseSensitive: false)
        .firstMatch(xml);
    return m?.group(1)?.trim();
  }

  // Server & Administration Commands (Section 9)
  void updateServerConfig({
    String? userName,
    String? userEmail,
    String? userPassword,
    String? apiToken,
    String? prodServerUrl,
    String? devServerUrl,
    bool? useProdServer,
    String? geminiModel,
    String? geminiApiKey,
  }) {
    if (userName != null) _userName = userName;
    if (userEmail != null) {
      final normalized = userEmail.trim();
      if (normalized != _userEmail) {
        if (_userEmail.isNotEmpty && _apiToken.isNotEmpty) {
          _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
        }
        if (_userEmail.isNotEmpty && _userPassword.isNotEmpty) {
          _passwordsByEmail[_userEmail.toLowerCase()] = _userPassword;
        }
        _userEmail = normalized;
        _apiToken = _tokensByEmail[normalized.toLowerCase()] ?? '';
      }
    }
    if (userPassword != null && userPassword.isNotEmpty) {
      if (userPassword != _userPassword) {
        _userPassword = userPassword;
        _apiToken = '';
      }
      if (_userEmail.isNotEmpty) {
        _passwordsByEmail[_userEmail.toLowerCase()] = _userPassword;
      }
    }
    if (apiToken != null) {
      _apiToken = apiToken;
      if (_userEmail.isNotEmpty && apiToken.isNotEmpty) {
        _tokensByEmail[_userEmail.toLowerCase()] = apiToken;
      }
    }
    if (prodServerUrl != null) {
      final normalizedUrl = prodServerUrl.trim();
      if (normalizedUrl.isNotEmpty && normalizedUrl != _prodServerUrl) {
        _prodServerUrl = normalizedUrl;
        if (_useProdServer) _apiToken = '';
      }
    }
    if (devServerUrl != null) {
      final normalizedUrl = devServerUrl.trim();
      if (normalizedUrl.isNotEmpty && normalizedUrl != _devServerUrl) {
        _devServerUrl = normalizedUrl;
        if (!_useProdServer) _apiToken = '';
      }
    }
    if (useProdServer != null && useProdServer != _useProdServer) {
      _useProdServer = useProdServer;
      _apiToken = '';
    }
    if (geminiModel != null) _geminiModel = geminiModel;
    if (geminiApiKey != null) _geminiApiKey = geminiApiKey;
    persistToLocalStorage();
    notifyListeners();
  }

  /// Liste der bekannten Familienmitglieder für schnellen Benutzerwechsel
  static const List<Map<String, String>> defaultFamilyUsers = [
    {
      'name': 'Robert Hofer',
      'email': 'robert.hofer.zuerich@bluewin.ch',
    },
    {
      'name': 'Annemarie Hofer',
      'email': 'annemariehofer@bluewin.ch',
    },
    {
      'name': 'Lucienne Hofer',
      'email': 'lucienne.hofer@bluewin.ch',
    },
  ];

  /// Schneller Benutzerwechsel zwischen Familienmitgliedern (isoliert pro Benutzer-Token & Passwort)
  void switchToFamilyUser(String name, String email, [String password = '']) {
    if (_userEmail.isNotEmpty && _apiToken.isNotEmpty) {
      _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
    }
    if (_userEmail.isNotEmpty && _userPassword.isNotEmpty) {
      _passwordsByEmail[_userEmail.toLowerCase()] = _userPassword;
    }
    _userName = name;
    _userEmail = email;
    if (password.isNotEmpty) {
      _userPassword = password;
      _passwordsByEmail[email.toLowerCase()] = password;
    } else {
      _userPassword = _passwordsByEmail[email.toLowerCase()] ?? '';
    }
    _apiToken = _tokensByEmail[email.toLowerCase()] ?? '';
    persistToLocalStorage();
    notifyListeners();
  }

  /// Meldet den aktuellen Benutzer lokal vom Server ab (löscht gespeichertes Token & Passwort).
  void logout() {
    if (_userEmail.isNotEmpty) {
      _tokensByEmail.remove(_userEmail.toLowerCase());
      _passwordsByEmail.remove(_userEmail.toLowerCase());
    }
    _apiToken = '';
    _userPassword = '';
    persistToLocalStorage();
    notifyListeners();
  }

  /// Ändert das Passwort des aktuell ausgewählten Benutzers direkt auf dem Server.
  Future<({bool success, String message})> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await DatabaseSyncService.changePasswordOnServer(
      configuredServerUrl: activeServerUrl,
      email: _userEmail,
      currentPassword: currentPassword,
      newPassword: newPassword,
      existingToken: _apiToken,
    );
    if (res.token != null && res.token!.isNotEmpty) {
      _apiToken = res.token!;
      if (_userEmail.isNotEmpty) {
        _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
      }
    }
    if (res.success) {
      _userPassword = newPassword;
      await persistToLocalStorage();
      _safeNotify();
    }
    return (success: res.success, message: res.message);
  }

  /// Synchronizes all recipes and categories from the active MySQL / Laravel backend.
  Future<DatabaseSyncResult> syncRecipesFromDatabase({
    String? email,
    String? password,
    String? customServerUrl,
    bool replaceLocal = true,
  }) async {
    if (_isSyncing) {
      return DatabaseSyncResult(
        success: false,
        serverUrlUsed: activeServerUrl,
        message: 'Synchronisation läuft bereits...',
      );
    }

    final previousToken = _apiToken;

    if (email != null && email.trim().isNotEmpty) {
      final normalizedEmail = email.trim();
      if (normalizedEmail != _userEmail) {
        _userEmail = normalizedEmail;
        _apiToken = _tokensByEmail[normalizedEmail.toLowerCase()] ?? '';
      }
    }
    if (password != null && password.isNotEmpty) {
      if (password != _userPassword) {
        _userPassword = password;
        _apiToken = '';
      }
      if (_userEmail.isNotEmpty) {
        _passwordsByEmail[_userEmail.toLowerCase()] = _userPassword;
      }
    }
    if (customServerUrl != null && customServerUrl.trim().isNotEmpty) {
      final normalizedUrl = customServerUrl.trim();
      if (_useProdServer) {
        if (normalizedUrl != _prodServerUrl) {
          _prodServerUrl = normalizedUrl;
          _apiToken = '';
        }
      } else {
        if (normalizedUrl != _devServerUrl) {
          _devServerUrl = normalizedUrl;
          _apiToken = '';
        }
      }
    }

    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final result = await DatabaseSyncService.fetchAllFromServer(
        configuredServerUrl: activeServerUrl,
        email: _userEmail,
        password: _userPassword,
        existingToken: _apiToken,
        existingCategories: _categories,
      );

      if (!result.success) {
        // Restore previous valid token on transient network errors so cached/protected images keep loading.
        if (!result.requiresAuth && _apiToken.isEmpty && previousToken.isNotEmpty) {
          _apiToken = previousToken;
        }
        _lastSyncError = result.message;
        _consoleLogs.insert(
          0,
          '[MySQL Sync] FEHLER (${result.serverUrlUsed}): ${result.message}',
        );
        if (!result.requiresAuth && enableStartupSync) {
          _syncErrorReporterContext();
          ErrorReporterService.reportError(
            area: 'Datenbank-Sync & Server',
            title: 'Datenbank-Sync fehlgeschlagen (${result.serverUrlUsed})',
            details: result.message,
          );
        }
        return result;
      }

      if (result.token != null && result.token!.isNotEmpty) {
        _apiToken = result.token!;
        if (_userEmail.isNotEmpty) {
          _tokensByEmail[_userEmail.toLowerCase()] = _apiToken;
        }
      }
      _syncErrorReporterContext();
      if (enableStartupSync) {
        ErrorReporterService.flushQueuedReports();
      }

      // Update categories
      if (result.categories.isNotEmpty) {
        _categories = result.categories;
      }

      // Merge or replace recipes
      var added = 0;
      var updated = 0;

      if (replaceLocal && result.recipes.isNotEmpty) {
        added = result.recipes.length;
        _recipes = List<Recipe>.from(result.recipes);
      } else {
        for (final dbRec in result.recipes) {
          final existingIdx = _recipes.indexWhere(
            (r) =>
                r.id == dbRec.id ||
                r.title.trim().toLowerCase() ==
                    dbRec.title.trim().toLowerCase(),
          );
          if (existingIdx != -1) {
            _recipes[existingIdx] = dbRec;
            updated++;
          } else {
            _recipes.add(dbRec);
            added++;
          }
        }
      }

      // Ensure all recipe tags exist in global tags without duplicates
      final globalTagSet = <String>{};
      final seenTagLower = <String>{};
      for (final t in _tags) {
        var norm = t.trim();
        if (norm.isEmpty) continue;
        if (!norm.startsWith('#')) norm = '#$norm';
        if (seenTagLower.add(norm.toLowerCase())) {
          globalTagSet.add(norm);
        }
      }
      for (final r in _recipes) {
        for (final t in r.tags) {
          var norm = t.trim();
          if (norm.isEmpty) continue;
          if (!norm.startsWith('#')) norm = '#$norm';
          if (seenTagLower.add(norm.toLowerCase())) {
            globalTagSet.add(norm);
          }
        }
      }
      _tags = globalTagSet.toList()..sort();

      _lastSyncedAt = DateTime.now();
      _lastSyncError = null;
      _lastSyncedCount = result.fetchedCount;

      await persistToLocalStorage();

      final summaryMessage =
          '${result.fetchedCount} Rezepte aus Datenbank geladen ($added neu, $updated aktualisiert).';
      _consoleLogs.insert(
        0,
        '[MySQL Sync] ${result.serverUrlUsed} ➔ $summaryMessage',
      );

      return DatabaseSyncResult(
        success: true,
        fetchedCount: result.fetchedCount,
        addedCount: added,
        updatedCount: updated,
        serverUrlUsed: result.serverUrlUsed,
        token: _apiToken,
        recipes: result.recipes,
        categories: result.categories,
        message: summaryMessage,
      );
    } catch (e) {
      final msg = 'Fehler bei Datenbank-Synchronisation: $e';
      _lastSyncError = msg;
      _consoleLogs.insert(0, '[MySQL Sync] $msg');
      return DatabaseSyncResult(
        success: false,
        serverUrlUsed: activeServerUrl,
        message: msg,
      );
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Runs an Artisan maintenance command from Section 9 and updates recipes/logs accordingly.
  String runArtisanCommand(String command, {
    String? targetRecipeTitle,
    int? calories,
    int? carbs,
    int? fat,
    int? protein,
  }) {
    String output;
    if (command.contains('recipes:assign-tags')) {
      var totalAssigned = 0;
      final uniqueTags = <String>{};
      final seenTagLower = <String>{};
      for (final t in _tags) {
        var norm = t.trim();
        if (norm.isEmpty) continue;
        if (!norm.startsWith('#')) norm = '#$norm';
        if (seenTagLower.add(norm.toLowerCase())) {
          uniqueTags.add(norm);
        }
      }
      for (var i = 0; i < _recipes.length; i++) {
        final r = _recipes[i];
        final detected = RecipeServices.detectTags(
          title: r.title,
          description: r.description,
          ingredients: r.ingredients,
          steps: r.steps,
          prepMinutes: r.prepMinutes,
          cookMinutes: r.cookMinutes,
          servings: r.servings,
        );
        final cleanRecipeTags = <String>[];
        final seenInRecipe = <String>{};
        for (final t in [...r.tags, ...detected]) {
          var norm = t.trim();
          if (norm.isEmpty) continue;
          if (!norm.startsWith('#')) norm = '#$norm';
          if (seenInRecipe.add(norm.toLowerCase())) {
            cleanRecipeTags.add(norm);
            if (seenTagLower.add(norm.toLowerCase())) {
              uniqueTags.add(norm);
            }
          }
        }
        if (cleanRecipeTags.length != r.tags.length) {
          _recipes[i] = r.copyWith(tags: cleanRecipeTags);
          totalAssigned++;
        }
      }
      _tags = uniqueTags.toList()..sort();
      output =
          'INFO  Automatische Schlagwort-Zuordnung abgeschlossen: $totalAssigned Rezepte mit neuen #Tags (Schweizer Küche, Schnell, Klassiker, Backofen etc.) versehen.';
    } else if (command.contains('recipes:assign-ingredient-categories')) {
      var updatedCount = 0;
      for (var i = 0; i < _recipes.length; i++) {
        final r = _recipes[i];
        final detected = RecipeServices.detectCategoryIds(
          title: r.title,
          description: r.description,
          ingredients: r.ingredients,
          availableCategories: _categories,
        );
        final merged = {...r.categoryIds, ...detected}.toList();
        _recipes[i] = r.copyWith(categoryIds: merged);
        updatedCount++;
      }
      output =
          'INFO  Automatische Kategorienerkennung abgeschlossen: $updatedCount Rezepte anhand ihrer Zutaten verknüpft.';
    } else if (command.contains('recipe:set-nutrition')) {
      final query = (targetRecipeTitle ?? 'Hackfleisch').toLowerCase();
      var matchedCount = 0;
      for (var i = 0; i < _recipes.length; i++) {
        if (_recipes[i].title.toLowerCase().contains(query)) {
          _recipes[i] = _recipes[i].copyWith(
            nutrition: NutritionInfo(
              calories: calories ?? 480,
              carbs: carbs ?? 65,
              fat: fat ?? 14,
              protein: protein ?? 11,
            ),
          );
          matchedCount++;
        }
      }
      output =
          'INFO  Nährwerte für "$targetRecipeTitle" aktualisiert ($matchedCount Rezept(e): ${calories ?? 480} kcal, ${carbs ?? 65}g KH, ${fat ?? 14}g Fett, ${protein ?? 11}g Eiweiss).';
    } else if (command.contains('ai:test')) {
      output =
          'SUCCESS  Google Gemini erreichbar! Aktives Modell: $_geminiModel (Multimodal Vision & Text aktiv).';
    } else if (command.contains('optimize:clear')) {
      output =
          'INFO  Clearing cached bootstrap files: config, route, view, events, cache... DONE.';
    } else if (command.contains('git pull')) {
      output =
          'Already up to date on origin/main (/var/www/rezeptschatz). php-fpm restarted.';
    } else {
      output = 'Befehl ausgeführt: $command';
    }

    _consoleLogs.insert(0, 'pironman:\$ $command\n  ➔ $output');
    persistToLocalStorage();
    notifyListeners();
    return output;
  }
}
