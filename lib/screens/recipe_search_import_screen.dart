import 'package:flutter/material.dart';
import '../models/recipe_models.dart';
import '../services/recipe_services.dart';
import '../state/app_state.dart';
import '../widgets/recipe_visual_banner.dart';

class RecipeSearchImportScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const RecipeSearchImportScreen({
    super.key,
    required this.controller,
  });

  @override
  State<RecipeSearchImportScreen> createState() =>
      _RecipeSearchImportScreenState();
}

class _RecipeSearchImportScreenState extends State<RecipeSearchImportScreen> {
  static const List<String> _languages = [
    'Deutsch',
    'Französisch',
    'Italienisch',
    'Englisch',
  ];

  static const List<String> _portals = [
    'Alle kompatiblen Webseiten',
    'Eigener Rezeptschatz',
    'Chefkoch.de',
    'Betty Bossi',
    'Swissmilk',
    'Migusto',
    'Fooby',
    'GuteKüche.ch',
    'Leckerschmecker',
  ];

  final TextEditingController _queryOrUrlCtrl = TextEditingController();
  String _selectedLanguage = 'Deutsch';
  String _selectedPortal = 'Alle kompatiblen Webseiten';

  List<Recipe> _localResults = [];
  List<Recipe> _webResults = [];
  Recipe? _importPreview;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _executeSearch();
  }

  @override
  void dispose() {
    _queryOrUrlCtrl.dispose();
    super.dispose();
  }

  void _executeSearch() {
    final input = _queryOrUrlCtrl.text.trim();
    final isUrl = input.startsWith('http://') ||
        input.startsWith('https://') ||
        input.startsWith('www.') ||
        input.startsWith('{');

    if (isUrl) {
      final parsed = RecipeServices.parseRecipeFromUrlOrJsonLd(
        urlOrInput: input,
        availableCategories: widget.controller.categories,
      );
      setState(() {
        _importPreview = parsed;
        _hasSearched = true;
      });
      return;
    }

    final localMatches = widget.controller.allRecipes.where((r) {
      if (input.isEmpty) return true;
      return RecipeServices.recipeMatchesQuery(r, input);
    }).toList();

    final webMatches = _selectedPortal == 'Eigener Rezeptschatz'
        ? <Recipe>[]
        : RecipeServices.searchWebCatalog(
            query: input,
            portal: _selectedPortal,
            language: _selectedLanguage,
          );

    setState(() {
      _importPreview = null;
      _localResults = localMatches;
      _webResults = webMatches;
      _hasSearched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // COOKmate-styled Header & Search Box (Section 3 & 5)
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF66BB6A), width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF2E7D32),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.public,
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
                            'Weg 2: Neues Rezept suchen & Web-Import (/recipes/search)',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1B5E20),
                                ),
                          ),
                          const Text(
                            'Universelle Rezeptsuche im COOKmate-Design: Eigener Rezeptschatz, Schweizer Kochportale & direkter URL-Import (Schema.org / JSON-LD)',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Search or URL Input Field
                TextField(
                  controller: _queryOrUrlCtrl,
                  onSubmitted: (_) => _executeSearch(),
                  decoration: InputDecoration(
                    labelText: 'Suche oder URL-Eingabe',
                    hintText:
                        'z. B. „Zürcher Geschnetzeltes“, „Gratin“ oder https://www.bettybossi.ch/de/Rezept/...',
                    prefixIcon: const Icon(
                      Icons.travel_explore,
                      color: Color(0xFF2E7D32),
                    ),
                    suffixIcon: _queryOrUrlCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _queryOrUrlCtrl.clear();
                              _executeSearch();
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF4CAF50),
                        width: 1.8,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF1B5E20),
                        width: 2.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Dropdown Filters with green accent border + Salmon "Suchen" button
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Language Dropdown
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedLanguage,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Sprache',
                          isDense: true,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFF4CAF50),
                              width: 1.6,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: _languages
                            .map(
                              (lang) => DropdownMenuItem(
                                value: lang,
                                child: Text(
                                  lang,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedLanguage = val);
                          }
                        },
                      ),
                    ),

                    // Portal Dropdown
                    SizedBox(
                      width: 290,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedPortal,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Seite / Kochportal',
                          isDense: true,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFF4CAF50),
                              width: 1.6,
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: _portals
                            .map(
                              (portal) => DropdownMenuItem(
                                value: portal,
                                child: Text(
                                  portal,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedPortal = val);
                            _executeSearch();
                          }
                        },
                      ),
                    ),

                    // Salmon-colored "Suchen" Button (COOKmate signature style)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7043),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _executeSearch,
                      icon: const Icon(Icons.search),
                      label: const Text(
                        'Suchen',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),

                    // Demo URL quick test button
                    OutlinedButton.icon(
                      onPressed: () {
                        _queryOrUrlCtrl.text =
                            'https://www.bettybossi.ch/de/Rezept/ShowRezept/Berner-Roeschti-mit-Spiegelei';
                        _executeSearch();
                      },
                      icon: const Icon(Icons.link, size: 18),
                      label: const Text('Beispiel-URL testen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Direct Import Preview Card (when a Web Recipe or URL is selected)
        if (_importPreview != null) ...[
          _buildImportPreviewCard(context, _importPreview!, c),
          const SizedBox(height: 20),
        ],

        // Web Search Results Section
        if (_selectedPortal != 'Eigener Rezeptschatz' &&
            _webResults.isNotEmpty) ...[
          Text(
            'Web-Treffer (${_webResults.length}) – 1-Klick-Import mit Schema.org / JSON-LD:',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 10),
          ..._webResults.map((webRec) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.green.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: LayoutBuilder(
                  builder: (context, cardConstraints) {
                    final isNarrowCard = cardConstraints.maxWidth < 620;
                    final detailsCol = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          webRec.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          webRec.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _metaBadge(
                              Icons.schedule,
                              '${webRec.totalMinutes} Min.',
                            ),
                            _metaBadge(
                              Icons.speed,
                              'Schwierigkeit: ${webRec.difficulty}',
                            ),
                            _metaBadge(
                              Icons.star_rounded,
                              'Bewertung: ${webRec.rating} / 5.0',
                            ),
                            _metaBadge(
                              Icons.local_fire_department_outlined,
                              '${webRec.nutrition.calories} kcal',
                            ),
                          ],
                        ),
                      ],
                    );

                    final importBtn = FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                      onPressed: () {
                        setState(() {
                          _importPreview = webRec.copyWith(
                            id: 'rec-import-${DateTime.now().millisecondsSinceEpoch}',
                          );
                        });
                      },
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('📥 In Rezeptschatz importieren'),
                    );

                    if (isNarrowCard) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RecipeVisualBanner(
                            recipe: webRec,
                            height: 110,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          const SizedBox(height: 10),
                          detailsCol,
                          const SizedBox(height: 12),
                          importBtn,
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: RecipeVisualBanner(
                            recipe: webRec,
                            height: 95,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: detailsCol),
                        const SizedBox(width: 12),
                        importBtn,
                      ],
                    );
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
        ],

        // Local Rezeptschatz Search Results
        if (_hasSearched && _localResults.isNotEmpty) ...[
          Text(
            'Treffer in Ihrem persönlichen Rezeptschatz (${_localResults.length}):',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _localResults.map((rec) {
              return ActionChip(
                avatar: const Icon(
                  Icons.menu_book,
                  size: 16,
                  color: Color(0xFF2E7D32),
                ),
                label: Text('${rec.title} (${rec.totalMinutes} Min.)'),
                onPressed: () => c.openRecipeDetail(rec.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],

        // Bookmarks & Swiss Cooking Portals Section
        Card(
          elevation: 0,
          color: const Color(0xFFF9FBF7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.green.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bookmarks_outlined, color: Color(0xFF2E7D32)),
                    SizedBox(width: 8),
                    Text(
                      'Schweizer Kochportale & Lesezeichen (1-Klick-Auswahl)',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: c.bookmarks.map((bm) {
                    return OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          if (_portals.contains(bm.portalName)) {
                            _selectedPortal = bm.portalName;
                          } else {
                            _selectedPortal = 'Alle kompatiblen Webseiten';
                          }
                          _executeSearch();
                        });
                      },
                      icon: const Icon(Icons.public, size: 16),
                      label: Text('${bm.portalName} (${bm.language})'),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImportPreviewCard(
    BuildContext context,
    Recipe preview,
    RezeptSchatzController c,
  ) {
    return Card(
      elevation: 2,
      color: const Color(0xFFF1F8E9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF2E7D32), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified, color: Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Vorschau: Ausgelesenes Rezept (Schema.org / JSON-LD)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _importPreview = null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),
            Text(
              preview.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(preview.description),
            const SizedBox(height: 10),
            Text(
              'Portionen: ${preview.servings} • Gesamtzeit: ${preview.totalMinutes} Min. • Nährwerte: ${preview.nutrition.calories} kcal | ${preview.nutrition.carbs}g KH | ${preview.nutrition.fat}g Fett | ${preview.nutrition.protein}g Eiweiss',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Erkannte Zutaten:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: preview.ingredients
                  .map(
                    (i) => Chip(
                      label: Text('${i.quantityLabel} ${i.name}'.trim()),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: () {
                    c.saveRecipe(preview);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '„${preview.title}“ dauerhaft im Rezeptschatz gespeichert!',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('In Rezeptschatz speichern'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    c.openRecipeEditor(existingOrDraft: preview);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Vor dem Speichern anpassen'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaBadge(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF2E7D32)),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
