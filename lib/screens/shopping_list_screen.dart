import 'package:flutter/material.dart';
import '../services/recipe_services.dart';
import '../state/app_state.dart';

class ShoppingListScreen extends StatefulWidget {
  final RezeptSchatzController controller;

  const ShoppingListScreen({
    super.key,
    required this.controller,
  });

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final TextEditingController _quickAddCtrl = TextEditingController();
  bool _groupByAisle = false;

  static String _aisleForItem(String name) {
    final l = name.toLowerCase();
    if ([
      'karott', 'rüebli', 'zwiebel', 'knoblauch', 'tomat', 'salat', 'spinat',
      'lauch', 'kartoffel', 'apfel', 'äpfel', 'zitron', 'beeren', 'gemüse',
      'peperoni', 'zucchetti', 'zucchini', 'pilz', 'champignon', 'kräuter',
      'schnittlauch', 'petersilie', 'basilikum', 'sellerie', 'broccoli', 'kohl',
    ].any(l.contains)) {
      return '🥦 Gemüse & Früchte';
    }
    if ([
      'milch', 'butter', 'rahm', 'käse', 'gruyère', 'gruyere', 'parmesan',
      'mozzarella', 'feta', 'eier', 'ei', 'joghurt', 'quark', 'frischkäse',
      'appenzeller', 'sbrinz', 'emmental',
    ].any(l.contains)) {
      return '🧀 Milch, Käse & Eier';
    }
    if ([
      'fleisch', 'poulet', 'huhn', 'kalb', 'rind', 'schwein', 'speck',
      'schinken', 'wurst', 'lachs', 'fisch', 'zander', 'forelle', 'crevette',
      'salami', 'brät',
    ].any(l.contains)) {
      return '🥩 Fleisch & Fisch';
    }
    if ([
      'mehl', 'zucker', 'salz', 'pfeffer', 'öl', 'reis', 'risotto', 'pasta',
      'spaghetti', 'hörnli', 'teigwaren', 'teig', 'brot', 'zopf', 'bouillon',
      'wein', 'tomatenmark', 'senf', 'hefe', 'maizena', 'mandel', 'zimt',
    ].any(l.contains)) {
      return '🍝 Vorrat, Backen & Gewürze';
    }
    return '🛒 Sonstiges';
  }

  @override
  void dispose() {
    _quickAddCtrl.dispose();
    super.dispose();
  }

