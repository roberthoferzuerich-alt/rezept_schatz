import 'package:flutter/material.dart';

/// Represents a single ingredient in a recipe with quantity, unit, and name.
class Ingredient {
  final double? amount;
  final String unit;
  final String name;

  const Ingredient({
    this.amount,
    required this.unit,
    required this.name,
  });

  Ingredient copyWith({
    double? amount,
    bool clearAmount = false,
    String? unit,
    String? name,
  }) {
    return Ingredient(
      amount: clearAmount ? null : (amount ?? this.amount),
      unit: unit ?? this.unit,
      name: name ?? this.name,
    );
  }

  /// Calculates the scaled amount for [targetServings] relative to [baseServings].
  double? scaledAmount(int baseServings, int targetServings) {
    if (amount == null || baseServings <= 0) return amount;
    return (amount! * targetServings) / baseServings;
  }

  /// Formats a numeric amount cleanly (e.g. `250`, `1.5`, `0.25`) without trailing zeros.
  static String formatAmount(double? value) {
    if (value == null) return '';
    final rounded = (value * 100).round() / 100;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    if (((rounded * 10) - (rounded * 10).roundToDouble()).abs() < 0.001) {
      return rounded.toStringAsFixed(1);
    }
    return rounded.toStringAsFixed(2);
  }

  /// Formatted display string for a given serving scaling.
  String formatScaled(int baseServings, int targetServings) {
    final scaled = scaledAmount(baseServings, targetServings);
    final amountText = formatAmount(scaled);
    final parts = <String>[
      if (amountText.isNotEmpty) amountText,
      if (unit.trim().isNotEmpty) unit.trim(),
      name.trim(),
    ];
    return parts.join(' ');
  }

  String get quantityLabel {
    final amountText = formatAmount(amount);
    if (amountText.isEmpty && unit.trim().isEmpty) return '';
    if (unit.trim().isEmpty) return amountText;
    if (amountText.isEmpty) return unit.trim();
    return '$amountText ${unit.trim()}';
  }

  String scaledQuantityLabel(int baseServings, int targetServings) {
    final scaled = scaledAmount(baseServings, targetServings);
    final amountText = formatAmount(scaled);
    if (amountText.isEmpty && unit.trim().isEmpty) return '';
    if (unit.trim().isEmpty) return amountText;
    if (amountText.isEmpty) return unit.trim();
    return '$amountText ${unit.trim()}';
  }

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'unit': unit,
        'name': name,
      };

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    double? parsedAmount;
    if (rawAmount is num) {
      parsedAmount = rawAmount.toDouble();
    } else if (rawAmount is String && rawAmount.trim().isNotEmpty) {
      parsedAmount = double.tryParse(rawAmount.replaceAll(',', '.'));
    }
    return Ingredient(
      amount: parsedAmount,
      unit: (json['unit'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
    );
  }
}

/// Nutritional information per single serving.
class NutritionInfo {
  final int calories; // kcal
  final int carbs; // g
  final int fat; // g
  final int protein; // g

  const NutritionInfo({
    required this.calories,
    required this.carbs,
    required this.fat,
    required this.protein,
  });

