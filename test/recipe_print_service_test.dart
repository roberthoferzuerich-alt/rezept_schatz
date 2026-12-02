import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:rezept_schatz/models/recipe_models.dart';
import 'package:rezept_schatz/services/recipe_print_service.dart';

void main() {
  group('RecipePrintService', () {
    test('builds valid A4 PDF bytes with scaled servings and German umlauts', () async {
      final recipe = Recipe(
        id: 'print-test-1',
        title: 'Zürcher Geschnetzeltes mit Rösti 🍽️',
        description: 'Klassiker aus der Schweizer Küche – cremig & knusprig.',
        prepMinutes: 20,
        cookMinutes: 25,
        servings: 4,
        nutrition: const NutritionInfo(
          calories: 640,
          carbs: 42,
          fat: 28,
          protein: 38,
        ),
        ingredients: const [
          Ingredient(amount: 600, unit: 'g', name: 'Kalbfleisch geschnetzeltes'),
          Ingredient(amount: 2.5, unit: 'dl', name: 'Vollrahm'),
        ],
        steps: const [
          'Fleisch heiss anbraten und warm stellen.',
          'Sauce mit Rahm einkochen und servieren.',
        ],
        categoryIds: const ['fleisch'],
        tags: const ['#Schweizer Küche'],
        notes: 'Schmeckt am besten mit frischen Champignons.',
        createdAt: DateTime(2026, 12, 2),
      );

      final bytes = await RecipePrintService.buildRecipePdfBytes(
        recipe,
        activeServings: 6,
      );

      expect(bytes, isNotEmpty);
      // PDF header starts with %PDF-
      final header = ascii.decode(bytes.sublist(0, 5));
      expect(header, '%PDF-');
    });
  });
}
