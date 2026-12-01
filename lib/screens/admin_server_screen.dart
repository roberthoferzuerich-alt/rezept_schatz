import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/app_state.dart';
import '../widgets/database_sync_dialog.dart';

class AdminServerScreen extends StatefulWidget {
  final RezeptSchatzController controller;
  final bool focusCookmate;

  const AdminServerScreen({
    super.key,
    required this.controller,
    this.focusCookmate = false,
  });

  @override
  State<AdminServerScreen> createState() => _AdminServerScreenState();
}

class _AdminServerScreenState extends State<AdminServerScreen> {
  static const String _sampleCookmateXml = '''
<cookbook>
  <recipe>
    <title>Appenzeller Käsefladen (COOKmate-Backup)</title>
    <description>Würziger Ostschweizer Käsefladen mit Appenzeller Käse, Rahm und gedünsteten Zwiebeln.</description>
    <ingredient>
      <li>300 g Kuchenteig</li>
      <li>250 g Appenzeller Käse (rezent, gerieben)</li>
      <li>2 dl Vollrahm</li>
      <li>2 Stk Eier</li>
      <li>2 Stk Zwiebeln (in Ringen gedünstet)</li>
    </ingredient>
    <recipetext>
      <li>Backofen auf 210 °C vorheizen und ein rundes Wähenblech mit dem Teig auslegen.</li>
      <li>Gedünstete Zwiebelringe und geriebenen Appenzeller Käse auf dem Teig verteilen.</li>
      <li>Eier und Vollrahm mit Pfeffer, Muskat und wenig Kümmel verquirlen, darübergiessen und 28 Minuten goldbraun backen.</li>
    </recipetext>
  </recipe>
</cookbook>
''';

  late final TextEditingController _cookmateInputCtrl;
  late final TextEditingController _prodUrlCtrl;
  late final TextEditingController _devUrlCtrl;
  late final TextEditingController _geminiKeyCtrl;

  // Nutrition CLI parameters
  final TextEditingController _nutrRecipeCtrl =
      TextEditingController(text: 'Risotto');
  final TextEditingController _nutrCalCtrl =
      TextEditingController(text: '480');
  final TextEditingController _nutrCarbsCtrl =
      TextEditingController(text: '65');
  final TextEditingController _nutrFatCtrl =
      TextEditingController(text: '14');
  final TextEditingController _nutrProtCtrl =
      TextEditingController(text: '11');

  @override
  void initState() {
    super.initState();
    _cookmateInputCtrl = TextEditingController(text: _sampleCookmateXml.trim());
    _prodUrlCtrl =
        TextEditingController(text: widget.controller.prodServerUrl);
    _devUrlCtrl = TextEditingController(text: widget.controller.devServerUrl);
    _geminiKeyCtrl =
        TextEditingController(text: widget.controller.geminiApiKey);
  }

  @override
  void dispose() {
    _cookmateInputCtrl.dispose();
    _prodUrlCtrl.dispose();
    _devUrlCtrl.dispose();
    _geminiKeyCtrl.dispose();
    _nutrRecipeCtrl.dispose();
    _nutrCalCtrl.dispose();
    _nutrCarbsCtrl.dispose();
    _nutrFatCtrl.dispose();
    _nutrProtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.focusCookmate
              ? 'COOKmate-Import & Rezeptschatz-Backup'
              : 'Administration, Server-Befehle (Raspberry Pi) & COOKmate-Import',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1B5E20),
              ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Wartungsbefehle für Raspberry Pi 5 (pironman), Google Gemini KI-Status & COOKmate-Datensicherung',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 18),

