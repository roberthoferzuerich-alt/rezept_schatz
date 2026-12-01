import 'package:flutter/material.dart';
import '../models/recipe_models.dart';
import '../state/app_state.dart';

class MealPlannerScreen extends StatelessWidget {
  final RezeptSchatzController controller;

  const MealPlannerScreen({
    super.key,
    required this.controller,
  });

  static const List<String> _weekdayNames = [
    'Montag',
    'Dienstag',
    'Mittwoch',
    'Donnerstag',
    'Freitag',
    'Samstag',
    'Sonntag',
  ];

  String _formatShortDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final monday = RezeptSchatzController.getMondayForOffset(c.weekOffset);
    final sunday = monday.add(const Duration(days: 6));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Top Header + "Zutaten der Woche auf Einkaufsliste" button
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Menüplaner (/meal-planner)',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1B5E20),
                      ),
                ),
                Text(
                  'Wochenplanung von Montag bis Sonntag (${_formatShortDate(monday)} – ${_formatShortDate(sunday)})',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
              onPressed: () {
                final count = c.addCurrentWeekMealsToShoppingList();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? '$count Zutaten der geplanten Woche auf die Einkaufsliste übertragen!'
                          : 'Für diese Woche sind noch keine Gerichte eingetragen.',
                    ),
                    action: count > 0
                        ? SnackBarAction(
                            label: 'Zur Einkaufsliste',
                            onPressed: () =>
                                c.navigateTo(AppSection.shoppingList),
                          )
                        : null,
                  ),
                );
              },
              icon: const Icon(Icons.shopping_cart_checkout),
              label: const Text(
                'Zutaten der Woche auf Einkaufsliste',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Week Navigation Bar (< Vorherige Woche | Aktuelle Woche | Nächste Woche >)
        Card(
          elevation: 0,
          color: const Color(0xFFF1F8E9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFC5E1A5)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 560;
                final dateHeader = Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 17,
                      color: Color(0xFF1B5E20),
                    ),
                    Text(
                      '${_formatShortDate(monday)} – ${_formatShortDate(sunday)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                    if (c.weekOffset != 0)
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: c.resetWeekOffset,
                        child: const Text('Heute'),
                      ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: dateHeader),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: () => c.changeWeekOffset(-1),
                              icon: const Icon(Icons.chevron_left, size: 18),
                              label: const Text(
                                'Vorherige',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: () => c.changeWeekOffset(1),
                              icon: const Icon(Icons.chevron_right, size: 18),
                              label: const Text(
                                'Nächste',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => c.changeWeekOffset(-1),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Vorherige Woche'),
                    ),
                    Flexible(child: dateHeader),
                    OutlinedButton.icon(
                      onPressed: () => c.changeWeekOffset(1),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Nächste Woche'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 7 Weekday Cards (Monday to Sunday)
        ...List.generate(7, (dayIdx) {
          final date = monday.add(Duration(days: dayIdx));
          final weekdayName = _weekdayNames[dayIdx];
          final meals = c.getMealsForDate(date);

          return Card(
            elevation: 0.5,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: meals.isNotEmpty
                    ? Colors.green.shade300
                    : Colors.grey.shade300,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: meals.isNotEmpty
                                    ? const Color(0xFF2E7D32)
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                weekdayName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: meals.isNotEmpty
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatShortDate(date),
                              style: const TextStyle(
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _showAssignRecipeDialog(
                            context,
                            c,
                            date,
                            weekdayName,
                          ),
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Gericht zuweisen'),
                        ),
                      ],
                    ),
                  ),
                  if (meals.isEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Noch kein Gericht für diesen Wochentag geplant.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black45,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    ...meals.map((meal) {
                      final recipe = c.getRecipeById(meal.recipeId);
                      if (recipe == null) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FBF7),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade100),
                        ),
                        child: LayoutBuilder(
                          builder: (context, mealConstraints) {
                            final isCompactMeal = mealConstraints.maxWidth < 460;
                            final mealHeader = Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.restaurant,
                                    color: Color(0xFF2E7D32),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => c.openRecipeDetail(recipe.id),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          recipe.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: Color(0xFF1B5E20),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${meal.mealType} • ${recipe.totalMinutes} Min. • ${recipe.nutrition.calories} kcal/Portion',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );

                            final mealControls = Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: meal.servings > 1
                                      ? () => c.updatePlannedMealServings(
                                            meal.id,
                                            meal.servings - 1,
                                          )
                                      : null,
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    size: 18,
                                  ),
                                ),
                                Text(
                                  '${meal.servings} Port.',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => c.updatePlannedMealServings(
                                    meal.id,
                                    meal.servings + 1,
                                  ),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 18,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Aus Wochenplan entfernen',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => c.removePlannedMeal(meal.id),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                    size: 20,
                                  ),
                                ),
                              ],
                            );

                            if (isCompactMeal) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  mealHeader,
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: mealControls,
                                  ),
                                ],
                              );
                            }

                            return Row(
                              children: [
                                Expanded(child: mealHeader),
                                const SizedBox(width: 8),
                                mealControls,
                              ],
                            );
                          },
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showAssignRecipeDialog(
    BuildContext context,
    RezeptSchatzController c,
    DateTime date,
    String weekdayName,
  ) {
    final recipes = c.allRecipes;
    if (recipes.isEmpty) return;
    String selectedRecipeId = recipes.first.id;
    String selectedMealType = 'Abendessen';
    int servings = 4;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Gericht für $weekdayName (${_formatShortDate(date)}) wählen'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedRecipeId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Rezept aus Sammlung auswählen',
                    border: OutlineInputBorder(),
                  ),
                  items: recipes
                      .map(
                        (r) => DropdownMenuItem(
                          value: r.id,
                          child: Text(
                            r.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedRecipeId = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedMealType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Mahlzeit',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Mittagessen',
                      child: Text('Mittagessen'),
                    ),
                    DropdownMenuItem(
                      value: 'Abendessen',
                      child: Text('Abendessen'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedMealType = val);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'Portionen:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: servings > 1
                          ? () => setDialogState(() => servings--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$servings',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      onPressed: () => setDialogState(() => servings++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                ),
                onPressed: () {
                  c.assignMealToDay(
                    date: date,
                    recipeId: selectedRecipeId,
                    mealType: selectedMealType,
                    servings: servings,
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Zuweisen'),
              ),
            ],
          );
        },
      ),
    );
  }
}

