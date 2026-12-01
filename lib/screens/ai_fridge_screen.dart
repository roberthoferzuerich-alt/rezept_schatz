import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/database_sync_service.dart';
import '../services/recipe_services.dart';
import '../state/app_state.dart';

class AiFridgeScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const AiFridgeScreen({
    super.key,
    required this.controller,
  });

  @override
  State<AiFridgeScreen> createState() => _AiFridgeScreenState();
}

class _AiFridgeScreenState extends State<AiFridgeScreen> {
  static const List<int> _timeOptions = [15, 30, 45, 60];
  static const List<int> _portionOptions = [1, 2, 4, 6];
  static const List<String> _dietOptions = [
    'Normal',
    'Vegetarisch',
    'Vegan',
    'Low-Carb',
    'Schnell & einfach',
  ];

  String _selectedPresetKey =
      'Schweizer Familien-Kühlschrank (Hackfleisch, Rüebli, Käse, Rahm)';
  final List<String> _detectedFridgeItems = [
    'Hackfleisch',
    'Karotten',
    'Käse',
    'Eier',
    'Rahm',
  ];
  final TextEditingController _addItemCtrl = TextEditingController();
  final TextEditingController _customWishesCtrl =
      TextEditingController(text: 'Gerne mit Pasta, nicht zu scharf');

