import 'package:flutter/material.dart';
import '../models/recipe_models.dart';
import '../state/app_state.dart';
import 'database_sync_dialog.dart';

class RezeptSchatzTopBar extends StatelessWidget {
  final RezeptSchatzController controller;

  const RezeptSchatzTopBar({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final current = controller.currentSection;
    final openShopCount = controller.openShoppingCount;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final isCompactPhone = maxWidth < 600;
        final isLargeTablet = maxWidth >= 860;

        return Material(
          elevation: 3,
          color: const Color(0xFF1B5E20),
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ROW 1: [Logo] Rezeptschatz  ............ [Enkel-Modus] [Robert Hofer >]
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompactPhone ? 12 : 16,
                    vertical: isCompactPhone ? 8 : 10,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              controller.navigateTo(AppSection.recipes),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: isCompactPhone ? 34 : 38,
                                height: isCompactPhone ? 34 : 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF66BB6A),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.menu_book_rounded,
                                  color: Colors.white,
                                  size: isCompactPhone ? 20 : 24,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rezeptschatz',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: isCompactPhone ? 18 : 20,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    if (!isCompactPhone)
                                      Text(
                                        controller.useProdServer
                                            ? 'Raspberry Pi 5 • rhz.internet-box.ch:8449'
                                            : 'Laragon Dev • Rezeptschatz.test:8081',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.82),
                                          fontSize: 11,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Database Sync Button (Rezepte aus Datenbank aktualisieren)
                      Tooltip(
                        message:
                            'Rezepte aus Datenbank aktualisieren (Gedrückt halten für Server-/Login-Einstellungen)',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: controller.isSyncing
                              ? null
                              : () => triggerDatabaseSyncWithFeedback(
                                    context,
                                    controller,
                                  ),
                          onLongPress: () =>
                              showDatabaseSyncDialog(context, controller),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactPhone ? 8 : 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (controller.isSyncing)
                                  const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.sync,
                                    size: 17,
                                    color: Colors.white,
                                  ),
                                if (!isCompactPhone) ...[
                                  const SizedBox(width: 5),
                                  const Text(
                                    'DB Sync',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Kid / Small Tablet Touch Scaling Toggle ("Enkel-Modus")
                      if (!isCompactPhone) ...[
                        Tooltip(
                          message:
                              'Grössere Schrift & Bedienelemente für kleinere Samsung-Tablets (Enkel) und die Küche',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: controller.toggleKidAndKitchenMode,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: controller.kidAndKitchenMode
                                    ? Colors.amber.shade400
                                    : Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.child_care,
                                    size: 17,
                                    color: controller.kidAndKitchenMode
                                        ? Colors.black87
                                        : Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Enkel-Modus',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: controller.kidAndKitchenMode
                                          ? Colors.black87
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      // Quick button "+ Neues Rezept" on larger tablets
                      if (isLargeTablet) ...[
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => controller.openRecipeEditor(),
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: const Text('Neues Rezept'),
                        ),
                        const SizedBox(width: 10),
                      ],
                      // User Account Menu [Robert Hofer >]
                      _buildUserAccountMenu(context, isCompactPhone),
                    ],
                  ),
                ),

                // ROW 2: Full 2nd navigation row for Tablets & Desktop (and scrollable quick-bar on phones)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFF1F8E9),
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompactPhone ? 8 : 12,
                    vertical: isCompactPhone ? 4 : 6,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildRecipesDropdown(context, current),
                        _navDivider(),
                        _buildNavButton(
                          label: 'Neues Rezept suchen >',
                          icon: Icons.travel_explore,
                          isSelected: current == AppSection.recipeSearch,
                          onTap: () =>
                              controller.navigateTo(AppSection.recipeSearch),
                        ),
                        _navDivider(),
                        _buildNavButton(
                          label: 'Einkaufsliste',
                          icon: Icons.shopping_cart_outlined,
                          badgeCount: openShopCount,
                          isSelected: current == AppSection.shoppingList,
                          onTap: () =>
                              controller.navigateTo(AppSection.shoppingList),
                        ),
                        _navDivider(),
                        _buildNavButton(
                          label: 'Menüplaner',
                          icon: Icons.calendar_month_outlined,
                          isSelected: current == AppSection.mealPlanner,
                          onTap: () =>
                              controller.navigateTo(AppSection.mealPlanner),
                        ),
                        _navDivider(),
                        _buildMoreDropdown(context, current),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserAccountMenu(BuildContext context, bool isCompactPhone) {
    return PopupMenuButton<String>(
      tooltip: 'Benutzerkonto & Geräte-Einstellungen',
      offset: const Offset(0, 44),
      onSelected: (value) {
        if (value == 'sync_db') {
          showDatabaseSyncDialog(context, controller);
        } else if (value == 'manual') {
          controller.navigateTo(AppSection.manual);
        } else if (value == 'releases') {
          Navigator.of(context).pushNamed('/releases');
        } else if (value.startsWith('switch_user_')) {
          final userName = value.replaceFirst('switch_user_', '');
          final target = RezeptSchatzController.defaultFamilyUsers.firstWhere(
            (u) => u['name'] == userName,
            orElse: () => {'name': userName, 'email': ''},
          );
          controller.switchToFamilyUser(target['name']!, target['email']!);
          if (controller.apiToken.isNotEmpty) {
            triggerDatabaseSyncWithFeedback(context, controller);
          } else {
            showDatabaseSyncDialog(
              context,
              controller,
              initialError:
                  'Benutzer gewechselt zu ${target['name']} (${target['email']}). Bitte Passwort für dieses Konto eingeben.',
            );
          }
        } else if (value == 'password') {
          _showPasswordDialog(context);
        } else if (value == 'pwa') {
          _showPwaGuideDialog(context);
        } else if (value == 'kid_mode') {
          controller.toggleKidAndKitchenMode();
        } else if (value == 'dark_mode') {
          controller.toggleDarkMode();
        } else if (value == 'admin') {
          controller.navigateTo(AppSection.adminServer);
        } else if (value == 'toggle_server') {
          controller.updateServerConfig(
            useProdServer: !controller.useProdServer,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gewechselt zu: ${controller.activeServerUrl}',
              ),
            ),
          );
        } else if (value == 'logout') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Angemeldet als ${controller.userName} (Lokale & PWA-Sitzung aktiv).',
              ),
            ),
          );
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.userName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                controller.userEmail,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          enabled: false,
          child: Text(
            'BENUTZER WECHSELN:',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: Color(0xFF2E7D32),
            ),
          ),
        ),
        ...RezeptSchatzController.defaultFamilyUsers.map(
          (u) => PopupMenuItem<String>(
            value: 'switch_user_${u['name']}',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.person,
                color: controller.userName == u['name']
                    ? const Color(0xFF2E7D32)
                    : Colors.grey.shade600,
              ),
              title: Text(
                u['name']!,
                style: TextStyle(
                  fontWeight: controller.userName == u['name']
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: controller.userName == u['name']
                      ? const Color(0xFF2E7D32)
                      : Colors.black87,
                ),
              ),
              trailing: controller.userName == u['name']
                  ? const Icon(Icons.check_circle, size: 18, color: Color(0xFF2E7D32))
                  : null,
            ),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'sync_db',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.sync, color: Color(0xFF2E7D32)),
            title: Text('🔄 Rezepte aus Datenbank aktualisieren'),
          ),
        ),
        const PopupMenuItem(
          value: 'manual',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.menu_book, color: Color(0xFF2E7D32)),
            title: Text('📖 Benutzeranleitung & Handbuch'),
          ),
        ),
        const PopupMenuItem(
          value: 'releases',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.new_releases_outlined, color: Color(0xFF2E7D32)),
            title: Text('Releases & Neuerungen'),
          ),
        ),
        PopupMenuItem(
          value: 'kid_mode',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.child_care,
              color: controller.kidAndKitchenMode
                  ? Colors.amber.shade800
                  : const Color(0xFF2E7D32),
            ),
            title: Text(
              controller.kidAndKitchenMode
                  ? 'Enkel-/Grossschrift-Modus deaktivieren'
                  : '👧👦 Enkel-Modus (Grossschrift für kleines Tablet)',
            ),
          ),
        ),
        PopupMenuItem(
          value: 'dark_mode',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              controller.darkMode ? Icons.light_mode : Icons.dark_mode_outlined,
              color: controller.darkMode
                  ? Colors.amber.shade700
                  : const Color(0xFF2E7D32),
            ),
            title: Text(
              controller.darkMode
                  ? '☀️ Hellmodus aktivieren'
                  : '🌙 Dunkelmodus (Dark Mode)',
            ),
          ),
        ),
        const PopupMenuItem(
          value: 'pwa',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.devices, color: Color(0xFF2E7D32)),
            title: Text('Installation: Android, Samsung Tablet & Apple (iOS/iPad)'),
          ),
        ),
        const PopupMenuItem(
          value: 'password',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.lock_reset),
            title: Text('Passwort ändern'),
          ),
        ),
        PopupMenuItem(
          value: 'toggle_server',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.dns_outlined),
            title: Text(
              controller.useProdServer
                  ? 'Zu Laragon Dev wechseln'
                  : 'Zu Raspberry Pi Prod wechseln',
            ),
          ),
        ),
        const PopupMenuItem(
          value: 'admin',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.terminal),
            title: Text('Administration & Server (Raspberry Pi)'),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'logout',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout, color: Colors.redAccent),
            title: Text('Abmelden'),
          ),
        ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isCompactPhone ? 10 : 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 12,
              backgroundColor: Color(0xFFA5D6A7),
              child: Icon(
                Icons.person,
                size: 16,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              controller.userName,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: isCompactPhone ? 12 : 13,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _navDivider() {
    return Container(
      height: 22,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: const Color(0xFFC5E1A5),
    );
  }

  Widget _buildNavButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2E7D32) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : const Color(0xFF1B5E20),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF1B5E20),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : const Color(0xFFE65100),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color:
                        isSelected ? const Color(0xFF1B5E20) : Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecipesDropdown(BuildContext context, AppSection current) {
    final isSelected = current == AppSection.recipes ||
        current == AppSection.recipeDetail ||
        current == AppSection.recipeEditor;

    return PopupMenuButton<String>(
      tooltip: 'Rezepte Menü',
      offset: const Offset(0, 42),
      onSelected: (value) {
        switch (value) {
          case 'all':
            controller.resetAllFilters();
            controller.navigateTo(AppSection.recipes);
          case 'sync':
            triggerDatabaseSyncWithFeedback(context, controller);
          case 'favorites':
            controller.setFavoritesOnly(true);
          case 'new':
            controller.openRecipeEditor();
          case 'tags':
            controller.navigateTo(AppSection.categories, categoriesTab: 1);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'all',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.grid_view_rounded, color: Color(0xFF2E7D32)),
            title: Text('Alle Rezepte anzeigen (/recipes)'),
          ),
        ),
        PopupMenuItem(
          value: 'sync',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.sync, color: Color(0xFF2E7D32)),
            title: Text('🔄 Rezepte aus Datenbank aktualisieren'),
          ),
        ),
        PopupMenuItem(
          value: 'new',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.add_circle_outline, color: Color(0xFF2E7D32)),
            title: Text('+ Neues Rezept erfassen (Weg 1)'),
          ),
        ),
        PopupMenuItem(
          value: 'favorites',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.star_rounded, color: Colors.amber),
            title: Text('⭐ Lieblingsrezepte (Favoriten)'),
          ),
        ),
        PopupMenuItem(
          value: 'tags',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.tag, color: Color(0xFF2E7D32)),
            title: Text('Schlagwörter (/tags)'),
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2E7D32) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.restaurant_menu,
              size: 18,
              color: isSelected ? Colors.white : const Color(0xFF1B5E20),
            ),
            const SizedBox(width: 6),
            Text(
              'Rezepte >',
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF1B5E20),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreDropdown(BuildContext context, AppSection current) {
    final isSelected = current == AppSection.scanRecipe ||
        current == AppSection.aiFridge ||
        current == AppSection.cookmateImport ||
        current == AppSection.categories ||
        current == AppSection.adminServer ||
        current == AppSection.manual;

    return PopupMenuButton<Object>(
      tooltip: 'Mehr Funktionen',
      offset: const Offset(0, 42),
      onSelected: (value) {
        if (value == 'releases') {
          Navigator.of(context).pushNamed('/releases');
        } else if (value is AppSection) {
          controller.navigateTo(value);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem<Object>(
          value: AppSection.scanRecipe,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.camera_alt_outlined, color: Color(0xFF2E7D32)),
            title: Text('📷 Rezept scannen (OCR)'),
            subtitle: Text('Gedruckte Rezepte per Foto digitalisieren'),
          ),
        ),
        PopupMenuItem<Object>(
          value: AppSection.aiFridge,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.auto_awesome, color: Color(0xFF2E7D32)),
            title: Text('🤖 Mit KI & Kühlschrank kochen'),
            subtitle: Text('Google Gemini Foto-Scan & Rezeptgenerator'),
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem<Object>(
          value: AppSection.manual,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.menu_book, color: Color(0xFF2E7D32)),
            title: Text('📖 Benutzeranleitung & Handbuch'),
            subtitle: Text('Komplette Anleitung, Tipps & Schritt-für-Schritt'),
          ),
        ),
        PopupMenuItem<Object>(
          value: 'releases',
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.new_releases_outlined, color: Color(0xFF2E7D32)),
            title: Text('Releases & Neuerungen'),
            subtitle: Text('Versionshistorie & aktuelle Änderungen'),
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem<Object>(
          value: AppSection.cookmateImport,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.upload_file_outlined, color: Color(0xFF1B5E20)),
            title: Text('COOKmate-Import & Backup'),
            subtitle: Text('Sicherungsdateien (XML/JSON) importieren'),
          ),
        ),
        PopupMenuItem<Object>(
          value: AppSection.categories,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.category_outlined, color: Color(0xFF1B5E20)),
            title: Text('Kategorien & Schlagwörter verwalten'),
            subtitle: Text('Farben, Hauptzutaten & #Tags anpassen'),
          ),
        ),
        PopupMenuItem<Object>(
          value: AppSection.adminServer,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.dns_outlined, color: Color(0xFF1B5E20)),
            title: Text('Raspberry Pi & Administration'),
            subtitle: Text('Artisan-Befehle, KI-Test & PWA-Hilfe'),
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2E7D32) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.more_horiz,
              size: 18,
              color: isSelected ? Colors.white : const Color(0xFF1B5E20),
            ),
            const SizedBox(width: 6),
            Text(
              'Mehr >',
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF1B5E20),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPasswordDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _ChangePasswordDialog(controller: controller),
    );
  }

  void _showPwaGuideDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.devices, color: Color(0xFF2E7D32)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Installation auf Android-Handys, Samsung Tablets & Apple-Geräten',
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Android-Handys & Samsung Galaxy Tablets (klein & gross):',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 6),
              Text('• Als native Flutter-APK oder über Google Chrome (`https://rhz.internet-box.ch:8449`) öffnen.'),
              Text('• Im Browser oben rechts auf das 3-Punkte-Menü (⋮) tippen ➔ „App installieren“ / „Zum Startbildschirm hinzufügen“.'),
              Text('• Für kleinere Samsung-Tablets (z. B. für die Enkel): Oben rechts den „👧👦 Enkel-Modus“ aktivieren für extra grosse Schrift und Bedienknöpfe.'),
              SizedBox(height: 14),
              Text(
                '2. Apple-Geräte (iPhone & iPad mit iOS / iPadOS):',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1B5E20),
                ),
              ),
              SizedBox(height: 6),
              Text('• Als native iOS/iPadOS-App oder im Safari-Browser öffnen.'),
              Text('• In Safari auf das „Teilen“-Symbol (Quadrat mit Pfeil nach oben) tippen ➔ „Zum Home-Bildschirm“ wählen.'),
              SizedBox(height: 12),
              Text(
                'Tipp für die Küche: Stellen Sie Ihr Tablet mit einer abwischbaren Hülle auf, um Zutaten beim Kochen auch mit nassen Fingern bequem abzuhaken!',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF1B5E20),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Verstanden'),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final RezeptSchatzController controller;

  const _ChangePasswordDialog({required this.controller});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currentPwd = _currentCtrl.text;
    final nextPwd = _newCtrl.text.trim();
    if (currentPwd.isEmpty) {
      setState(() => _errorText = 'Bitte das aktuelle Passwort eingeben.');
      return;
    }
    if (nextPwd.length < 6) {
      setState(
        () => _errorText = 'Das neue Passwort muss mindestens 6 Zeichen haben.',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final res = await widget.controller.changePassword(
      currentPassword: currentPwd,
      newPassword: nextPwd,
    );
    if (!mounted) return;
    if (!res.success) {
      setState(() {
        _isSaving = false;
        _errorText = res.message;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final userName = widget.controller.userName;
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2E7D32),
        content: Text('✅ Passwort für $userName erfolgreich auf dem Server geändert.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Passwort ändern (${widget.controller.userName})'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Konto: ${widget.controller.userEmail}',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            if (_errorText != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Text(
                  _errorText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.red.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            TextField(
              controller: _currentCtrl,
              obscureText: true,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Aktuelles Passwort',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newCtrl,
              obscureText: true,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Neues Passwort (mind. 6 Zeichen)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Speichern'),
        ),
      ],
    );
  }
}