  NutritionInfo copyWith({
    int? calories,
    int? carbs,
    int? fat,
    int? protein,
  }) {
    return NutritionInfo(
      calories: calories ?? this.calories,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      protein: protein ?? this.protein,
    );
  }

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'carbs': carbs,
        'fat': fat,
        'protein': protein,
      };

  factory NutritionInfo.fromJson(Map<String, dynamic> json) {
    return NutritionInfo(
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      carbs: (json['carbs'] as num?)?.toInt() ?? 0,
      fat: (json['fat'] as num?)?.toInt() ?? 0,
      protein: (json['protein'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Category group as described in Section 8 of the manual.
enum CategoryGroup {
  mainIngredient('Hauptzutaten'),
  mealType('Mahlzeitenarten');

  final String label;
  const CategoryGroup(this.label);
}

/// Recipe category with customizable color and automatic ingredient matching keywords.
class RecipeCategory {
  final String id;
  final String name;
  final CategoryGroup group;
  final int colorValue;
  final List<String> keywords;
  final String emoji;

  const RecipeCategory({
    required this.id,
    required this.name,
    required this.group,
    required this.colorValue,
    required this.keywords,
    this.emoji = '🍽️',
  });

  Color get color => Color(colorValue);

  RecipeCategory copyWith({
    String? id,
    String? name,
    CategoryGroup? group,
    int? colorValue,
    List<String>? keywords,
    String? emoji,
  }) {
    return RecipeCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      group: group ?? this.group,
      colorValue: colorValue ?? this.colorValue,
      keywords: keywords ?? this.keywords,
      emoji: emoji ?? this.emoji,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'group': group.name,
        'colorValue': colorValue,
        'keywords': keywords,
        'emoji': emoji,
      };

  factory RecipeCategory.fromJson(Map<String, dynamic> json) {
    final groupName = json['group'] as String? ?? 'mainIngredient';
    final group = CategoryGroup.values.firstWhere(
      (g) => g.name == groupName,
      orElse: () => CategoryGroup.mainIngredient,
    );
    return RecipeCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      group: group,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF2E7D32,
      keywords: (json['keywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      emoji: (json['emoji'] as String?) ?? '🍽️',
    );
  }
}

/// Complete Recipe model matching all fields in the Rezeptschatz manual.
class Recipe {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String visualTheme; // Used for rich culinary illustration fallback
  final int prepMinutes;
  final int cookMinutes;
  final int restMinutes;
  final int servings;
  final NutritionInfo nutrition;
  final List<Ingredient> ingredients;
  final List<String> steps;
  final List<String> categoryIds;
  final List<String> tags;
  final String notes;
  final String? sourceUrl;
  final bool isFavorite;
  final DateTime createdAt;
  final String difficulty;
  final double rating;
  final DateTime? lastCookedAt;
  final int cookedCount;

  const Recipe({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.visualTheme = 'default',
    required this.prepMinutes,
    required this.cookMinutes,
    this.restMinutes = 0,
    required this.servings,
    required this.nutrition,
    required this.ingredients,
    required this.steps,
    required this.categoryIds,
    required this.tags,
    this.notes = '',
    this.sourceUrl,
    this.isFavorite = false,
    required this.createdAt,
    this.difficulty = 'Mittel',
    this.rating = 4.8,
    this.lastCookedAt,
    this.cookedCount = 0,
  });

  int get totalMinutes => prepMinutes + cookMinutes + restMinutes;

  Recipe copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    bool clearImageUrl = false,
    String? visualTheme,
    int? prepMinutes,
    int? cookMinutes,
    int? restMinutes,
    int? servings,
    NutritionInfo? nutrition,
    List<Ingredient>? ingredients,
    List<String>? steps,
    List<String>? categoryIds,
    List<String>? tags,
    String? notes,
    String? sourceUrl,
    bool? isFavorite,
    DateTime? createdAt,
    String? difficulty,
    double? rating,
    DateTime? lastCookedAt,
    int? cookedCount,
  }) {
    return Recipe(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      visualTheme: visualTheme ?? this.visualTheme,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      restMinutes: restMinutes ?? this.restMinutes,
      servings: servings ?? this.servings,
      nutrition: nutrition ?? this.nutrition,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      categoryIds: categoryIds ?? this.categoryIds,
      tags: (tags ?? this.tags)
          .map((t) => t.trim().startsWith('#') ? t.trim() : '#${t.trim()}')
          .where((t) => t.length > 1)
          .toSet()
          .toList(),
      notes: notes ?? this.notes,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      difficulty: difficulty ?? this.difficulty,
      rating: rating ?? this.rating,
      lastCookedAt: lastCookedAt ?? this.lastCookedAt,
      cookedCount: cookedCount ?? this.cookedCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'imageUrl': imageUrl,
        'visualTheme': visualTheme,
        'prepMinutes': prepMinutes,
        'cookMinutes': cookMinutes,
        'restMinutes': restMinutes,
        'servings': servings,
        'nutrition': nutrition.toJson(),
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps,
        'categoryIds': categoryIds,
        'tags': tags,
        'notes': notes,
        'sourceUrl': sourceUrl,
        'isFavorite': isFavorite,
        'createdAt': createdAt.toIso8601String(),
        'difficulty': difficulty,
        'rating': rating,
        'lastCookedAt': lastCookedAt?.toIso8601String(),
        'cookedCount': cookedCount,
      };

  static String inferTheme(String title, [Iterable<String>? categoryIds]) {
    final lower = title.toLowerCase();
    final catSet = categoryIds != null ? categoryIds.toSet() : const <String>{};

    // Wähe, Tarte, Quiche, Fladen
    if (lower.contains('wähe') ||
        lower.contains('waehe') ||
        lower.contains('tarte') ||
        lower.contains('quiche') ||
        lower.contains('fladen') ||
        (lower.contains('kuchen') &&
            !lower.contains('schoggi') &&
            !lower.contains('cake'))) {
      return 'waehe';
    }

    // Käse, Fondue, Raclette, Chäs
    if (lower.contains('fondue') ||
        lower.contains('raclette') ||
        lower.contains('käseschnitte') ||
        lower.contains('kaeseschnitte') ||
        lower.contains('chäs') ||
        lower.contains('chaes') ||
        catSet.contains('kaese') ||
        (lower.contains('käse') && !lower.contains('fladen'))) {
      return 'kaese';
    }

    // Rösti & Kartoffelgerichte
    if (lower.contains('rösti') ||
        lower.contains('roesti') ||
        lower.contains('kartoffelstock') ||
        lower.contains('gschwellti') ||
        lower.contains('bratkartoffeln') ||
        catSet.contains('kartoffel') ||
        lower.contains('kartoffel') ||
        lower.contains('gratin')) {
      return 'roesti';
    }

    // Zürcher Geschnetzeltes & Geschnetzeltes
    if (lower.contains('geschnetzeltes')) {
      return 'geschnetzeltes';
    }

    // Hackfleisch
    if (lower.contains('hackfleisch') ||
        lower.contains('gehacktes') ||
        lower.contains('hackets') ||
        lower.contains('fleischbällchen') ||
        lower.contains('frikadelle') ||
        lower.contains('bolognese')) {
      return 'hackfleisch';
    }

    // Wurst & Schweizer Spezialitäten
    if (lower.contains('bratwurst') ||
        lower.contains('cervelat') ||
        lower.contains('wienerli') ||
        lower.contains('salsiz') ||
        lower.contains('landjäger') ||
        lower.contains('wurst')) {
      return 'wurst';
    }

    // Fleisch, Schnitzel, Braten, Cordon Bleu, Kalb, Rind
    if (lower.contains('cordon bleu') ||
        lower.contains('schnitzel') ||
        lower.contains('steak') ||
        lower.contains('kalbsleber') ||
        lower.contains('leberli') ||
        lower.contains('schmorbraten') ||
        lower.contains('braten') ||
        lower.contains('gulasch') ||
        lower.contains('ragout') ||
        lower.contains('rind') ||
        lower.contains('schwein') ||
        catSet.contains('fleisch')) {
      return 'fleisch';
    }

    // Geflügel, Poulet, Huhn
    if (catSet.contains('gefluegel') ||
        lower.contains('poulet') ||
        lower.contains('hähnchen') ||
        lower.contains('haehnchen') ||
        lower.contains('huhn') ||
        lower.contains('trute') ||
        lower.contains('ente')) {
      return 'gefluegel';
    }

    // Fisch & Meeresfrüchte
    if (catSet.contains('fisch') ||
        lower.contains('lachs') ||
        lower.contains('forelle') ||
        lower.contains('egli') ||
        lower.contains('felchen') ||
        lower.contains('zander') ||
        lower.contains('thon') ||
        lower.contains('crevetten') ||
        lower.contains('fisch')) {
      return 'fisch';
    }

    // Pasta, Teigwaren, Älplermagronen
    if (catSet.contains('teigwaren') ||
        lower.contains('pasta') ||
        lower.contains('spaghetti') ||
        lower.contains('penne') ||
        lower.contains('lasagne') ||
        lower.contains('älplermagronen') ||
        lower.contains('aelplermagronen') ||
        lower.contains('hörnli') ||
        lower.contains('hoernli') ||
        lower.contains('spätzli') ||
        lower.contains('spaetzli') ||
        lower.contains('gnocchi') ||
        lower.contains('ravioli')) {
      return 'teigwaren';
    }

    // Pizza & Flammkuchen
    if (lower.contains('pizza') || lower.contains('flammkuchen')) {
      return 'pizza';
    }

    // Risotto & Reisgerichte
    if (lower.contains('risotto') ||
        lower.contains('paella') ||
        catSet.contains('reis') ||
        lower.contains('reis')) {
      return 'risotto';
    }

    // Suppe & Eintopf
    if (catSet.contains('suppe') ||
        lower.contains('suppe') ||
        lower.contains('eintopf') ||
        lower.contains('bouillon') ||
        lower.contains('minestrone') ||
        lower.contains('gerstensuppe')) {
      return 'suppe';
    }

    // Salat
    if (catSet.contains('salat') ||
        lower.contains('salat') ||
        lower.contains('bowl')) {
      return 'salat';
    }

    // Dessert & Süsses
    if (catSet.contains('dessert') ||
        lower.contains('dessert') ||
        lower.contains('mousse') ||
        lower.contains('creme') ||
        lower.contains('crème') ||
        lower.contains('tiramisu') ||
        lower.contains('glace') ||
        lower.contains('torte') ||
        lower.contains('schoggi') ||
        lower.contains('pudding') ||
        lower.contains('vermicelles')) {
      return 'dessert';
    }

    // Backen, Zopf, Brot
    if (catSet.contains('backen') ||
        lower.contains('zopf') ||
        lower.contains('brot') ||
        lower.contains('bürli') ||
        lower.contains('buerli') ||
        lower.contains('brötli') ||
        lower.contains('broetli') ||
        lower.contains('gebäck') ||
        lower.contains('gugelhopf')) {
      return 'backen';
    }

    // Frühstück & Eier
    if (lower.contains('müesli') ||
        lower.contains('muesli') ||
        lower.contains('bircher') ||
        lower.contains('omelette') ||
        lower.contains('pancakes') ||
        lower.contains('eier') ||
        lower.contains('rührei')) {
      return 'fruehstueck';
    }

    // Curry & Asiatisch
    if (lower.contains('curry') ||
        lower.contains('wok') ||
        lower.contains('asiatisch') ||
        lower.contains('sweet and sour')) {
      return 'curry';
    }

    // Gemüse
    if (catSet.contains('gemuese') ||
        lower.contains('gemüse') ||
        lower.contains('gemuese') ||
        lower.contains('ratatouille') ||
        lower.contains('pilz') ||
        lower.contains('spargel')) {
      return 'gemuese';
    }

    return 'default';
  }

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] as String?) ?? '';
    final categoryIds = (json['categoryIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final rawTheme = json['visualTheme'] as String?;
    final visualTheme =
        (rawTheme != null && rawTheme.isNotEmpty && rawTheme != 'default')
            ? rawTheme
            : inferTheme(title, categoryIds);

    return Recipe(
      id: json['id'] as String,
      title: title,
      description: (json['description'] as String?) ?? '',
      imageUrl: json['imageUrl'] as String?,
      visualTheme: visualTheme,
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 15,
      cookMinutes: (json['cookMinutes'] as num?)?.toInt() ?? 15,
      restMinutes: (json['restMinutes'] as num?)?.toInt() ?? 0,
      servings: (json['servings'] as num?)?.toInt() ?? 4,
      nutrition: json['nutrition'] is Map<String, dynamic>
          ? NutritionInfo.fromJson(json['nutrition'] as Map<String, dynamic>)
          : const NutritionInfo(calories: 450, carbs: 40, fat: 18, protein: 22),
      ingredients: (json['ingredients'] as List<dynamic>?)
              ?.map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      steps: (json['steps'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      categoryIds: categoryIds,
      tags: (json['tags'] as List<dynamic>?)
              ?.map((e) {
                final s = e is Map
                    ? (e['name'] ?? '').toString().trim()
                    : e.toString().trim();
                if (s.isEmpty) return '';
                return s.startsWith('#') ? s : '#$s';
              })
              .where((s) => s.length > 1)
              .toSet()
              .toList() ??
          const [],
      notes: (json['notes'] as String?) ?? '',
      sourceUrl: json['sourceUrl'] as String?,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime(2026, 11, 1),
      difficulty: (json['difficulty'] as String?) ?? 'Mittel',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      lastCookedAt: json['lastCookedAt'] is String
          ? DateTime.tryParse(json['lastCookedAt'] as String)
          : null,
      cookedCount: (json['cookedCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Shopping list item with quantity, unit, check state, and optional origin recipe.
class ShoppingItem {
  final String id;
  final String name;
  final double? amount;
  final String unit;
  final bool isChecked;
  final String? fromRecipe;

  const ShoppingItem({
    required this.id,
    required this.name,
    this.amount,
    this.unit = '',
    this.isChecked = false,
    this.fromRecipe,
  });

  String get displayLabel {
    final qty = Ingredient.formatAmount(amount);
    final prefix = [
      if (qty.isNotEmpty) qty,
      if (unit.trim().isNotEmpty) unit.trim(),
    ].join(' ');
    if (prefix.isEmpty) return name;
    return '$prefix $name';
  }

  ShoppingItem copyWith({
    String? id,
    String? name,
    double? amount,
    bool clearAmount = false,
    String? unit,
    bool? isChecked,
    String? fromRecipe,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: clearAmount ? null : (amount ?? this.amount),
      unit: unit ?? this.unit,
      isChecked: isChecked ?? this.isChecked,
      fromRecipe: fromRecipe ?? this.fromRecipe,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'amount': amount,
        'unit': unit,
        'isChecked': isChecked,
        'fromRecipe': fromRecipe,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String,
      name: json['name'] as String,
      amount: (json['amount'] as num?)?.toDouble(),
      unit: (json['unit'] as String?) ?? '',
      isChecked: (json['isChecked'] as bool?) ?? false,
      fromRecipe: json['fromRecipe'] as String?,
    );
  }
}

/// Meal plan entry for a specific day of the week (Monday - Sunday).
class PlannedMeal {
  final String id;
  final String dateKey; // YYYY-MM-DD
  final String mealType; // Mittagessen, Abendessen
  final String recipeId;
  final int servings;

  const PlannedMeal({
    required this.id,
    required this.dateKey,
    this.mealType = 'Abendessen',
    required this.recipeId,
    this.servings = 4,
  });

  PlannedMeal copyWith({
    String? id,
    String? dateKey,
    String? mealType,
    String? recipeId,
    int? servings,
  }) {
    return PlannedMeal(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      mealType: mealType ?? this.mealType,
      recipeId: recipeId ?? this.recipeId,
      servings: servings ?? this.servings,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'mealType': mealType,
        'recipeId': recipeId,
        'servings': servings,
      };

  factory PlannedMeal.fromJson(Map<String, dynamic> json) {
    return PlannedMeal(
      id: json['id'] as String,
      dateKey: json['dateKey'] as String,
      mealType: (json['mealType'] as String?) ?? 'Abendessen',
      recipeId: json['recipeId'] as String,
      servings: (json['servings'] as num?)?.toInt() ?? 4,
    );
  }
}

/// Bookmark entry for the COOKmate-style search page (`/recipes/search`).
class RecipeBookmark {
  final String id;
  final String title;
  final String url;
  final String portalName;
  final String language;

  const RecipeBookmark({
    required this.id,
    required this.title,
    required this.url,
    required this.portalName,
    this.language = 'Deutsch',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'portalName': portalName,
        'language': language,
      };

  factory RecipeBookmark.fromJson(Map<String, dynamic> json) {
    return RecipeBookmark(
      id: json['id'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
      portalName: (json['portalName'] as String?) ?? 'Web',
      language: (json['language'] as String?) ?? 'Deutsch',
    );
  }
}

/// Top-level navigation destinations matching Section 3 of the manual.
enum AppSection {
  recipes('/recipes', 'Rezepte'),
  recipeDetail('/recipes/view', 'Rezeptansicht'),
  recipeEditor('/recipes/edit', 'Rezept erfassen'),
  recipeSearch('/recipes/search', 'Neues Rezept suchen'),
  shoppingList('/shopping-list', 'Einkaufsliste'),
  mealPlanner('/meal-planner', 'Menüplaner'),
  scanRecipe('/recipes/scan', '📷 Rezept scannen'),
  aiFridge('/recipes/chatgpt', '🤖 Mit KI & Kühlschrank kochen'),
  cookmateImport('/recipes/cookmate', 'COOKmate-Import'),
  categories('/categories', 'Kategorien & Schlagwörter'),
  adminServer('/admin', 'Server & Raspberry Pi'),
  manual('/manual', '📖 Benutzeranleitung');

  final String route;
  final String title;
  const AppSection(this.route, this.title);
}

/// Sorting options on the main recipe page (`/recipes`).
enum RecipeSortOption {
  newest('Neueste zuerst'),
  titleAsc('Titel (A–Z)'),
  totalTimeAsc('Zubereitungszeit');

  final String label;
  const RecipeSortOption(this.label);
}

