import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/recipe_models.dart';
import '../services/recipe_services.dart';
import '../state/app_state.dart';

class RecipeEditorScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const RecipeEditorScreen({
    super.key,
    required this.controller,
  });

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _IngredientRowModel {
  final TextEditingController amountCtrl;
  String unit;
  final TextEditingController nameCtrl;

  _IngredientRowModel({
    String amount = '',
    this.unit = 'g',
    String name = '',
  })  : amountCtrl = TextEditingController(text: amount),
        nameCtrl = TextEditingController(text: name);

  void dispose() {
    amountCtrl.dispose();
    nameCtrl.dispose();
  }
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  static const List<String> _unitOptions = [
    'g',
    'kg',
    'ml',
    'dl',
    'l',
    'EL',
    'TL',
    'Stk',
    'Bund',
    'Prise',
    'Dose',
    'Packung',
    '',
  ];

  static const Map<String, String> _visualThemes = {
    'waehe': '🥧 Wähe & Schweizer Fladen',
    'kaese': '🧀 Käse, Fondue & Raclette',
    'roesti': '🥔 Rösti, Kartoffelstock & Gratin',
    'geschnetzeltes': '🥩 Zürcher Geschnetzeltes',
    'hackfleisch': '🍲 Pfannengericht & Hackfleisch',
    'wurst': '🌭 Wurst-Spezialität & Grill',
    'fleisch': '🍖 Fleischgericht, Schnitzel & Braten',
    'gefluegel': '🍗 Geflügel, Poulet & Ofengemüse',
    'fisch': '🐟 Frischer Fisch & Meeresfrüchte',
    'teigwaren': '🍝 Pasta & Älplermagronen',
    'pizza': '🍕 Pizza & Flammkuchen',
    'risotto': '🍚 Tessiner Risotto & Reis',
    'suppe': '🥣 Suppe & Eintopf',
    'salat': '🥗 Frischer Salat',
    'dessert': '🍰 Feines Dessert & Torte',
    'backen': '🍞 Schweizer Backstube & Zopf',
    'fruehstueck': '🍳 Frühstück & Brunch',
    'curry': '🍛 Curry & Wok',
    'gemuese': '🥦 Bunte Gemüseküche',
  };

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _servingsCtrl;
  late final TextEditingController _prepCtrl;
  late final TextEditingController _cookCtrl;
  late final TextEditingController _restCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _sourceUrlCtrl;
  late final TextEditingController _newTagCtrl;

  String _visualTheme = 'geschnetzeltes';
  Uint8List? _pickedPhotoBytes;
  final ImagePicker _imagePicker = ImagePicker();
  final List<_IngredientRowModel> _ingredientRows = [];

  Future<void> _pickRecipePhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _pickedPhotoBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamera/Galerie ist auf diesem Gerät nicht verfügbar.'),
        ),
      );
    }
  }
  final List<TextEditingController> _stepControllers = [];
  final Set<String> _selectedCategories = {};
  final Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    final draft = widget.controller.editingDraft;
    _titleCtrl = TextEditingController(text: draft?.title ?? '');
    _descCtrl = TextEditingController(text: draft?.description ?? '');
    _servingsCtrl =
        TextEditingController(text: (draft?.servings ?? 4).toString());
    _prepCtrl =
        TextEditingController(text: (draft?.prepMinutes ?? 15).toString());
    _cookCtrl =
        TextEditingController(text: (draft?.cookMinutes ?? 20).toString());
    _restCtrl =
        TextEditingController(text: (draft?.restMinutes ?? 0).toString());
    _caloriesCtrl = TextEditingController(
      text: (draft?.nutrition.calories ?? 480).toString(),
    );
    _carbsCtrl = TextEditingController(
      text: (draft?.nutrition.carbs ?? 45).toString(),
    );
    _fatCtrl = TextEditingController(
      text: (draft?.nutrition.fat ?? 18).toString(),
    );
    _proteinCtrl = TextEditingController(
      text: (draft?.nutrition.protein ?? 24).toString(),
    );
    _notesCtrl = TextEditingController(text: draft?.notes ?? '');
    _sourceUrlCtrl = TextEditingController(text: draft?.sourceUrl ?? '');
    _newTagCtrl = TextEditingController();

    final themeCandidate = draft?.visualTheme;
    _visualTheme = _visualThemes.containsKey(themeCandidate)
        ? themeCandidate!
        : Recipe.inferTheme(draft?.title ?? '', draft?.categoryIds);
    if (!_visualThemes.containsKey(_visualTheme)) {
      _visualTheme = 'geschnetzeltes';
    }

    if (draft != null && draft.ingredients.isNotEmpty) {
      for (final ing in draft.ingredients) {
        final unitVal =
            _unitOptions.contains(ing.unit) ? ing.unit : _unitOptions.first;
        _ingredientRows.add(
          _IngredientRowModel(
            amount: Ingredient.formatAmount(ing.amount),
            unit: unitVal,
            name: ing.name,
          ),
        );
      }
    } else {
      _ingredientRows.addAll([
        _IngredientRowModel(amount: '400', unit: 'g', name: ''),
        _IngredientRowModel(amount: '2', unit: 'EL', name: ''),
      ]);
    }

    if (draft != null && draft.steps.isNotEmpty) {
      for (final step in draft.steps) {
        _stepControllers.add(TextEditingController(text: step));
      }
    } else {
      _stepControllers.addAll([
        TextEditingController(),
        TextEditingController(),
      ]);
    }

    if (draft != null) {
      _selectedCategories.addAll(draft.categoryIds);
      _selectedTags.addAll(draft.tags);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _servingsCtrl.dispose();
    _prepCtrl.dispose();
    _cookCtrl.dispose();
    _restCtrl.dispose();
    _caloriesCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _proteinCtrl.dispose();
    _notesCtrl.dispose();
    _sourceUrlCtrl.dispose();
    _newTagCtrl.dispose();
    for (final row in _ingredientRows) {
      row.dispose();
    }
    for (final s in _stepControllers) {
      s.dispose();
    }
    super.dispose();
  }

  List<Ingredient> _collectIngredients() {
    final list = <Ingredient>[];
    for (final row in _ingredientRows) {
      final name = row.nameCtrl.text.trim();
      if (name.isEmpty) continue;
      final rawAmt = row.amountCtrl.text.trim().replaceAll(',', '.');
      final amount = rawAmt.isEmpty ? null : double.tryParse(rawAmt);
      list.add(
        Ingredient(
          amount: amount,
          unit: row.unit,
          name: name,
        ),
      );
    }
    return list;
  }

  void _autoDetectCategories() {
    final ings = _collectIngredients();
    final detected = RecipeServices.detectCategoryIds(
      title: _titleCtrl.text,
      description: _descCtrl.text,
      ingredients: ings,
      availableCategories: widget.controller.categories,
    );
    setState(() {
      _selectedCategories.addAll(detected);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${detected.length} passende Kategorien anhand der Zutaten erkannt.',
        ),
      ),
    );
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte geben Sie einen Rezepttitel ein.'),
        ),
      );
      return;
    }

    final ingredients = _collectIngredients();
    final steps = _stepControllers
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final draft = widget.controller.editingDraft;
    final recipe = Recipe(
      id: draft?.id ?? 'rec-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: _descCtrl.text.trim().isEmpty
          ? 'Hausgemachtes Familienrezept aus dem Rezeptschatz.'
          : _descCtrl.text.trim(),
      imageUrl: draft?.imageUrl,
      visualTheme: _visualTheme,
      prepMinutes: int.tryParse(_prepCtrl.text.trim()) ?? 15,
      cookMinutes: int.tryParse(_cookCtrl.text.trim()) ?? 20,
      restMinutes: int.tryParse(_restCtrl.text.trim()) ?? 0,
      servings: (int.tryParse(_servingsCtrl.text.trim()) ?? 4).clamp(1, 50),
      nutrition: NutritionInfo(
        calories: int.tryParse(_caloriesCtrl.text.trim()) ?? 450,
        carbs: int.tryParse(_carbsCtrl.text.trim()) ?? 40,
        fat: int.tryParse(_fatCtrl.text.trim()) ?? 18,
        protein: int.tryParse(_proteinCtrl.text.trim()) ?? 22,
      ),
      ingredients: ingredients.isEmpty
          ? const [Ingredient(amount: 250, unit: 'g', name: 'Hauptzutat')]
          : ingredients,
      steps: steps.isEmpty
          ? const ['Zutaten vorbereiten und nach Geschmack zubereiten.']
          : steps,
      categoryIds: _selectedCategories.toList(),
      tags: _selectedTags.toList(),
      notes: _notesCtrl.text.trim(),
      sourceUrl: _sourceUrlCtrl.text.trim().isEmpty
          ? null
          : _sourceUrlCtrl.text.trim(),
      isFavorite: draft?.isFavorite ?? false,
      createdAt: draft?.createdAt ?? DateTime.now(),
      difficulty: draft?.difficulty ?? 'Mittel',
      rating: draft?.rating ?? 4.8,
    );

    widget.controller.saveRecipe(
      recipe,
      pendingImageBytes: _pickedPhotoBytes,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _pickedPhotoBytes != null
              ? 'Rezept „${recipe.title}“ inkl. Foto gespeichert & wird hochgeladen!'
              : 'Rezept „${recipe.title}“ erfolgreich gespeichert!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isEditing = c.editingDraft != null;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Top Header
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing
                      ? 'Rezept bearbeiten'
                      : 'Weg 1: Neues Rezept manuell erfassen',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1B5E20),
                      ),
                ),
                const Text(
                  'Für eigene Familienrezepte und freie Kreationen',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => c.navigateTo(AppSection.recipes),
                  child: const Text('Abbrechen'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Rezept speichern'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 1. Grunddaten & Rezeptbild
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Grunddaten, Zeiten & Nährwerte pro Portion',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Rezepttitel *',
                    hintText: 'z. B. Grossmutters Sonntagsbraten',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Kurzbeschreibung',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _visualTheme,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Rezeptbild / Kulinarische Darstellung',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.photo_camera_back_outlined),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: _visualThemes.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(
                            e.value,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _visualTheme = val);
                  },
                ),
                const SizedBox(height: 12),
                // Direct Recipe Photo Capture / Upload (POST /api/v1/recipes/{id}/image)
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _pickRecipePhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Foto aufnehmen'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickRecipePhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Foto aus Galerie'),
                    ),
                    if (_pickedPhotoBytes != null)
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _pickedPhotoBytes = null),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Foto entfernen'),
                      ),
                  ],
                ),
                if (_pickedPhotoBytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _pickedPhotoBytes!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Portionen & Zeiten
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _numberField(_servingsCtrl, 'Portionen', Icons.people),
                    _numberField(
                      _prepCtrl,
                      'Vorbereitung (Min.)',
                      Icons.timer_outlined,
                    ),
                    _numberField(
                      _cookCtrl,
                      'Kochzeit (Min.)',
                      Icons.soup_kitchen_outlined,
                    ),
                    _numberField(
                      _restCtrl,
                      'Ruhezeit (Min.)',
                      Icons.hourglass_bottom,
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Nährwerte
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _numberField(
                      _caloriesCtrl,
                      'Kalorien (kcal)',
                      Icons.local_fire_department_outlined,
                    ),
                    _numberField(
                      _carbsCtrl,
                      'Kohlenhydrate (g)',
                      Icons.grain,
                    ),
                    _numberField(_fatCtrl, 'Fett (g)', Icons.water_drop_outlined),
                    _numberField(
                      _proteinCtrl,
                      'Eiweiss (g)',
                      Icons.fitness_center,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 2. Zutaten erfassen (mit + Zutat hinzufügen & Pfeilsymbolen ↑ / ↓)
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '2. Zutaten erfassen (zeilenweise mit Mengenumrechnung)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        setState(() {
                          _ingredientRows.add(
                            _IngredientRowModel(amount: '100', unit: 'g', name: ''),
                          );
                        });
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('+ Zutat hinzufügen'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(_ingredientRows.length, (idx) {
                  final row = _ingredientRows[idx];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LayoutBuilder(
                      builder: (context, rowConstraints) {
                        final isNarrow = rowConstraints.maxWidth < 560;
                        final actions = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Nach oben verschieben',
                              onPressed: idx > 0
                                  ? () {
                                      setState(() {
                                        final item =
                                            _ingredientRows.removeAt(idx);
                                        _ingredientRows.insert(idx - 1, item);
                                      });
                                    }
                                  : null,
                              icon: const Icon(Icons.arrow_upward, size: 18),
                            ),
                            IconButton(
                              tooltip: 'Nach unten verschieben',
                              onPressed: idx < _ingredientRows.length - 1
                                  ? () {
                                      setState(() {
                                        final item =
                                            _ingredientRows.removeAt(idx);
                                        _ingredientRows.insert(idx + 1, item);
                                      });
                                    }
                                  : null,
                              icon: const Icon(Icons.arrow_downward, size: 18),
                            ),
                            IconButton(
                              tooltip: 'Zeile entfernen',
                              onPressed: _ingredientRows.length > 1
                                  ? () {
                                      setState(() {
                                        final removed =
                                            _ingredientRows.removeAt(idx);
                                        removed.dispose();
                                      });
                                    }
                                  : null,
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                            ),
                          ],
                        );

                        if (isNarrow) {
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: TextField(
                                        controller: row.amountCtrl,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: const InputDecoration(
                                          labelText: 'Menge',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 3,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: row.unit,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'Einheit',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        ),
                                        items: _unitOptions
                                            .map(
                                              (u) => DropdownMenuItem(
                                                value: u,
                                                child: Text(
                                                  u.isEmpty ? '(keine)' : u,
                                                  overflow: TextOverflow.ellipsis,
                                                  maxLines: 1,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setState(() => row.unit = val);
                                          }
                                        },
                                      ),
                                    ),
                                    actions,
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: row.nameCtrl,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Zutatenname (z. B. Kalbsgeschnetzeltes)',
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: TextField(
                                controller: row.amountCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Menge',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 110,
                              child: DropdownButtonFormField<String>(
                                initialValue: row.unit,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Einheit',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: _unitOptions
                                    .map(
                                      (u) => DropdownMenuItem(
                                        value: u,
                                        child: Text(
                                          u.isEmpty ? '(keine)' : u,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => row.unit = val);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: row.nameCtrl,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Zutatenname (z. B. Kalbsgeschnetzeltes)',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            actions,
                          ],
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 3. Zubereitungsschritte (+ Weiterer Schritt)
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '3. Zubereitungsschritte',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        setState(() {
                          _stepControllers.add(TextEditingController());
                        });
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('+ Weiterer Schritt'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(_stepControllers.length, (idx) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: const Color(0xFF2E7D32),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _stepControllers[idx],
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: 'Schritt ${idx + 1}',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _stepControllers.length > 1
                              ? () {
                                  setState(() {
                                    final removed =
                                        _stepControllers.removeAt(idx);
                                    removed.dispose();
                                  });
                                }
                              : null,
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 4. Kategorien & Schlagwörter + Notizen
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '4. Kategorien & Schlagwörter',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _autoDetectCategories,
                      icon: const Icon(Icons.auto_fix_high, size: 18),
                      label: const Text('Automatisch aus Zutaten erkennen'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: c.categories.map((cat) {
                    final checked = _selectedCategories.contains(cat.id);
                    return FilterChip(
                      avatar: Text(cat.emoji),
                      label: Text(cat.name),
                      selected: checked,
                      selectedColor: cat.color.withValues(alpha: 0.25),
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selectedCategories.add(cat.id);
                          } else {
                            _selectedCategories.remove(cat.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Schlagwörter / Tags (Eintippen & Enter drücken für neue Schlagwörter):',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: c.tags.toSet().map((tag) {
                    final checked = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: checked,
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 320,
                  child: TextField(
                    controller: _newTagCtrl,
                    onSubmitted: (val) {
                      if (val.trim().isNotEmpty) {
                        var formatted = val.trim();
                        if (!formatted.startsWith('#')) {
                          formatted = '#$formatted';
                        }
                        c.addTag(formatted);
                        setState(() {
                          _selectedTags.add(formatted);
                          _newTagCtrl.clear();
                        });
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Neues Schlagwort anlegen (+ Enter)',
                      hintText: 'z. B. #Familienhit',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText:
                        'Persönliche Notizen (Weinempfehlung, Backofeneinstellungen, Tipps)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _sourceUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Quell-URL (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            ),
            onPressed: _save,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text(
              'Rezept speichern',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _numberField(
    TextEditingController ctrl,
    String label,
    IconData icon,
  ) {
    return SizedBox(
      width: 190,
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 18),
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