        // 0. Live Datenbank-Synchronisation (Raspberry Pi MySQL)
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.cloud_sync_outlined,
                            color: Color(0xFF2E7D32),
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rezepte aus Datenbank aktualisieren',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1B5E20),
                              ),
                            ),
                            Text(
                              'Aktiv: ${c.activeServerUrl} (${c.useProdServer ? "Produktion / Raspberry Pi" : "Entwicklung / Laragon"})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (c.lastSyncedAt != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Letzter Sync: ${c.lastSyncedAt!.hour.toString().padLeft(2, '0')}:${c.lastSyncedAt!.minute.toString().padLeft(2, '0')} Uhr',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1B5E20),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Aktualisiert alle Rezepte, Kategorien und Nährwerte direkt aus der MySQL-Datenbank Ihres Raspberry Pi 5 Servers (`rhz.internet-box.ch:8449`).',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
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
                      onPressed: c.isSyncing
                          ? null
                          : () => triggerDatabaseSyncWithFeedback(context, c),
                      icon: c.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        c.isSyncing
                            ? 'Synchronisiere mit Datenbank...'
                            : 'Jetzt Rezepte aus Datenbank laden',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showDatabaseSyncDialog(context, c),
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: const Text('Zugangsdaten / Server anpassen'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Lokaler Offline-Speicher (Gerätespeicher) Card
        Card(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F2FD),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.save_outlined,
                            color: Color(0xFF1565C0),
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lokaler Offline-Speicher (Gerätespeicher)',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1565C0),
                              ),
                            ),
                            Text(
                              'Persistiert Rezepte, Importe und Einstellungen dauerhaft auf dem Gerät',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle, size: 14, color: Color(0xFF2E7D32)),
                          const SizedBox(width: 4),
                          Text(
                            c.isStorageLoaded ? 'Lokal aktiv' : 'Laden...',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B5E20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Speicherpfad: ${c.storagePath.isNotEmpty ? c.storagePath : "Wird beim ersten Zugriff ermittelt"}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Gespeichert: ${c.allRecipes.length} Rezepte • ${c.categories.length} Kategorien • ${c.tags.length} Schlagwörter • ${c.shoppingList.length} Einkaufszettel-Einträge',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                      if (c.lastLocallySavedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Zuletzt auf Datenträger gesichert: ${c.lastLocallySavedAt!.hour.toString().padLeft(2, '0')}:${c.lastLocallySavedAt!.minute.toString().padLeft(2, '0')}:${c.lastLocallySavedAt!.second.toString().padLeft(2, '0')} Uhr',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                      ),
                      onPressed: () async {
                        final ok = await c.persistToLocalStorage();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Erfolgreich ${c.allRecipes.length} Rezepte lokal auf dem Gerät gespeichert!'
                                    : 'Fehler beim lokalen Speichern.',
                              ),
                              backgroundColor: ok ? const Color(0xFF1B5E20) : Colors.red,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.save, size: 18),
                      label: const Text('Jetzt manuell auf Gerät sichern'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await c.reloadFromLocalStorage();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${c.allRecipes.length} Rezepte aus lokalem Speicher neu eingelesen.',
                              ),
                              backgroundColor: const Color(0xFF1B5E20),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Aus lokalem Speicher neu laden'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 1. COOKmate Import & Export Card
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: widget.focusCookmate
                  ? const Color(0xFF2E7D32)
                  : Colors.grey.shade300,
              width: widget.focusCookmate ? 2 : 1,
            ),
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
                        Icon(
                          Icons.import_export,
                          color: Color(0xFF2E7D32),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'COOKmate-Import & Rezeptschatz-Backup (XML / JSON)',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1B5E20),
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        final exported = c.exportRecipesAsCookmateJson();
                        _cookmateInputCtrl.text = exported;
                        Clipboard.setData(ClipboardData(text: exported));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Alle Rezepte als Backup exportiert und in die Zwischenablage kopiert!',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('Sammlung exportieren'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _cookmateInputCtrl,
                  maxLines: 8,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                  decoration: const InputDecoration(
                    labelText:
                        'COOKmate XML-Datei (<cookbook>...</cookbook>) oder JSON-Backup hier einfügen',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                      onPressed: () {
                        final count =
                            c.importCookmateBackup(_cookmateInputCtrl.text);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              count > 0
                                  ? '$count Rezept(e) erfolgreich aus COOKmate-Backup importiert!'
                                  : 'Kein gültiges Rezept im Backup-Text gefunden.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.upload_file),
                      label: const Text('COOKmate-Backup jetzt importieren'),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _cookmateInputCtrl.text = _sampleCookmateXml.trim();
                        });
                      },
                      child: const Text('COOKmate-Beispielvorlage laden'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 2. Raspberry Pi (pironman) Artisan Commands (Section 9)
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
                const Row(
                  children: [
                    Icon(Icons.terminal, color: Color(0xFF1B5E20)),
                    SizedBox(width: 8),
                    Text(
                      'Abschnitt 9: Administration & Server-Befehle (Raspberry Pi „pironman“)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          c.runArtisanCommand('php artisan ai:test'),
                      icon: const Icon(Icons.bolt, size: 18),
                      label: const Text('php artisan ai:test'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => c.runArtisanCommand(
                        'php artisan recipes:assign-ingredient-categories',
                      ),
                      icon: const Icon(Icons.category_outlined, size: 18),
                      label: const Text(
                        'php artisan recipes:assign-ingredient-categories',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => c.runArtisanCommand(
                        'php artisan recipes:assign-tags',
                      ),
                      icon: const Icon(Icons.tag, size: 18),
                      label: const Text(
                        'php artisan recipes:assign-tags',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => c.runArtisanCommand(
                        'php artisan recipe:set-nutrition',
                        targetRecipeTitle: 'Hackfleisch-Pfanne',
                        calories: 520,
                        carbs: 38,
                        fat: 26,
                        protein: 32,
                      ),
                      icon: const Icon(Icons.monitor_heart_outlined, size: 18),
                      label: const Text(
                        'php artisan recipe:set-nutrition (Hackfleisch-Pfanne)',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          c.runArtisanCommand('php artisan optimize:clear'),
                      icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                      label: const Text('php artisan optimize:clear'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => c.runArtisanCommand(
                        'cd /var/www/rezeptschatz && sudo git pull && php artisan optimize:clear && php artisan recipes:assign-tags',
                      ),
                      icon: const Icon(Icons.system_update_alt, size: 18),
                      label: const Text('Git Pull & Server-Update (inkl. Tags)'),
                    ),
                  ],
                ),
                const Divider(height: 26),

                // Targeted Nutrition Command Builder
                const Text(
                  'Nährwerte nachträglich eintragen / gezielt anpassen:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _nutrRecipeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Rezept-Suchbegriff',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    _smallNumField(_nutrCalCtrl, '--calories'),
                    _smallNumField(_nutrCarbsCtrl, '--carbs'),
                    _smallNumField(_nutrFatCtrl, '--fat'),
                    _smallNumField(_nutrProtCtrl, '--protein'),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                      onPressed: () {
                        final recName = _nutrRecipeCtrl.text.trim();
                        final cal = int.tryParse(_nutrCalCtrl.text) ?? 480;
                        final carbs = int.tryParse(_nutrCarbsCtrl.text) ?? 65;
                        final fat = int.tryParse(_nutrFatCtrl.text) ?? 14;
                        final prot = int.tryParse(_nutrProtCtrl.text) ?? 11;
                        final cmd =
                            'php artisan recipe:set-nutrition "$recName" --calories=$cal --carbs=$carbs --fat=$fat --protein=$prot';
                        final msg = c.runArtisanCommand(
                          cmd,
                          targetRecipeTitle: recName,
                          calories: cal,
                          carbs: carbs,
                          fat: fat,
                          protein: prot,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(msg)),
                        );
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Ausführen'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Console Log Output
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2723),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Raspberry Pi Konsole (pironman:/var/www/rezeptschatz)',
                        style: TextStyle(
                          color: Color(0xFF81C784),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const Divider(color: Colors.white24),
                      ...c.consoleLogs.take(6).map(
                            (log) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                log,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'monospace',
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 3. Architecture & Server Environment Settings (Section 1)
        Card(
          elevation: 0,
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
                  'Architektur & Server-Einstellungen (Abschnitt 1)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _prodUrlCtrl,
                  decoration: const InputDecoration(
                    labelText:
                        'Produktionsserver (Raspberry Pi 5 im 24/7-Betrieb)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _devUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Entwicklungsumgebung (Windows-Laptop mit Laragon)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _geminiKeyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText:
                        'Google Gemini API-Key (optional für Live-Anbindung an gemini-3-flash-preview)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    c.updateServerConfig(
                      prodServerUrl: _prodUrlCtrl.text.trim(),
                      devServerUrl: _devUrlCtrl.text.trim(),
                      geminiApiKey: _geminiKeyCtrl.text.trim(),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Server- und KI-Konfiguration gespeichert.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Konfiguration speichern'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _smallNumField(TextEditingController ctrl, String label) {
    return SizedBox(
      width: 110,
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

