import 'dart:math';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/recipe_models.dart';
import '../state/app_state.dart';
import '../widgets/database_sync_dialog.dart';
import '../widgets/recipe_visual_banner.dart';

class RecipesOverviewScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const RecipesOverviewScreen({
    super.key,
    required this.controller,
  });

  @override
  State<RecipesOverviewScreen> createState() => _RecipesOverviewScreenState();
}

class _RecipesOverviewScreenState extends State<RecipesOverviewScreen> {
  late final TextEditingController _searchController;
  final ScrollController _categoriesScrollCtrl = ScrollController();
  final ScrollController _tagsScrollCtrl = ScrollController();
  bool _categoriesExpanded = false;
  bool _tagsExpanded = true;

  void _scrollHorizontal(ScrollController ctrl, double delta) {
    if (!ctrl.hasClients) return;
    final target = (ctrl.offset + delta)
        .clamp(0.0, ctrl.position.maxScrollExtent);
    ctrl.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  void _showSurpriseMeDialog(BuildContext context, RezeptSchatzController c) {
    final pool =
        c.filteredRecipes.isNotEmpty ? c.filteredRecipes : c.allRecipes;
    if (pool.isEmpty) return;
    final rng = Random();
    Recipe picked = pool[rng.nextInt(pool.length)];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Text('🎲 '),
                Expanded(
                  child: Text(
                    'Was koche ich heute?',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RecipeVisualBanner(
                    recipe: picked,
                    height: 140,
                    authToken: c.apiToken,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    picked.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    picked.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '⏱️ ${picked.totalMinutes} Min. • 🔥 ${picked.nutrition.calories} kcal • 👥 ${picked.servings} Port.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: pool.length > 1
                    ? () {
                        setDialogState(() {
                          Recipe next = picked;
                          for (var i = 0; i < 6 && next.id == picked.id; i++) {
                            next = pool[rng.nextInt(pool.length)];
                          }
                          picked = next;
                        });
                      }
                    : null,
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Andere Idee'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  c.openRecipeDetail(picked.id);
                },
                icon: const Icon(Icons.restaurant_menu),
                label: const Text('Jetzt kochen!'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void didUpdateWidget(covariant RecipesOverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.controller.searchQuery) {
      _searchController.text = widget.controller.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _categoriesScrollCtrl.dispose();
    _tagsScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final recipes = c.filteredRecipes;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isCompactPhone = width < 600;
        final cardHeight = c.kidAndKitchenMode ? 425.0 : 385.0;

        final pad = isCompactPhone ? 12.0 : 20.0;

        return RefreshIndicator(
          color: const Color(0xFF2E7D32),
          onRefresh: () => triggerDatabaseSyncWithFeedback(context, c),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, pad, pad, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
        // Automatic App Update Banner
        if (c.availableUpdate != null && !c.updateBannerDismissed)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade400),
            ),
            child: Row(
              children: [
                Icon(Icons.system_update, color: Colors.amber.shade900),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Neue App-Version v${c.availableUpdate!.latestVersion} verfügbar!',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.amber.shade900,
                        ),
                      ),
                      if (c.availableUpdate!.releaseNotes.isNotEmpty)
                        Text(
                          c.availableUpdate!.releaseNotes,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final uri = Uri.tryParse(c.availableUpdate!.downloadUrl);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Laden'),
                ),
                IconButton(
                  tooltip: 'Schliessen',
                  onPressed: c.dismissUpdateBanner,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),

        // Hero & Quick Actions Row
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
                  'Ihre Rezeptsammlung',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1B5E20),
                      ),
                ),
                Text(
                  c.lastSyncedAt != null
                      ? '${recipes.length} von ${c.allRecipes.length} Rezepten angezeigt • Zuletzt synchronisiert: ${c.lastSyncedAt!.hour.toString().padLeft(2, '0')}:${c.lastSyncedAt!.minute.toString().padLeft(2, '0')} Uhr (${c.lastSyncedCount} aus DB)'
                      : '${recipes.length} von ${c.allRecipes.length} Rezepten angezeigt • Echtzeit-Suche über Titel, Zutaten & Notizen',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE8F5E9),
                    foregroundColor: const Color(0xFF1B5E20),
                  ),
                  onPressed: c.isSyncing
                      ? null
                      : () => triggerDatabaseSyncWithFeedback(context, c),
                  onLongPress: () => showDatabaseSyncDialog(context, c),
                  icon: c.isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF1B5E20),
                          ),
                        )
                      : const Icon(Icons.sync, size: 18),
                  label: Text(
                    c.isSyncing
                        ? 'Synchronisiere...'
                        : 'Datenbank aktualisieren',
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  onPressed: () => c.openRecipeEditor(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('+ Neues Rezept'),
                ),
                OutlinedButton.icon(
                  onPressed: () => c.navigateTo(AppSection.scanRecipe),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('📷 Kochbuch-Scan'),
                ),
                OutlinedButton.icon(
                  onPressed: () => c.navigateTo(AppSection.aiFridge),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('🤖 Kühlschrank-KI'),
                ),
                FilledButton.tonalIcon(
                  onPressed: c.allRecipes.isEmpty
                      ? null
                      : () => _showSurpriseMeDialog(context, c),
                  icon: const Icon(Icons.casino_outlined, size: 18),
                  label: const Text('🎲 Überrasch mich!'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Filter Card: Search Field + Favorites (⭐) + Sorting
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.green.shade200),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar + Favorites Toggle + Sort Dropdown
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: width > 720 ? 380 : double.infinity,
                      child: TextField(
                        controller: _searchController,
                        onChanged: c.setSearchQuery,
                        decoration: InputDecoration(
                          hintText:
                              'Echtzeit-Suche (z. B. „Hackfleisch“, „Risotto“, „Zitronen“)...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Color(0xFF2E7D32),
                          ),
                          suffixIcon: c.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    c.setSearchQuery('');
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF9FBF7),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    // Favorites Filter (⭐)
                    FilterChip(
                      selected: c.favoritesOnly,
                      selectedColor: Colors.amber.shade100,
                      checkmarkColor: Colors.amber.shade900,
                      avatar: const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 20,
                      ),
                      label: const Text(
                        'Favoriten (⭐)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      onSelected: (_) => c.toggleFavoritesOnly(),
                    ),
                    // Sort Dropdown
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sort,
                          size: 18,
                          color: Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Sortierung:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<RecipeSortOption>(
                          value: c.sortOption,
                          underline: const SizedBox.shrink(),
                          borderRadius: BorderRadius.circular(10),
                          items: RecipeSortOption.values
                              .map(
                                (opt) => DropdownMenuItem(
                                  value: opt,
                                  child: Text(opt.label),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) c.setSortOption(val);
                          },
                        ),
                      ],
                    ),
                    if (c.searchQuery.isNotEmpty ||
                        c.selectedCategoryId != null ||
                        c.selectedTag != null ||
                        c.favoritesOnly)
                      TextButton.icon(
                        onPressed: () {
                          _searchController.clear();
                          c.resetAllFilters();
                        },
                        icon: const Icon(Icons.filter_alt_off, size: 18),
                        label: const Text('Filter zurücksetzen'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Collapsible Category Filter (Fleisch, Geflügel, Fisch, Teigwaren, Gemüse, Käse, etc.)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(
                    () => _categoriesExpanded = !_categoriesExpanded,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          _categoriesExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          size: 20,
                          color: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Kategorien (${c.categories.length})'
                            '${c.selectedCategoryId != null && !_categoriesExpanded ? ' • Aktiv: ${c.getCategoryById(c.selectedCategoryId!)?.name ?? ''}' : ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B5E20),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          _categoriesExpanded ? 'Zuklappen' : 'Aufklappen',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF2E7D32),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_categoriesExpanded) ...[
                  const SizedBox(height: 8),
                  if (c.categories.length > 8)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.swipe,
                            size: 14,
                            color: Color(0xFF2E7D32),
                          ),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text(
                              'Nach rechts wischen für weitere Kategorien',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.black54,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Nach links scrollen',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            onPressed: () =>
                                _scrollHorizontal(_categoriesScrollCtrl, -220),
                            icon: const Icon(
                              Icons.chevron_left,
                              size: 20,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Nach rechts scrollen',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            onPressed: () =>
                                _scrollHorizontal(_categoriesScrollCtrl, 220),
                            icon: const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Scrollbar(
                    controller: _categoriesScrollCtrl,
                    thumbVisibility: c.categories.length > 8,
                    interactive: true,
                    child: SingleChildScrollView(
                      controller: _categoriesScrollCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var start = 0;
                            start < c.categories.length;
                            start += 8)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: c.categories
                                  .skip(start)
                                  .take(8)
                                  .map((cat) {
                                final selected = c.selectedCategoryId == cat.id;
                                final catCount = c.allRecipes
                                    .where((r) => r.categoryIds.contains(cat.id))
                                    .length;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () => c.selectCategoryFilter(cat.id),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? cat.color
                                            : cat.color.withValues(alpha: 0.11),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: selected
                                              ? cat.color
                                              : cat.color
                                                  .withValues(alpha: 0.35),
                                          width: selected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            cat.emoji,
                                            style:
                                                const TextStyle(fontSize: 13),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            '${cat.name} ($catCount)',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: selected
                                                  ? Colors.white
                                                  : cat.color,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),

                // Collapsible Tag Filter Chips with Recipe Count per Tag
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _tagsExpanded = !_tagsExpanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          _tagsExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          size: 20,
                          color: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Schlagwörter / Tags (${c.tags.toSet().length})'
                            '${c.selectedTag != null && !_tagsExpanded ? ' • Aktiv: ${c.selectedTag}' : ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B5E20),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          _tagsExpanded ? 'Zuklappen' : 'Aufklappen',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF2E7D32),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_tagsExpanded) ...[
                  const SizedBox(height: 6),
                  Builder(
                    builder: (context) {
                      final uniqueTags = c.tags.toSet().toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (uniqueTags.length > 5)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.swipe,
                                    size: 14,
                                    color: Color(0xFF2E7D32),
                                  ),
                                  const SizedBox(width: 5),
                                  const Expanded(
                                    child: Text(
                                      'Nach rechts wischen für weitere Schlagwörter',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.black54,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Nach links scrollen',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    onPressed: () =>
                                        _scrollHorizontal(_tagsScrollCtrl, -220),
                                    icon: const Icon(
                                      Icons.chevron_left,
                                      size: 20,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Nach rechts scrollen',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    onPressed: () =>
                                        _scrollHorizontal(_tagsScrollCtrl, 220),
                                    icon: const Icon(
                                      Icons.chevron_right,
                                      size: 20,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Scrollbar(
                            controller: _tagsScrollCtrl,
                            thumbVisibility: uniqueTags.length > 5,
                            interactive: true,
                            child: SingleChildScrollView(
                              controller: _tagsScrollCtrl,
                              scrollDirection: Axis.horizontal,
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var start = 0;
                                    start < uniqueTags.length;
                                    start += 5)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: uniqueTags
                                          .skip(start)
                                          .take(5)
                                          .map((tag) {
                                        final selected = c.selectedTag == tag;
                                        final tagCount = c.allRecipes
                                            .where(
                                              (r) => r.tags.any(
                                                (t) =>
                                                    t.toLowerCase() ==
                                                    tag.toLowerCase(),
                                              ),
                                            )
                                            .length;
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: ChoiceChip(
                                            label: Text(
                                              '$tag ($tagCount)',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: selected
                                                    ? Colors.white
                                                    : const Color(0xFF1B5E20),
                                                fontWeight: selected
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                            selected: selected,
                                            selectedColor:
                                                const Color(0xFF2E7D32),
                                            backgroundColor:
                                                const Color(0xFFE8F5E9),
                                            visualDensity:
                                                VisualDensity.compact,
                                            onSelected: (_) =>
                                                c.selectTagFilter(tag),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                              ],
                            ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
                    ],
                  ),
                ),
              ),

              // Recipes Grid
              if (recipes.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  sliver: SliverToBoxAdapter(
                    child: Card(
                      elevation: 0,
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(36),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 54,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Keine passenden Rezepte gefunden',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Passen Sie Ihre Suchbegriffe an oder erfassen Sie ein neues Rezept.',
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () {
                                _searchController.clear();
                                c.resetAllFilters();
                              },
                              icon: const Icon(Icons.refresh),
                              label: const Text('Alle Rezepte anzeigen'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: isCompactPhone ? 580 : 440,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: cardHeight,
                    ),
                    itemCount: recipes.length,
                    itemBuilder: (context, index) {
                      final recipe = recipes[index];
                      return _RecipeCard(
                        recipe: recipe,
                        controller: c,
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final RezeptSchatzController controller;

  const _RecipeCard({
    required this.recipe,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final cats = recipe.categoryIds
        .map(controller.getCategoryById)
        .whereType<RecipeCategory>()
        .toList();

    return Card(
      elevation: 1.5,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: () => controller.openRecipeDetail(recipe.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visual Banner with Favorite Star & Total Time
            RecipeVisualBanner(
              recipe: recipe,
              height: 145,
              authToken: controller.apiToken,
              overlayChild: Stack(
                children: [
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${recipe.totalMinutes} Min.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton(
                      tooltip: 'Favorit umschalten',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                      ),
                      onPressed: () => controller.toggleFavorite(recipe.id),
                      icon: Icon(
                        recipe.isFavorite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: recipe.isFavorite ? Colors.amber : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category Pills
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: cats.take(3).map((cat) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cat.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${cat.emoji} ${cat.name}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: cat.color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const Spacer(),
                    const Divider(height: 14),
                    // Nutrition & Servings Footer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_outlined,
                              size: 16,
                              color: Colors.deepOrange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${recipe.nutrition.calories} kcal',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.people_outline,
                              size: 16,
                              color: Color(0xFF2E7D32),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${recipe.servings} Port.',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () {
                            controller.addRecipeIngredientsToShoppingList(
                              recipe,
                              recipe.servings,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${recipe.ingredients.length} Zutaten von „${recipe.title}“ auf die Einkaufsliste gesetzt!',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.add_shopping_cart,
                            size: 16,
                          ),
                          label: const Text(
                            'Einkauf',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
