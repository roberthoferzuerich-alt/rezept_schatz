import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/recipe_models.dart';
import '../services/database_sync_service.dart';
import '../services/recipe_services.dart';
import '../state/app_state.dart';

class CookbookScanScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const CookbookScanScreen({
    super.key,
    required this.controller,
  });

  @override
  State<CookbookScanScreen> createState() => _CookbookScanScreenState();
}

class _CookbookScanScreenState extends State<CookbookScanScreen> {
  late final TextEditingController _rawOcrCtrl;
  late final TextEditingController _titlePreviewCtrl;
  ParsedOcrRecipe? _parsed;
  String _selectedSampleKey = 'Grossmutters Sonntags-Butterzopf';
  bool _isScanning = false;
  Uint8List? _capturedImageBytes;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final samples = RecipeServices.sampleCookbookScans();
    _rawOcrCtrl = TextEditingController(text: samples[_selectedSampleKey]);
    _titlePreviewCtrl = TextEditingController();
    _runOcrParser();
  }

  @override
  void dispose() {
    _rawOcrCtrl.dispose();
    _titlePreviewCtrl.dispose();
    super.dispose();
  }

  void _runOcrParser() {
    final result = RecipeServices.parseRecipeFromRawText(_rawOcrCtrl.text);
    setState(() {
      _parsed = result;
      _titlePreviewCtrl.text = result.title;
    });
  }

  Future<void> _capturePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedImageBytes = bytes;
        _isScanning = true;
      });

      final apiKey = widget.controller.geminiApiKey.trim();
      String? extractedText;
      if (apiKey.isNotEmpty) {
        extractedText = await DatabaseSyncService.analyzeImageWithGemini(
          apiKey: apiKey,
          model: widget.controller.geminiModel,
          imageBytes: bytes,
          mimeType: 'image/jpeg',
          prompt:
              'Lies dieses Kochbuch-Foto als OCR aus. Gib nur das Rezept in diesem Format zurück:\n'
              '<Titel>\nFür <N> Portionen\n\nZutaten:\n<Menge Einheit Zutat>\n\nZubereitung:\n1. <Schritt>',
        );
      }

      if (!mounted) return;
      if (extractedText != null && extractedText.trim().isNotEmpty) {
        _rawOcrCtrl.text = extractedText.trim();
        _runOcrParser();
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF2E7D32),
            content: Text(
              'Foto per Gemini-OCR ausgelesen: Titel, Zutaten & Schritte extrahiert!',
            ),
          ),
        );
      } else {
        _runOcrParser();
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiKey.isEmpty
                  ? 'Foto aufgenommen! Für automatische Foto-Texterkennung bitte unter Administration einen Gemini API-Key hinterlegen.'
                  : 'Foto aufgenommen – OCR-Antwort leer. Text kann unten manuell angepasst werden.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kamera/Galerie auf diesem Gerät nicht verfügbar – bitte Vorlage oder Textfeld nutzen.',
          ),
        ),
      );
    }
  }

  void _saveScannedRecipe({bool openInEditor = false}) {
    final p = _parsed;
    if (p == null) return;
    final title = _titlePreviewCtrl.text.trim().isEmpty
        ? p.title
        : _titlePreviewCtrl.text.trim();

    final categoryIds = RecipeServices.detectCategoryIds(
      title: title,
      description: p.description,
      ingredients: p.ingredients,
      availableCategories: widget.controller.categories,
    );

    final newRecipe = Recipe(
      id: 'rec-ocr-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: p.description,
      visualTheme: categoryIds.contains('backen')
          ? 'backen'
          : categoryIds.contains('suppe')
              ? 'suppe'
              : 'geschnetzeltes',
      prepMinutes: p.prepMinutes,
      cookMinutes: p.cookMinutes,
      servings: p.servings,
      nutrition: p.nutrition,
      ingredients: p.ingredients,
      steps: p.steps,
      categoryIds: categoryIds,
      tags: const ['#Klassiker', '#Schweizer Küche'],
      notes: 'Digitalisiert per 📷 Kochbuch-Scan (Tesseract OCR).',
      createdAt: DateTime.now(),
    );

    if (openInEditor) {
      widget.controller.openRecipeEditor(existingOrDraft: newRecipe);
    } else {
      widget.controller.saveRecipe(newRecipe);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gescanntes Rezept „$title“ gespeichert!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final samples = RecipeServices.sampleCookbookScans();
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Header Card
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
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.document_scanner_outlined,
                        size: 30,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weg 3: 📷 Kochbuch-Scan (OCR) (/recipes/scan)',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1B5E20),
                                ),
                          ),
                          const Text(
                            'Für Rezepte aus gedruckten Büchern, Magazinen oder handgeschriebenen Zetteln • Lokale Tesseract OCR + intelligenter Textparser',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: _isScanning
                          ? null
                          : () => _capturePhoto(ImageSource.camera),
                      icon: _isScanning
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.camera_alt),
                      label: const Text('Foto aufnehmen'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isScanning
                          ? null
                          : () => _capturePhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Bild aus Galerie'),
                    ),
                    const Text(
                      'Oder Kochbuch-Vorlage laden:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    ...samples.keys.map((key) {
                      final active = _selectedSampleKey == key;
                      return ChoiceChip(
                        label: Text(key),
                        selected: active,
                        onSelected: (_) {
                          setState(() {
                            _selectedSampleKey = key;
                            _rawOcrCtrl.text = samples[key]!;
                          });
                          _runOcrParser();
                        },
                      );
                    }),
                  ],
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
              Expanded(child: _buildRawOcrCard()),
              const SizedBox(width: 20),
              Expanded(child: _buildParsedPreviewCard()),
            ],
          )
        else ...[
          _buildRawOcrCard(),
          const SizedBox(height: 20),
          _buildParsedPreviewCard(),
        ],
      ],
    );
  }

  Widget _buildRawOcrCard() {
    return Card(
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
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '1. Erkannter OCR-Rohtext (editierbar)',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                TextButton.icon(
                  onPressed: _runOcrParser,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Neu analysieren'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Sie können Tippfehler direkt hier korrigieren – der Textparser trennt Mengen, Einheiten und Schritte automatisch:',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            if (_capturedImageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  _capturedImageBytes!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _rawOcrCtrl,
              maxLines: 16,
              onChanged: (_) => _runOcrParser(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Color(0xFFFDFDFD),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParsedPreviewCard() {
    final p = _parsed;
    if (p == null) return const SizedBox.shrink();

    final autoCats = RecipeServices.detectCategoryIds(
      title: _titlePreviewCtrl.text,
      description: p.description,
      ingredients: p.ingredients,
      availableCategories: widget.controller.categories,
    );

    return Card(
      elevation: 1,
      color: const Color(0xFFF9FBF7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF66BB6A), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '2. Strukturierte Rezept-Vorschau',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titlePreviewCtrl,
              decoration: const InputDecoration(
                labelText: 'Extrahierter Rezepttitel',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  avatar: const Icon(Icons.people, size: 16),
                  label: Text('${p.servings} Portionen'),
                ),
                ...autoCats.map((id) {
                  final cat = widget.controller.getCategoryById(id);
                  return Chip(
                    label: Text(
                      cat != null ? '${cat.emoji} ${cat.name}' : id,
                    ),
                  );
                }),
              ],
            ),
            const Divider(height: 20),
            Text(
              'Erkannte Zutaten (${p.ingredients.length}) – Menge / Einheit / Name getrennt:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...p.ingredients.map((ing) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 90,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ing.quantityLabel.isEmpty ? 'n. B.' : ing.quantityLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ing.name,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 22),
            Text(
              'Erkannte Zubereitungsschritte (${p.steps.length}):',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...List.generate(p.steps.length, (idx) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${idx + 1}. ${p.steps[idx]}',
                  style: const TextStyle(fontSize: 13.5, height: 1.35),
                ),
              );
            }),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: () => _saveScannedRecipe(openInEditor: false),
                  icon: const Icon(Icons.save),
                  label: const Text('Rezept speichern'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _saveScannedRecipe(openInEditor: true),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Im Rezept-Editor anpassen'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

