import 'dart:ui';
import 'package:flutter/material.dart';
import 'features/releases/screens/release_screen.dart';
import 'models/recipe_models.dart';
import 'screens/admin_server_screen.dart';
import 'screens/ai_fridge_screen.dart';
import 'screens/categories_tags_screen.dart';
import 'screens/cookbook_scan_screen.dart';
import 'screens/meal_planner_screen.dart';
import 'screens/recipe_detail_screen.dart';
import 'screens/recipe_editor_screen.dart';
import 'screens/recipe_search_import_screen.dart';
import 'screens/recipes_overview_screen.dart';
import 'screens/server_login_screen.dart';
import 'screens/shopping_list_screen.dart';
import 'screens/user_manual_screen.dart';
import 'services/error_reporter_service.dart';
import 'services/http_overrides_helper.dart';
import 'state/app_state.dart';
import 'widgets/top_navigation_bar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureHttpOverrides();

  final previousOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    previousOnError?.call(details);
    ErrorReporterService.reportError(
      area: 'App-Absturz / UI',
      title: details.exceptionAsString(),
      details: details.toString(),
      stackTrace: details.stack,
    );
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    ErrorReporterService.reportError(
      area: 'Unbehandelter App-Fehler',
      title: error.toString(),
      details: error.toString(),
      stackTrace: stack,
    );
    return false;
  };

  runApp(const RezeptSchatzApp());
}

class _RezeptSchatzScrollBehavior extends MaterialScrollBehavior {
  const _RezeptSchatzScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

class RezeptSchatzApp extends StatefulWidget {
  final RezeptSchatzController? controller;
  final String? initialRoute;

  const RezeptSchatzApp({
    super.key,
    this.controller,
    this.initialRoute,
  });

  @override
  State<RezeptSchatzApp> createState() => _RezeptSchatzAppState();
}

class _RezeptSchatzAppState extends State<RezeptSchatzApp> {
  late final RezeptSchatzController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? RezeptSchatzController();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  bool _isReleasesTarget(String? routeName, {bool checkBrowserUri = false}) {
    if (routeName != null && routeName.isNotEmpty) {
      final parsed = Uri.tryParse(routeName);
      if (parsed != null) {
        final normalizedPath = parsed.path.toLowerCase();
        if (normalizedPath == '/releases' ||
            normalizedPath == 'releases' ||
            parsed.queryParameters['view']?.toLowerCase() == 'releases') {
          return true;
        }
      }
    }

    if (checkBrowserUri) {
      final base = Uri.base;
      final fragment = base.fragment.toLowerCase();
      if (base.queryParameters['view']?.toLowerCase() == 'releases' ||
          fragment == '/releases' ||
          fragment == 'releases' ||
          fragment.startsWith('/releases?')) {
        return true;
      }
    }

    return false;
  }

  Route<dynamic> _buildHomeRoute([RouteSettings? settings]) {
    return MaterialPageRoute<void>(
      settings: settings ?? const RouteSettings(name: '/'),
      builder: (_) => _RezeptSchatzHomeScreen(controller: _controller),
    );
  }

  Route<dynamic> _buildReleasesRoute([RouteSettings? settings]) {
    return MaterialPageRoute<void>(
      settings: settings ?? const RouteSettings(name: '/releases'),
      builder: (_) => const ReleaseScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final kidMode = _controller.kidAndKitchenMode;
        return MaterialApp(
          title: 'Rezeptschatz',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _RezeptSchatzScrollBehavior(),
          themeMode: _controller.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            visualDensity:
                kidMode ? VisualDensity.comfortable : VisualDensity.standard,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2E7D32),
              primary: const Color(0xFF2E7D32),
              secondary: const Color(0xFFFF7043),
              surface: const Color(0xFFF6F9F4),
            ),
            scaffoldBackgroundColor: const Color(0xFFF6F9F4),
            cardTheme: const CardThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.white,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            visualDensity:
                kidMode ? VisualDensity.comfortable : VisualDensity.standard,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF66BB6A),
              brightness: Brightness.dark,
              secondary: const Color(0xFFFF8A65),
            ),
            scaffoldBackgroundColor: const Color(0xFF121613),
            cardTheme: const CardThemeData(
              color: Color(0xFF1C231E),
              surfaceTintColor: Color(0xFF1C231E),
            ),
          ),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(kidMode ? 1.14 : 1.0),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          initialRoute: widget.initialRoute,
          onGenerateInitialRoutes: (String initialRouteName) {
            final homeRoute = _buildHomeRoute();
            if (_isReleasesTarget(initialRouteName, checkBrowserUri: true)) {
              return [
                homeRoute,
                _buildReleasesRoute(
                  const RouteSettings(name: '/releases'),
                ),
              ];
            }
            return [homeRoute];
          },
          onGenerateRoute: (RouteSettings settings) {
            if (_isReleasesTarget(settings.name)) {
              return _buildReleasesRoute(settings);
            }
            if (settings.name == '/server-login') {
              return MaterialPageRoute<bool>(
                settings: settings,
                builder: (_) => ServerLoginScreen(controller: _controller),
              );
            }
            return _buildHomeRoute(settings);
          },
        );
      },
    );
  }
}

