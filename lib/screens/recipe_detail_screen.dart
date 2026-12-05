import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/recipe_models.dart';
import '../services/error_reporter_service.dart';
import '../services/recipe_print_service.dart';
import '../state/app_state.dart';
import '../widgets/database_sync_dialog.dart';
import '../widgets/recipe_visual_banner.dart';

class RecipeDetailScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const RecipeDetailScreen({
    super.key,
    required this.controller,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  String? _currentRecipeId;
  int _activeServings = 4;
  final Set<int> _checkedIngredients = {};
  final Set<int> _checkedSteps = {};

  // Kitchen Wakelock state
  bool _keepScreenOn = true;

  // Integrated Cooking Timer state
  Timer? _cookingTimer;
  int _timerRemainingSeconds = 0;
  bool _timerRunning = false;
  String _timerLabel = '';

  @override
  void initState() {
    super.initState();
    _applyWakelock(true);
  }

  @override
  void dispose() {
    _cookingTimer?.cancel();
    _applyWakelock(false);
    super.dispose();
  }

  Future<void> _applyWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Ignore on unsupported platforms / headless tests
    }
  }

  void _toggleWakelock() {
    setState(() => _keepScreenOn = !_keepScreenOn);
    _applyWakelock(_keepScreenOn);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          _keepScreenOn
              ? 'Bildschirm bleibt beim Kochen aktiv.'
              : 'Automatisches Abdunkeln wieder aktiv.',
        ),
      ),
    );
  }

  void _startCookingTimer(int minutes, String label) {
    _cookingTimer?.cancel();
    setState(() {
      _timerRemainingSeconds = minutes * 60;
      _timerLabel = label;
      _timerRunning = true;
    });
    _cookingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_timerRunning) return;
      if (_timerRemainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _timerRemainingSeconds = 0;
          _timerRunning = false;
        });
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF2E7D32),
            duration: const Duration(seconds: 6),
            content: Text('⏰ Koch-Timer abgelaufen: $_timerLabel!'),
          ),
        );
      } else {
        setState(() => _timerRemainingSeconds--);
      }
    });
  }

  void _stopCookingTimer() {
    _cookingTimer?.cancel();
    setState(() {
      _timerRemainingSeconds = 0;
      _timerRunning = false;
      _timerLabel = '';
    });
  }

  String _formatTimer(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int? _extractMinutesFromStep(String stepText) {
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:[-–]\s*\d+(?:[.,]\d+)?)?\s*(Minuten|Minute|Min\.|Stunden|Stunde|Std\.)',
      caseSensitive: false,
    ).firstMatch(stepText);
    if (match == null) return null;
    final rawVal = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (rawVal == null || rawVal <= 0) return null;
    final unit = match.group(2)!.toLowerCase();
    if (unit.startsWith('st')) {
      return (rawVal * 60).round();
    }
    return rawVal.round();
  }

  Future<void> _shareRecipe(Recipe recipe) async {
    final buffer = StringBuffer()
      ..writeln('📖 ${recipe.title}')
      ..writeln('${recipe.description}\n')
      ..writeln('👥 Portionen: $_activeServings | ⏱️ Gesamtzeit: ${recipe.totalMinutes} Min.\n')
      ..writeln('Zutaten:');
    for (final ing in recipe.ingredients) {
      buffer.writeln('• ${ing.formatScaled(recipe.servings, _activeServings)}');
    }
    buffer.writeln('\nZubereitung:');
    for (var i = 0; i < recipe.steps.length; i++) {
      buffer.writeln('${i + 1}. ${recipe.steps[i]}');
    }
    if (recipe.sourceUrl != null && recipe.sourceUrl!.trim().isNotEmpty) {
      buffer.writeln('\nQuelle: ${recipe.sourceUrl}');
    }
    buffer.writeln('\nGesendet mit Rezeptschatz');

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: buffer.toString(),
          subject: recipe.title,
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rezept zum Teilen in die Zwischenablage kopiert!'),
          ),
        );
      }
    }
  }

  void _syncWithRecipe(Recipe recipe) {
    if (_currentRecipeId != recipe.id) {
      _currentRecipeId = recipe.id;
      _activeServings = recipe.servings;
      _checkedIngredients.clear();
      _checkedSteps.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final recipe = c.selectedRecipe;
    if (recipe == null) {
      return Center(
        child: FilledButton(
          onPressed: () => c.navigateTo(AppSection.recipes),
          child: const Text('Zurück zur Rezeptübersicht'),
        ),
      );
    }

    _syncWithRecipe(recipe);
    final categories = recipe.categoryIds
        .map(c.getCategoryById)
        .whereType<RecipeCategory>()
        .toList();
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return RefreshIndicator(
      color: const Color(0xFF2E7D32),
      onRefresh: () => triggerDatabaseSyncWithFeedback(context, c),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          // Top Action Bar (Zurück, Bearbeiten, Favorit, 🖨️ Drucken)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => c.navigateTo(AppSection.recipes),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Zurück zur Rezeptübersicht'),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: c.isSyncing
                        ? null
                        : () => triggerDatabaseSyncWithFeedback(context, c),
                    icon: c.isSyncing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF2E7D32),
                            ),
                          )
                        : const Icon(Icons.sync, size: 18),
                    label: const Text('Aus DB aktualisieren'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => c.toggleFavorite(recipe.id),
                    icon: Icon(
                      recipe.isFavorite
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: recipe.isFavorite ? Colors.amber.shade700 : null,
                    ),
                    label: Text(recipe.isFavorite ? 'Favorit' : 'Merken'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                    ),
                    onPressed: recipe.steps.isEmpty
                        ? null
                        : () => _openStepByStepCookingMode(context, recipe),
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: const Text('👨‍🍳 Koch-Modus'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _toggleWakelock,
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          _keepScreenOn ? const Color(0xFFE8F5E9) : null,
                      foregroundColor:
                          _keepScreenOn ? const Color(0xFF1B5E20) : null,
                    ),
                    icon: Icon(
                      _keepScreenOn ? Icons.light_mode : Icons.dark_mode_outlined,
                      size: 18,
                    ),
                    label: Text(_keepScreenOn ? 'Display wach' : 'Display normal'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _shareRecipe(recipe),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Teilen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _showPrintPreviewDialog(context, recipe),
                    icon: const Icon(Icons.print_outlined),
                    label: const Text('🖨️ Drucken / PDF'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => c.openRecipeEditor(existingOrDraft: recipe),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Bearbeiten'),
                  ),
                  IconButton(
                    tooltip: 'Rezept löschen',
                    onPressed: () => _confirmDelete(context, recipe),
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  ),
                ],
              ),
            ],
          ),
        const SizedBox(height: 12),

        // Active Cooking Timer Banner
        if (_timerRemainingSeconds > 0 || _timerLabel.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _timerRunning
                  ? const Color(0xFF1B5E20)
                  : Colors.orange.shade800,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer, color: Colors.white, size: 24),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatTimer(_timerRemainingSeconds),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          _timerLabel,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _timerRunning ? 'Pausieren' : 'Fortsetzen',
                      onPressed: () =>
                          setState(() => _timerRunning = !_timerRunning),
                      icon: Icon(
                        _timerRunning ? Icons.pause_circle : Icons.play_circle,
                        color: Colors.white,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _timerRemainingSeconds += 60),
                      child: const Text(
                        '+1 Min',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Timer stoppen',
                      onPressed: _stopCookingTimer,
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // Large Recipe Header Card
        Card(
          elevation: 1,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecipeVisualBanner(
                recipe: recipe,
                height: 230,
                authToken: c.apiToken,
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Categories & clickable Tags
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...categories.map(
                          (cat) => ActionChip(
                            avatar: Text(cat.emoji),
                            backgroundColor: cat.color.withValues(alpha: 0.14),
                            side: BorderSide(color: cat.color.withValues(alpha: 0.4)),
                            label: Text(
                              cat.name,
                              style: TextStyle(
                                color: cat.color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: () {
                              c.resetAllFilters();
                              c.selectCategoryFilter(cat.id);
                              c.navigateTo(AppSection.recipes);
                            },
                          ),
                        ),
                        ...recipe.tags.toSet().map(
                          (tag) => ActionChip(
                            backgroundColor: const Color(0xFFE8F5E9),
                            label: Text(
                              tag,
                              style: const TextStyle(
                                color: Color(0xFF1B5E20),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: () => c.selectTagFilter(tag),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      recipe.title,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1B5E20),
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      recipe.description,
                      style: const TextStyle(
                        fontSize: 15.5,
                        height: 1.45,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Family Rating (1-5 Stars) & "Heute gekocht" Tracker
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ...List.generate(5, (starIdx) {
                              final filled = recipe.rating >= starIdx + 0.5;
                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => c.rateRecipe(
                                  recipe.id,
                                  (starIdx + 1).toDouble(),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    filled
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    size: 22,
                                    color: Colors.amber.shade700,
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(width: 6),
                            Text(
                              recipe.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: const Color(0xFFE8F5E9),
                            foregroundColor: const Color(0xFF1B5E20),
                          ),
                          onPressed: () {
                            c.markRecipeCookedToday(recipe.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF2E7D32),
                                content: Text(
                                  '👨‍🍳 „${recipe.title}“ als heute gekocht markiert!',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check_circle_outline, size: 17),
                          label: Text(
                            recipe.lastCookedAt != null
                                ? 'Heute gekocht (${recipe.cookedCount}× • zuletzt ${recipe.lastCookedAt!.day.toString().padLeft(2, '0')}.${recipe.lastCookedAt!.month.toString().padLeft(2, '0')}.${recipe.lastCookedAt!.year})'
                                : 'Heute gekocht',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Times & Nutrition Info Bar
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _infoTile(
                          icon: Icons.timer_outlined,
                          label: 'Vorbereitung',
                          value: '${recipe.prepMinutes} Min.',
                        ),
                        _infoTile(
                          icon: Icons.soup_kitchen_outlined,
                          label: 'Kochzeit',
                          value: '${recipe.cookMinutes} Min.',
                        ),
                        if (recipe.restMinutes > 0)
                          _infoTile(
                            icon: Icons.hourglass_bottom,
                            label: 'Ruhezeit',
                            value: '${recipe.restMinutes} Min.',
                          ),
                        _infoTile(
                          icon: Icons.schedule,
                          label: 'Gesamtzeit',
                          value: '${recipe.totalMinutes} Min.',
                          highlight: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Nutrition per serving
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F8E9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFC5E1A5)),
                      ),
                      child: Wrap(
                        spacing: 24,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.monitor_heart_outlined,
                                color: Color(0xFF2E7D32),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Nährwerte pro Portion:',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1B5E20),
                                ),
                              ),
                            ],
                          ),
                          _nutritionBadge(
                            'Kalorien',
                            '${recipe.nutrition.calories} kcal',
                          ),
                          _nutritionBadge(
                            'Kohlenhydrate',
                            '${recipe.nutrition.carbs} g',
                          ),
                          _nutritionBadge(
                            'Fett',
                            '${recipe.nutrition.fat} g',
                          ),
                          _nutritionBadge(
                            'Eiweiss',
                            '${recipe.nutrition.protein} g',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Main Cooking View: Ingredients (with dynamic portion calculator) & Steps
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _buildIngredientsCard(context, recipe, c),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 7,
                child: _buildStepsAndNotesColumn(context, recipe),
              ),
            ],
          )
        else ...[
          _buildIngredientsCard(context, recipe, c),
          const SizedBox(height: 20),
          _buildStepsAndNotesColumn(context, recipe),
        ],
      ],
      ),
    );
  }

  Widget _buildIngredientsCard(
    BuildContext context,
    Recipe recipe,
    RezeptSchatzController c,
  ) {
    return Card(
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.green.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Zutaten & Portionsrechner',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 12),

            // Dynamic Portion Calculator (+ / -)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people, color: Color(0xFF1B5E20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$_activeServings ${_activeServings == 1 ? 'Portion' : 'Portionen'}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Portionen verringern (-)',
                    onPressed: _activeServings > 1
                        ? () => setState(() => _activeServings--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                    ),
                    tooltip: 'Portionen erhöhen (+)',
                    onPressed: () => setState(() => _activeServings++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Interactive Ingredient Checkboxes for Cooking
            const Text(
              'Tippen Sie beim Kochen auf eine Zutat, um sie abzuhaken:',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            ...List.generate(recipe.ingredients.length, (index) {
              final ing = recipe.ingredients[index];
              final isChecked = _checkedIngredients.contains(index);
              final qtyText =
                  ing.scaledQuantityLabel(recipe.servings, _activeServings);

              return CheckboxListTile(
                value: isChecked,
                activeColor: const Color(0xFF2E7D32),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (_) {
                  setState(() {
                    if (isChecked) {
                      _checkedIngredients.remove(index);
                    } else {
                      _checkedIngredients.add(index);
                    }
                  });
                },
                title: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 15,
                      color: isChecked ? Colors.grey : Colors.black87,
                      decoration:
                          isChecked ? TextDecoration.lineThrough : null,
                    ),
                    children: [
                      if (qtyText.isNotEmpty)
                        TextSpan(
                          text: '$qtyText  ',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isChecked
                                ? Colors.grey
                                : const Color(0xFF1B5E20),
                          ),
                        ),
                      TextSpan(text: ing.name),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),

            // 1-Click Add to Shopping List (with current scaled portions!)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  c.addRecipeIngredientsToShoppingList(recipe, _activeServings);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Alle Zutaten für $_activeServings Portionen auf die Einkaufsliste übertragen!',
                      ),
                      action: SnackBarAction(
                        label: 'Zur Einkaufsliste',
                        onPressed: () => c.navigateTo(AppSection.shoppingList),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(
                  'Zur Einkaufsliste hinzufügen ($_activeServings Port.)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepsAndNotesColumn(BuildContext context, Recipe recipe) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preparation Steps Card
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Zubereitungsschritte',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 14),
                ...List.generate(recipe.steps.length, (index) {
                  final stepText = recipe.steps[index];
                  final isDone = _checkedSteps.contains(index);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          if (isDone) {
                            _checkedSteps.remove(index);
                          } else {
                            _checkedSteps.add(index);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFFF1F8E9)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDone
                                ? const Color(0xFF81C784)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: isDone
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFF1B5E20),
                              child: isDone
                                  ? const Icon(
                                      Icons.check,
                                      size: 18,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stepText,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      height: 1.45,
                                      color: isDone
                                          ? Colors.black54
                                          : Colors.black87,
                                      decoration: isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (_extractMinutesFromStep(stepText) !=
                                      null) ...[
                                    const SizedBox(height: 8),
                                    ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: const Color(0xFFE8F5E9),
                                      avatar: const Icon(
                                        Icons.timer_outlined,
                                        size: 16,
                                        color: Color(0xFF1B5E20),
                                      ),
                                      label: Text(
                                        'Timer: ${_extractMinutesFromStep(stepText)} Min. starten',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1B5E20),
                                        ),
                                      ),
                                      onPressed: () {
                                        final mins =
                                            _extractMinutesFromStep(stepText)!;
                                        _startCookingTimer(
                                          mins,
                                          'Schritt ${index + 1} (${recipe.title})',
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

        // Personal Notes Card
        if (recipe.notes.trim().isNotEmpty || recipe.sourceUrl != null) ...[
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: const Color(0xFFFFFDE7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.amber.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.amber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Persönliche Notizen & Küchen-Tipps',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (recipe.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      recipe.notes,
                      style: const TextStyle(fontSize: 14.5, height: 1.4),
                    ),
                  ],
                  if (recipe.sourceUrl != null &&
                      recipe.sourceUrl!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Quelle: ${recipe.sourceUrl}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF2E7D32) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 18,
            color: highlight ? Colors.white : const Color(0xFF2E7D32),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: highlight ? Colors.white70 : Colors.black54,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: highlight ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nutritionBadge(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1B5E20),
          ),
        ),
      ],
    );
  }

  void _openStepByStepCookingMode(BuildContext context, Recipe recipe) {
    var currentStep = 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final stepText = recipe.steps[currentStep];
          final mins = _extractMinutesFromStep(stepText);
          final progress = (currentStep + 1) / recipe.steps.length;

          return Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(
                backgroundColor: const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                title: Text(
                  '👨‍🍳 ${recipe.title}',
                  overflow: TextOverflow.ellipsis,
                ),
                leading: IconButton(
                  tooltip: 'Koch-Modus beenden',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Schritt ${currentStep + 1} von ${recipe.steps.length}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          Text(
                            '👥 $_activeServings Portionen',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: const Color(0xFF2E7D32),
                      ),
                      const SizedBox(height: 28),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  stepText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    height: 1.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (mins != null) ...[
                                  const SizedBox(height: 24),
                                  FilledButton.tonalIcon(
                                    onPressed: () {
                                      _startCookingTimer(
                                        mins,
                                        'Schritt ${currentStep + 1} (${recipe.title})',
                                      );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor:
                                              const Color(0xFF2E7D32),
                                          content: Text(
                                            '⏱️ Timer über $mins Min. gestartet!',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.timer_outlined),
                                    label: Text('⏱️ $mins Min. Timer starten'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: currentStep > 0
                                  ? () => setDialogState(() => currentStep--)
                                  : null,
                              icon: const Icon(Icons.arrow_back),
                              label: const Text(
                                'Zurück',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2E7D32),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: currentStep < recipe.steps.length - 1
                                  ? () => setDialogState(() => currentStep++)
                                  : () {
                                      widget.controller
                                          .markRecipeCookedToday(recipe.id);
                                      Navigator.of(ctx).pop();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          backgroundColor: Color(0xFF2E7D32),
                                          content: Text(
                                            '🎉 En Guete! Rezept als heute gekocht markiert.',
                                          ),
                                        ),
                                      );
                                    },
                              icon: Icon(
                                currentStep < recipe.steps.length - 1
                                    ? Icons.arrow_forward
                                    : Icons.check_circle,
                              ),
                              label: Text(
                                currentStep < recipe.steps.length - 1
                                    ? 'Weiter'
                                    : 'Fertig! 🎉',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Opens the clean, printer-friendly Print & PDF Export view (Section 4).
  void _showPrintPreviewDialog(BuildContext context, Recipe recipe) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.print, color: Colors.black87),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Druckansicht & PDF-Export (Druckeroptimiert ohne Menüs)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(thickness: 1.5),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          recipe.description,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Portionen: $_activeServings  |  Vorbereitung: ${recipe.prepMinutes} Min.  |  Kochzeit: ${recipe.cookMinutes} Min.  |  Nährwerte/Portion: ${recipe.nutrition.calories} kcal (${recipe.nutrition.carbs}g KH, ${recipe.nutrition.fat}g Fett, ${recipe.nutrition.protein}g Eiweiss)',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          'Zutaten:',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...recipe.ingredients.map(
                          (ing) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text(
                              '• ${ing.formatScaled(recipe.servings, _activeServings)}',
                              style: const TextStyle(fontSize: 14.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Zubereitung:',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(recipe.steps.length, (idx) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              '${idx + 1}. ${recipe.steps[idx]}',
                              style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.4,
                              ),
                            ),
                          );
                        }),
                        if (recipe.notes.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Notizen: ${recipe.notes}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        final text = StringBuffer()
                          ..writeln(recipe.title)
                          ..writeln(recipe.description)
                          ..writeln('\nZutaten ($_activeServings Portionen):');
                        for (final ing in recipe.ingredients) {
                          text.writeln(
                            '- ${ing.formatScaled(recipe.servings, _activeServings)}',
                          );
                        }
                        text.writeln('\nZubereitung:');
                        for (var i = 0; i < recipe.steps.length; i++) {
                          text.writeln('${i + 1}. ${recipe.steps[i]}');
                        }
                        Clipboard.setData(
                          ClipboardData(text: text.toString()),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Drucktext in die Zwischenablage kopiert!',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Text kopieren'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        Navigator.pop(ctx);
                        try {
                          await RecipePrintService.shareRecipePdf(
                            recipe,
                            activeServings: _activeServings,
                          );
                        } catch (e, st) {
                          ErrorReporterService.reportError(
                            area: 'Drucken / PDF',
                            title: 'PDF-Export fehlgeschlagen (${recipe.title})',
                            details: '$e',
                            stackTrace: st,
                          );
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.red.shade800,
                              content: Text('PDF-Export fehlgeschlagen: $e'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF teilen'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        Navigator.pop(ctx);
                        try {
                          await RecipePrintService.printRecipe(
                            recipe,
                            activeServings: _activeServings,
                          );
                        } catch (e, st) {
                          ErrorReporterService.reportError(
                            area: 'Drucken / PDF',
                            title: 'Druckdialog fehlgeschlagen (${recipe.title})',
                            details: '$e',
                            stackTrace: st,
                          );
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.red.shade800,
                              content: Text(
                                'Druckdialog konnte nicht geöffnet werden: $e',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.print),
                      label: const Text('Jetzt drucken'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Recipe recipe) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rezept löschen?'),
        content: Text(
          'Möchten Sie „${recipe.title}“ wirklich aus Ihrem Rezeptschatz entfernen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              widget.controller.deleteRecipe(recipe.id);
            },
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
  }
}