  void _addCustomItem([String? preset]) {
    final text = (preset ?? _quickAddCtrl.text).trim();
    if (text.isEmpty) return;

    final parsed = RecipeServices.parseIngredientLine(text);
    widget.controller.addOrMergeShoppingItem(
      name: parsed.name,
      amount: parsed.amount,
      unit: parsed.unit,
    );
    if (preset == null) {
      _quickAddCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final items = c.shoppingList;
    final checkedCount = items.where((i) => i.isChecked).length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Header & Bulk Actions ("Erledigte entfernen", "Liste leeren")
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
                  'Einkaufsliste (/shopping-list)',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1B5E20),
                      ),
                ),
                Text(
                  '${c.openShoppingCount} offen • $checkedCount erledigt (abgehakte Artikel rücken automatisch nach unten)',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilterChip(
                  selected: _groupByAisle,
                  selectedColor: const Color(0xFFE8F5E9),
                  avatar: const Icon(
                    Icons.storefront_outlined,
                    size: 18,
                    color: Color(0xFF2E7D32),
                  ),
                  label: const Text('Nach Abteilung'),
                  onSelected: (v) => setState(() => _groupByAisle = v),
                ),
                OutlinedButton.icon(
                  onPressed: checkedCount > 0
                      ? () {
                          c.clearCheckedShoppingItems();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Alle erledigten Artikel entfernt.'),
                            ),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                  label: Text('Erledigte entfernen ($checkedCount)'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                  onPressed: items.isNotEmpty
                      ? () => _confirmClearAll(context, c)
                      : null,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: const Text('Liste leeren'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick Add Bar for spontaneous items (Milch, Butter, Mineralwasser...)
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Colors.green.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _quickAddCtrl,
                        onSubmitted: (_) => _addCustomItem(),
                        decoration: const InputDecoration(
                          labelText:
                              'Eigene Artikel hinzufügen (z. B. „1 l Milch“, „250 g Butter“, „Mineralwasser“)',
                          prefixIcon: Icon(
                            Icons.add_shopping_cart,
                            color: Color(0xFF2E7D32),
                          ),
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                      ),
                      onPressed: _addCustomItem,
                      icon: const Icon(Icons.add),
                      label: const Text('Hinzufügen'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Schnellwahl:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    ...[
                      '1 l Milch',
                      '250 g Butter',
                      '6 Stk Eier',
                      'Mineralwasser',
                      'Ruchbrot',
                      'Kaffeerahm',
                    ].map(
                      (quick) => ActionChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.add, size: 14),
                        label: Text(quick, style: const TextStyle(fontSize: 12)),
                        onPressed: () => _addCustomItem(quick),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Shopping List Items
        if (items.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: 56,
                    color: Colors.green.shade300,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ihre Einkaufsliste ist aktuell leer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Fügen Sie oben eigene Artikel hinzu oder übernehmen Sie Zutaten mit 1 Klick aus einem Rezept oder dem Menüplaner.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else if (_groupByAisle)
          ...() {
            final unchecked = items.where((i) => !i.isChecked).toList();
            final checked = items.where((i) => i.isChecked).toList();
            final grouped = <String, List<dynamic>>{};
            for (final item in unchecked) {
              final aisle = _aisleForItem(item.name);
              grouped.putIfAbsent(aisle, () => []).add(item);
            }
            if (checked.isNotEmpty) {
              grouped['✅ Erledigt'] = checked;
            }
            return grouped.entries.map(
              (entry) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        '${entry.key} (${entry.value.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ...entry.value.map((item) {
                      return ListTile(
                        dense: true,
                        leading: Checkbox(
                          value: item.isChecked,
                          activeColor: const Color(0xFF2E7D32),
                          onChanged: (_) => c.toggleShoppingItem(item.id),
                        ),
                        onTap: () => c.toggleShoppingItem(item.id),
                        title: Text(
                          item.displayLabel,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: item.isChecked
                                ? FontWeight.normal
                                : FontWeight.w700,
                            color:
                                item.isChecked ? Colors.grey : Colors.black87,
                            decoration: item.isChecked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        subtitle: item.fromRecipe != null
                            ? Text(
                                'Für Rezept: ${item.fromRecipe}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: item.isChecked
                                      ? Colors.grey
                                      : const Color(0xFF2E7D32),
                                ),
                              )
                            : null,
                        trailing: IconButton(
                          tooltip: 'Eintrag entfernen',
                          onPressed: () => c.removeShoppingItem(item.id),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          }()
        else
          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  leading: Checkbox(
                    value: item.isChecked,
                    activeColor: const Color(0xFF2E7D32),
                    onChanged: (_) => c.toggleShoppingItem(item.id),
                  ),
                  onTap: () => c.toggleShoppingItem(item.id),
                  title: Text(
                    item.displayLabel,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                          item.isChecked ? FontWeight.normal : FontWeight.w700,
                      color: item.isChecked ? Colors.grey : Colors.black87,
                      decoration:
                          item.isChecked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: item.fromRecipe != null
                      ? Text(
                          'Für Rezept: ${item.fromRecipe}',
                          style: TextStyle(
                            fontSize: 12,
                            color: item.isChecked
                                ? Colors.grey
                                : const Color(0xFF2E7D32),
                          ),
                        )
                      : null,
                  trailing: IconButton(
                    tooltip: 'Eintrag entfernen',
                    onPressed: () => c.removeShoppingItem(item.id),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _confirmClearAll(BuildContext context, RezeptSchatzController c) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Einkaufsliste komplett leeren?'),
        content: const Text(
          'Möchten Sie die gesamte Einkaufsliste zurücksetzen?',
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
              c.clearAllShoppingItems();
            },
            child: const Text('Liste leeren'),
          ),
        ],
      ),
    );
  }
}