class _RezeptSchatzHomeScreen extends StatelessWidget {
  final RezeptSchatzController controller;

  const _RezeptSchatzHomeScreen({
    required this.controller,
  });

  int _bottomNavIndexForSection(AppSection section) {
    switch (section) {
      case AppSection.recipes:
      case AppSection.recipeDetail:
      case AppSection.recipeEditor:
        return 0;
      case AppSection.recipeSearch:
        return 1;
      case AppSection.shoppingList:
        return 2;
      case AppSection.mealPlanner:
        return 3;
      case AppSection.aiFridge:
      case AppSection.scanRecipe:
      case AppSection.cookmateImport:
      case AppSection.categories:
      case AppSection.adminServer:
      case AppSection.manual:
        return 4;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompactPhone = constraints.maxWidth < 600;
            final openShop = controller.openShoppingCount;

            return Scaffold(
              body: Column(
                children: [
                  RezeptSchatzTopBar(controller: controller),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1380),
                        child: _buildActiveSection(),
                      ),
                    ),
                  ),
                ],
              ),
              // One-handed bottom NavigationBar on Android Smartphones & iPhones (< 600px)
              bottomNavigationBar: isCompactPhone
                  ? NavigationBar(
                      selectedIndex:
                          _bottomNavIndexForSection(controller.currentSection),
                      onDestinationSelected: (idx) {
                        switch (idx) {
                          case 0:
                            controller.navigateTo(AppSection.recipes);
                          case 1:
                            controller.navigateTo(AppSection.recipeSearch);
                          case 2:
                            controller.navigateTo(AppSection.shoppingList);
                          case 3:
                            controller.navigateTo(AppSection.mealPlanner);
                          case 4:
                            controller.navigateTo(AppSection.aiFridge);
                        }
                      },
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.restaurant_menu_outlined),
                          selectedIcon: Icon(Icons.restaurant_menu),
                          label: 'Rezepte',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.travel_explore_outlined),
                          selectedIcon: Icon(Icons.travel_explore),
                          label: 'Suchen',
                        ),
                        NavigationDestination(
                          icon: Badge(
                            isLabelVisible: openShop > 0,
                            label: Text('$openShop'),
                            child: const Icon(Icons.shopping_cart_outlined),
                          ),
                          selectedIcon: Badge(
                            isLabelVisible: openShop > 0,
                            label: Text('$openShop'),
                            child: const Icon(Icons.shopping_cart),
                          ),
                          label: 'Einkauf',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.calendar_month_outlined),
                          selectedIcon: Icon(Icons.calendar_month),
                          label: 'Planer',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.auto_awesome_outlined),
                          selectedIcon: Icon(Icons.auto_awesome),
                          label: 'KI & Scan',
                        ),
                      ],
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildActiveSection() {
    switch (controller.currentSection) {
      case AppSection.recipes:
        return RecipesOverviewScreen(controller: controller);
      case AppSection.recipeDetail:
        return RecipeDetailScreen(controller: controller);
      case AppSection.recipeEditor:
        return RecipeEditorScreen(
          key: ValueKey(controller.editingDraft?.id ?? 'new-recipe'),
          controller: controller,
        );
      case AppSection.recipeSearch:
        return RecipeSearchImportScreen(controller: controller);
      case AppSection.shoppingList:
        return ShoppingListScreen(controller: controller);
      case AppSection.mealPlanner:
        return MealPlannerScreen(controller: controller);
      case AppSection.scanRecipe:
        return CookbookScanScreen(controller: controller);
      case AppSection.aiFridge:
        return AiFridgeScreen(controller: controller);
      case AppSection.cookmateImport:
        return AdminServerScreen(
          controller: controller,
          focusCookmate: true,
        );
      case AppSection.categories:
        return CategoriesTagsScreen(controller: controller);
      case AppSection.adminServer:
        return AdminServerScreen(controller: controller);
      case AppSection.manual:
        return UserManualScreen(controller: controller);
    }
  }
}