  int _maxMinutes = 30;
  int _servings = 4;
  String _dietStyle = 'Normal';
  bool _isGenerating = false;
  FridgeAiResult? _aiResult;
  Uint8List? _capturedPhotoBytes;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickFridgePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedPhotoBytes = bytes;
        _isGenerating = true;
      });

      final apiKey = widget.controller.geminiApiKey.trim();
      if (apiKey.isNotEmpty) {
        final rawItems = await DatabaseSyncService.analyzeImageWithGemini(
          apiKey: apiKey,
          model: widget.controller.geminiModel,
          imageBytes: bytes,
          mimeType: 'image/jpeg',
          prompt:
              'Liste alle erkennbaren Lebensmittel auf diesem Kühlschrank-Foto auf Deutsch kommagetrennt auf (nur die Namen, z. B. Eier, Käse, Karotten, Rahm).',
        );
        if (mounted && rawItems != null && rawItems.trim().isNotEmpty) {
          final parsed = rawItems
              .split(RegExp(r'[,;\n]+'))
              .map((s) => s.replaceFirst(RegExp(r'^[-•*\d.)\s]+'), '').trim())
              .where((s) => s.isNotEmpty && s.length < 40)
              .toList();
          if (parsed.isNotEmpty) {
            setState(() {
              _detectedFridgeItems
                ..clear()
                ..addAll(parsed);
            });
          }
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Kühlschrankfoto aufgenommen! Für automatische Foto-Erkennung Gemini API-Key unter Administration eintragen oder Zutaten-Chips unten anpassen.',
            ),
          ),
        );
      }

      if (mounted) {
        await _generateRecipe();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kamera/Galerie auf diesem Gerät nicht verfügbar – bitte Beispiel-Foto oder Zutaten-Chips nutzen.',
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _generateRecipe();
  }

  @override
  void dispose() {
    _addItemCtrl.dispose();
    _customWishesCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateRecipe() async {
    setState(() => _isGenerating = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final res = RecipeServices.generateFridgeRecipe(
      detectedIngredients: _detectedFridgeItems,
      maxMinutes: _maxMinutes,
      servings: _servings,
      dietStyle: _dietStyle,
      customWishes: _customWishesCtrl.text.trim(),
      availableCategories: widget.controller.categories,
    );
    setState(() {
      _aiResult = res;
      _isGenerating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final presets = RecipeServices.sampleFridgePhotos();
    final isWide = MediaQuery.sizeOf(context).width >= 920;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Top Header Card
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.green.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 32,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weg 4: 🤖 Mit KI & Kühlschrank kochen (/recipes/chatgpt)',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1B5E20),
                            ),
                      ),
                      Text(
                        'Multimodale Bild- & Lebensmittelerkennung über Google Gemini (${c.geminiModel}) • Schweizer Alltagsrezept inkl. Nährwertberechnung',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _buildFridgeCameraAndCriteriaCard(presets),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 7,
                child: _buildGeneratedRecipeCard(c),
              ),
            ],
          )
        else ...[
          _buildFridgeCameraAndCriteriaCard(presets),
          const SizedBox(height: 20),
          _buildGeneratedRecipeCard(c),
        ],
      ],
    );
  }

  Widget _buildFridgeCameraAndCriteriaCard(
    Map<String, List<String>> presets,
  ) {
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
            const Text(
              '1. Kühlschrank fotografieren & Lebensmittel erkennen',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 12),

            // Simulated Fridge Photo Viewfinder
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.kitchen_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Kühlschrank-Kamera & Vorratsschrank-Scan',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF1B5E20),
                        ),
                        onPressed: _isGenerating
                            ? null
                            : () => _pickFridgePhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera, size: 18),
                        label: const Text('Kamera'),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Foto aus Galerie wählen',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.9),
                          foregroundColor: const Color(0xFF1B5E20),
                        ),
                        onPressed: _isGenerating
                            ? null
                            : () => _pickFridgePhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                      ),
                    ],
                  ),
                  if (_capturedPhotoBytes != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        _capturedPhotoBytes!,
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPresetKey,
                    isExpanded: true,
                    dropdownColor: Colors.white,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      labelText: 'Beispiel-Kühlschrankfoto wählen',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    items: presets.keys
                        .map(
                          (k) => DropdownMenuItem(
                            value: k,
                            child: Text(
                              k,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedPresetKey = val;
                          _detectedFridgeItems
                            ..clear()
                            ..addAll(presets[val]!);
                        });
                        _generateRecipe();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Green Ingredient Chips (Section 5, Weg 4)
            const Text(
              'Von Google Gemini erkannte Lebensmittel (grüne Zutaten-Chips):',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _detectedFridgeItems.map((item) {
                return Chip(
                  backgroundColor: const Color(0xFFE8F5E9),
                  side: const BorderSide(color: Color(0xFF66BB6A)),
                  avatar: const Icon(
                    Icons.check_circle,
                    size: 16,
                    color: Color(0xFF2E7D32),
                  ),
                  label: Text(
                    item,
                    style: const TextStyle(
                      color: Color(0xFF1B5E20),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onDeleted: () {
                    setState(() => _detectedFridgeItems.remove(item));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addItemCtrl,
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) {
                        setState(() {
                          _detectedFridgeItems.add(v.trim());
                          _addItemCtrl.clear();
                        });
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Weitere Zutat im Kühlschrank ergänzen',
                      hintText: 'z. B. Lauch, Speck, Zucchetti...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () {
                    final v = _addItemCtrl.text.trim();
                    if (v.isNotEmpty) {
                      setState(() {
                        _detectedFridgeItems.add(v);
                        _addItemCtrl.clear();
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const Divider(height: 28),

            // 2. Criteria selection
            const Text(
              '2. Kriterien nach Wunsch wählen',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 12),

            // Maximale Zeit
            const Text(
              'Maximale Zeit:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _timeOptions.map((mins) {
                return ChoiceChip(
                  label: Text('$mins Min.'),
                  selected: _maxMinutes == mins,
                  onSelected: (_) => setState(() => _maxMinutes = mins),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Portionen
            const Text(
              'Portionen:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _portionOptions.map((p) {
                return ChoiceChip(
                  label: Text('$p ${p == 1 ? 'Person' : 'Personen'}'),
                  selected: _servings == p,
                  onSelected: (_) => setState(() => _servings = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Ernährungsweise
            const Text(
              'Ernährungsweise:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _dietOptions.map((diet) {
                return ChoiceChip(
                  label: Text(diet),
                  selected: _dietStyle == diet,
                  onSelected: (_) => setState(() => _dietStyle = diet),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Zusatzwünsche
            TextField(
              controller: _customWishesCtrl,
              decoration: const InputDecoration(
                labelText: 'Zusatzwünsche (optional)',
                hintText:
                    'z. B. „Gerne mit Pasta“, „Keine Zwiebeln“, „Nicht zu scharf“',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),

            // Green Magic Button: "✨ Rezept aus Kühlschrankfoto zaubern"
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _isGenerating ? null : _generateRecipe,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),
                label: const Text(
                  '✨ Rezept aus Kühlschrankfoto zaubern',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneratedRecipeCard(RezeptSchatzController c) {
    final res = _aiResult;
    if (res == null) return const SizedBox.shrink();
    final rec = res.generatedRecipe;

    return Card(
      elevation: 1.5,
      color: const Color(0xFFF9FBF7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF4CAF50), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '✨ KI-Kreation (${res.modelUsed})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '⏱️ ${rec.totalMinutes} Min. • 👥 ${rec.servings} Port.',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              rec.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              rec.description,
              style: const TextStyle(fontSize: 14.5, color: Colors.black87),
            ),
            const SizedBox(height: 14),

            // Detected Ingredients Green Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: res.detectedIngredients.map((ing) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8E6C9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '✓ $ing',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Realistic Nutrition per Serving
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Wrap(
                spacing: 20,
                runSpacing: 8,
                children: [
                  const Text(
                    'Berechnete Nährwerte / Portion:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('🔥 ${rec.nutrition.calories} kcal'),
                  Text('🌾 ${rec.nutrition.carbs} g KH'),
                  Text('💧 ${rec.nutrition.fat} g Fett'),
                  Text('💪 ${rec.nutrition.protein} g Eiweiss'),
                ],
              ),
            ),
            const Divider(height: 24),

            const Text(
              'Zutaten:',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ...rec.ingredients.map(
              (ing) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Text(
                  '• ${ing.quantityLabel} ${ing.name}',
                  style: const TextStyle(fontSize: 14.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Zubereitungsschritte:',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ...List.generate(rec.steps.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${i + 1}. ${rec.steps[i]}',
                  style: const TextStyle(fontSize: 14.5, height: 1.4),
                ),
              );
            }),
            const SizedBox(height: 18),

            // Save or Open in Editor Actions (Section 5, Weg 4)
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  onPressed: () {
                    c.saveRecipe(rec);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'KI-Rezept „${rec.title}“ in Rezeptschatz gespeichert!',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Rezept in Rezeptschatz speichern'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    c.openRecipeEditor(existingOrDraft: rec);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Im Rezept-Editor bearbeiten'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

