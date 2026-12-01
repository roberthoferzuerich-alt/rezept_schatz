import 'package:flutter/material.dart';
import '../models/recipe_models.dart';
import '../state/app_state.dart';

class CategoriesTagsScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const CategoriesTagsScreen({
    super.key,
    required this.controller,
  });

  @override
  State<CategoriesTagsScreen> createState() => _CategoriesTagsScreenState();
}

class _CategoriesTagsScreenState extends State<CategoriesTagsScreen> {
  static const List<int> _paletteColors = [
    0xFFC62828,
    0xFFD84315,
    0xFFEF6C00,
    0xFFF57F17,
    0xFFF9A825,
    0xFF2E7D32,
    0xFF558B2F,
    0xFF00838F,
    0xFF0277BD,
    0xFF6A1B9A,
    0xFFAD1457,
    0xFF6D4C41,
  ];

  final TextEditingController _newTagCtrl = TextEditingController();

  @override
  void dispose() {
    _newTagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final mainIngredients = c.categories
        .where((cat) => cat.group == CategoryGroup.mainIngredient)
        .toList();
    final mealTypes = c.categories
        .where((cat) => cat.group == CategoryGroup.mealType)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Top Header + Auto Categorize Action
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
                  'Kategorien & Schlagwörter verwalten (/categories & /tags)',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1B5E20),
                      ),
                ),
                const Text(
                  'Individuelle Erkennungsfarben, automatische Zutaten-Zuordnung & flexible #Schlagwörter',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    final msg = c.runArtisanCommand(
                      'php artisan recipes:assign-ingredient-categories',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(msg)),
                    );
                  },
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text(
                    'Automatische Kategorienerkennung starten',
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: () => _showEditCategoryDialog(context, c),
                  icon: const Icon(Icons.add),
                  label: const Text('Neue Kategorie'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 1. Hauptzutaten Section
        _buildCategorySectionCard(
          context: context,
          title: 'Hauptzutaten (Fleisch, Geflügel, Fisch, Teigwaren, Reis, Kartoffel, Gemüse, Pilz, Käse)',
          categories: mainIngredients,
          controller: c,
        ),
        const SizedBox(height: 18),

        // 2. Mahlzeitenarten Section
        _buildCategorySectionCard(
          context: context,
          title: 'Mahlzeitenarten (Suppe, Salat, Dessert, Backen)',
          categories: mealTypes,
          controller: c,
        ),
        const SizedBox(height: 22),

        // 3. Schlagwörter / Tags (/tags) Section
        Card(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.tag, color: Color(0xFF2E7D32)),
                        SizedBox(width: 8),
                        Text(
                          'Schlagwörter / Tags (/tags)',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1B5E20),
                          ),
                        ),
                      ],
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        final msg = c.runArtisanCommand(
                          'php artisan recipes:assign-tags',
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(msg)),
                        );
                      },
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: const Text('Automatische Schlagwörter zuweisen'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tippen Sie auf ein Schlagwort, um alle zugehörigen Rezepte anzuzeigen, oder legen Sie unten eigene Schlagwörter an:',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 14),
                if (c.tags.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Noch keine Schlagwörter vorhanden. Tippen Sie oben auf "Automatische Schlagwörter zuweisen" oder fügen Sie unten eines hinzu.',
                      style: TextStyle(color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: c.tags.toSet().map((tag) {
                      final count = c.allRecipes
                          .where((r) => r.tags.any((t) => t.toLowerCase() == tag.toLowerCase()))
                          .length;
                      return InputChip(
                        backgroundColor: const Color(0xFFE8F5E9),
                        label: Text(
                          '$tag ($count)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1B5E20),
                          ),
                        ),
                        onPressed: () {
                          c.resetAllFilters();
                          c.selectTagFilter(tag);
                        },
                        onDeleted: () => c.deleteTag(tag),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 16),
                // Schnellvorschläge für Standard-Schlagwörter
                const Text(
                  'Standard-Schlagwörter (Antippen zum schnellen Hinzufügen):',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    '#Schnell (< 30 Min.)',
                    '#Schweizer Küche',
                    '#Klassiker',
                    '#Vegetarisch',
                    '#Backofen',
                    '#Gäste & Fest',
                    '#Einfach & Alltag',
                    '#Sommer',
                    '#Winter & Deftig',
                    '#Low-Carb',
                    '#Apéro & Fingerfood',
                    '#Resteverwertung',
                  ].where((t) => !c.tags.any((existing) => existing.toLowerCase() == t.toLowerCase())).map((stdTag) {
                    return ActionChip(
                      avatar: const Icon(Icons.add, size: 14, color: Color(0xFF2E7D32)),
                      label: Text(stdTag, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        c.addTag(stdTag);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Schlagwort $stdTag hinzugefügt')),
                        );
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagCtrl,
                        onSubmitted: (v) {
                          if (v.trim().isNotEmpty) {
                            c.addTag(v);
                            _newTagCtrl.clear();
                          }
                        },
                        decoration: const InputDecoration(
                          labelText:
                              'Eigenes Schlagwort anlegen (Eintippen + Enter)',
                          hintText: 'z. B. #Hüttenabend, #Grillieren, #Kinderhit',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                      onPressed: () {
                        if (_newTagCtrl.text.trim().isNotEmpty) {
                          c.addTag(_newTagCtrl.text);
                          _newTagCtrl.clear();
                        }
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Anlegen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySectionCard({
    required BuildContext context,
    required String title,
    required List<RecipeCategory> categories,
    required RezeptSchatzController controller,
  }) {
    return Card(
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: categories.map((cat) {
                final recipeCount = controller.allRecipes
                    .where((r) => r.categoryIds.contains(cat.id))
                    .length;
                return Container(
                  width: 310,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cat.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: cat.color,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              cat.emoji,
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                controller.resetAllFilters();
                                controller.selectCategoryFilter(cat.id);
                                controller.navigateTo(AppSection.recipes);
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: cat.color,
                                    ),
                                  ),
                                  Text(
                                    '$recipeCount Rezepte',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Farbe & Schlüsselwörter bearbeiten',
                            onPressed: () => _showEditCategoryDialog(
                              context,
                              controller,
                              existing: cat,
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Erkennungs-Wörter: ${cat.keywords.join(', ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCategoryDialog(
    BuildContext context,
    RezeptSchatzController c, {
    RecipeCategory? existing,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => _EditCategoryDialog(
        controller: c,
        paletteColors: _paletteColors,
        existing: existing,
      ),
    );
  }
}

class _EditCategoryDialog extends StatefulWidget {
  final RezeptSchatzController controller;
  final List<int> paletteColors;
  final RecipeCategory? existing;

  const _EditCategoryDialog({
    required this.controller,
    required this.paletteColors,
    this.existing,
  });

  @override
  State<_EditCategoryDialog> createState() => _EditCategoryDialogState();
}

class _EditCategoryDialogState extends State<_EditCategoryDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emojiCtrl;
  late final TextEditingController _keywordsCtrl;
  late CategoryGroup _group;
  late int _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _emojiCtrl = TextEditingController(text: widget.existing?.emoji ?? '🍽️');
    _keywordsCtrl = TextEditingController(
      text: widget.existing?.keywords.join(', ') ?? '',
    );
    _group = widget.existing?.group ?? CategoryGroup.mainIngredient;
    _selectedColor = widget.existing?.colorValue ?? widget.paletteColors.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emojiCtrl.dispose();
    _keywordsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? 'Neue Kategorie anlegen'
            : 'Kategorie bearbeiten',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 70,
                  child: TextField(
                    controller: _emojiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Icon',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Kategoriename',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CategoryGroup>(
              initialValue: _group,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Gruppe',
                border: OutlineInputBorder(),
              ),
              items: CategoryGroup.values
                  .map(
                    (g) => DropdownMenuItem(
                      value: g,
                      child: Text(g.label),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _group = val);
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Individuelle Erkennungsfarbe:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.paletteColors.map((colorVal) {
                final isSel = _selectedColor == colorVal;
                return InkWell(
                  onTap: () => setState(() => _selectedColor = colorVal),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(colorVal),
                    child: isSel
                        ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _keywordsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText:
                    'Schlüsselwörter für automatische Erkennung (kommagetrennt)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            final kw = _keywordsCtrl.text
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
            final cat = RecipeCategory(
              id: widget.existing?.id ??
                  'cat-${DateTime.now().millisecondsSinceEpoch}',
              name: name,
              group: _group,
              colorValue: _selectedColor,
              keywords: kw,
              emoji: _emojiCtrl.text.trim().isEmpty
                  ? '🍽️'
                  : _emojiCtrl.text.trim(),
            );
            widget.controller.saveCategory(cat);
            Navigator.of(context).pop();
          },
          child: const Text('Speichern'),
        ),
      ],
    );
  }
}

