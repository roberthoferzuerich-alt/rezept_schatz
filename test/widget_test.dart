import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/data/seed_data.dart';
import 'package:rezept_schatz/main.dart';
import 'package:rezept_schatz/models/recipe_models.dart';
import 'package:rezept_schatz/services/recipe_services.dart';
import 'package:rezept_schatz/state/app_state.dart';

void main() {
  group('Rezeptschatz Core Services & Portion Calculator', () {
    test('Portion calculator scales integer and decimal quantities accurately', () {
      const flour = Ingredient(amount: 250, unit: 'g', name: 'Mehl');
      const oil = Ingredient(amount: 1.5, unit: 'EL', name: 'Olivenöl');

      expect(flour.scaledQuantityLabel(4, 8), '500 g');
      expect(oil.scaledQuantityLabel(4, 8), '3 EL');
      expect(flour.scaledQuantityLabel(4, 2), '125 g');
    });

    test('OCR cookbook parser extracts title, amounts/units and steps', () {
      final raw =
          RecipeServices.sampleCookbookScans()['Grossmutters Sonntags-Butterzopf']!;
      final parsed = RecipeServices.parseRecipeFromRawText(raw);

      expect(parsed.title, 'Grossmutters Sonntags-Butterzopf');
      expect(parsed.servings, 4);
      expect(parsed.ingredients.length, 7);
      expect(parsed.ingredients.first.amount, 500);
      expect(parsed.ingredients.first.unit, 'g');
      expect(parsed.steps.length, 6);
    });

    test('AI Fridge generator creates Swiss recipe with nutrition & categories', () {
      final res = RecipeServices.generateFridgeRecipe(
        detectedIngredients: ['Hackfleisch', 'Karotten', 'Käse', 'Rahm'],
        maxMinutes: 30,
        servings: 4,
        dietStyle: 'Normal',
        customWishes: 'Gerne mit Pasta',
        availableCategories: SeedData.defaultCategories(),
      );

      expect(res.modelUsed, 'gemini-3-flash-preview');
      expect(res.generatedRecipe.categoryIds, contains('fleisch'));
      expect(res.generatedRecipe.categoryIds, contains('gemuese'));
      expect(res.generatedRecipe.nutrition.calories, greaterThan(300));
    });

    test('Multi-token search matches "Wähe Spinat" to "Spinatwähe" and handles umlauts', () {
      final webResults = RecipeServices.searchWebCatalog(
        query: 'Wähe Spinat',
        portal: 'Betty Bossi',
        language: 'Deutsch',
      );

      expect(webResults.isNotEmpty, isTrue);
      expect(
        webResults.any((r) => r.title.toLowerCase().contains('spinatwähe')),
        isTrue,
      );

      // Umlaut tolerance: "waehe spinat"
      final webResultsAe = RecipeServices.searchWebCatalog(
        query: 'waehe spinat',
        portal: 'Betty Bossi',
        language: 'Deutsch',
      );
      expect(webResultsAe.isNotEmpty, isTrue);
    });
  });

  testWidgets('Rezeptschatz UI renders 2-row tablet navigation & modules', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = RezeptSchatzController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(RezeptSchatzApp(controller: controller));

    // Verify 2-row header elements from Section 3
    expect(find.text('Rezeptschatz'), findsOneWidget);
    expect(find.text('Robert Hofer'), findsOneWidget);
    expect(find.text('Rezepte >'), findsOneWidget);
    expect(find.text('Neues Rezept suchen >'), findsOneWidget);
    expect(find.text('Einkaufsliste'), findsOneWidget);
    expect(find.text('Menüplaner'), findsOneWidget);
    expect(find.text('Mehr >'), findsOneWidget);

    // Navigate to Shopping List
    await tester.tap(find.text('Einkaufsliste'));
    await tester.pumpAndSettle();
    expect(find.text('Einkaufsliste (/shopping-list)'), findsOneWidget);

    // Navigate to Meal Planner
    await tester.tap(find.text('Menüplaner'));
    await tester.pumpAndSettle();
    expect(find.text('Menüplaner (/meal-planner)'), findsOneWidget);
    expect(find.text('Zutaten der Woche auf Einkaufsliste'), findsOneWidget);

    // Navigate to COOKmate Search (/recipes/search)
    await tester.tap(find.text('Neues Rezept suchen >'));
    await tester.pumpAndSettle();
    expect(
      find.text('Weg 2: Neues Rezept suchen & Web-Import (/recipes/search)'),
      findsOneWidget,
    );

    // Navigate back to Recipes and verify Database Sync button
    await tester.tap(find.text('Rezeptschatz'));
    await tester.pumpAndSettle();
    expect(find.text('Datenbank aktualisieren'), findsOneWidget);
  });

  testWidgets('MealPlannerScreen renders without overflow on compact 360px smartphone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = RezeptSchatzController();
    addTearDown(controller.dispose);
    controller.navigateTo(AppSection.mealPlanner);
    await tester.pumpWidget(RezeptSchatzApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Menüplaner (/meal-planner)'), findsOneWidget);
    expect(find.text('Montag'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RecipesOverviewScreen toggles collapsible categories and shows tag counts', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = RezeptSchatzController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(RezeptSchatzApp(controller: controller));
    await tester.pumpAndSettle();

    // Categories start collapsed; tapping the header expands them and shows counts
    expect(find.textContaining('Fleisch ('), findsNothing);
    await tester.tap(find.textContaining('Kategorien ('));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fleisch ('), findsOneWidget);

    // Tags display recipe counts in parentheses
    expect(find.textContaining('#Schweizer Küche ('), findsOneWidget);
  });

  test('Local storage saves and restores newly added/synced recipes across sessions', () async {
    final controller = RezeptSchatzController();
    await controller.reloadFromLocalStorage();
    // Ensure clean starting state if previous test left the fixture behind
    if (controller.getRecipeById('local-test-sync-1') != null) {
      controller.deleteRecipe('local-test-sync-1');
      await controller.persistToLocalStorage();
    }
    final initialCount = controller.allRecipes.length;

    // Create and save a new recipe (e.g. from DB sync or import)
    final testRecipe = Recipe(
      id: 'local-test-sync-1',
      title: 'Zürcher Kalbsleberli mit Rösti',
      description: 'Zart gebratene Kalbsleberstreifen in feiner Kräutersauce mit knuspriger Butter-Rösti.',
      prepMinutes: 15,
      cookMinutes: 20,
      servings: 4,
      nutrition: const NutritionInfo(calories: 520, carbs: 38, fat: 22, protein: 35),
      ingredients: const [
        Ingredient(amount: 500, unit: 'g', name: 'Kalbsleber'),
        Ingredient(amount: 800, unit: 'g', name: 'Festkochende Kartoffeln'),
        Ingredient(amount: 50, unit: 'g', name: 'Butter'),
      ],
      steps: const [
        'Kartoffeln am Vortag kochen, schälen und grob raffeln.',
        'In Butter langsam zu einer goldbraunen Rösti braten.',
        'Leberstreifen kurz und heiss anbraten und sofort servieren.',
      ],
      categoryIds: const ['fleisch'],
      tags: const ['#Schweizer Küche', '#Zürich'],
      createdAt: DateTime.now(),
    );

    try {
      controller.saveRecipe(testRecipe, openDetailAfterSave: false);
      expect(controller.allRecipes.length, initialCount + 1);

      // Verify it was persisted to local storage
      final savedOk = await controller.persistToLocalStorage();
      expect(savedOk, isTrue);

      // Create a new fresh controller instance and verify it restores the persisted recipe
      final newController = RezeptSchatzController();
      await newController.reloadFromLocalStorage();

      expect(newController.allRecipes.length, initialCount + 1);
      final restored = newController.getRecipeById('local-test-sync-1');
      expect(restored, isNotNull);
      expect(restored!.title, 'Zürcher Kalbsleberli mit Rösti');
    } finally {
      // Clean up test fixture from local storage
      controller.deleteRecipe('local-test-sync-1');
      await controller.persistToLocalStorage();
    }
  });
}

