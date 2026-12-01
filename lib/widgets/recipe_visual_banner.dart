import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/recipe_models.dart';
import '../services/image_cache_service.dart';

class RecipeVisualBanner extends StatelessWidget {
  final Recipe recipe;
  final double height;
  final BorderRadius? borderRadius;
  final Widget? overlayChild;
  final String? authToken;

  const RecipeVisualBanner({
    super.key,
    required this.recipe,
    this.height = 180,
    this.borderRadius,
    this.overlayChild,
    this.authToken,
  });

  ({List<Color> colors, IconData icon, String badge, String subtitle}) _themeData() {
    switch (recipe.visualTheme) {
      case 'waehe':
        return (
          colors: const [Color(0xFFD84315), Color(0xFFFFA000)],
          icon: Icons.pie_chart_outline_rounded,
          badge: 'Wähe & Fladen',
          subtitle: 'Schweizer Backkunst',
        );
      case 'kaese':
        return (
          colors: const [Color(0xFFE65100), Color(0xFFFFD54F)],
          icon: Icons.dinner_dining_outlined,
          badge: 'Käse & Fondue',
          subtitle: 'Alpen-Spezialität',
        );
      case 'roesti':
        return (
          colors: const [Color(0xFFBF360C), Color(0xFFFF8F00)],
          icon: Icons.breakfast_dining_outlined,
          badge: 'Rösti & Kartoffeln',
          subtitle: 'Traditionell & Knusprig',
        );
      case 'wurst':
        return (
          colors: const [Color(0xFF8D6E63), Color(0xFFD84315)],
          icon: Icons.outdoor_grill_outlined,
          badge: 'Wurst-Spezialität',
          subtitle: 'Vom Grill & aus der Pfanne',
        );
      case 'fleisch':
        return (
          colors: const [Color(0xFF4E342E), Color(0xFF8D6E63)],
          icon: Icons.restaurant_outlined,
          badge: 'Feines Fleischgericht',
          subtitle: 'Herzhaft & Zart',
        );
      case 'geschnetzeltes':
        return (
          colors: const [Color(0xFF6D4C41), Color(0xFFD84315)],
          icon: Icons.dinner_dining,
          badge: 'Zürcher Geschnetzeltes',
          subtitle: 'Klassische Zürcher Küche',
        );
      case 'hackfleisch':
        return (
          colors: const [Color(0xFFBF360C), Color(0xFFF57C00)],
          icon: Icons.soup_kitchen_outlined,
          badge: 'Pfannengericht',
          subtitle: 'Schnell & Würzig',
        );
      case 'gefluegel':
        return (
          colors: const [Color(0xFF33691E), Color(0xFF7CB342)],
          icon: Icons.restaurant_outlined,
          badge: 'Geflügel & Poulet',
          subtitle: 'Zart aus dem Ofen',
        );
      case 'fisch':
        return (
          colors: const [Color(0xFF01579B), Color(0xFF00ACC1)],
          icon: Icons.set_meal_outlined,
          badge: 'Frischer Fisch',
          subtitle: 'Aus See & Meer',
        );
      case 'teigwaren':
        return (
          colors: const [Color(0xFFE65100), Color(0xFFFFCA28)],
          icon: Icons.lunch_dining_outlined,
          badge: 'Pasta & Teigwaren',
          subtitle: 'Hütten- & Pastaküche',
        );
      case 'pizza':
        return (
          colors: const [Color(0xFFD84315), Color(0xFFFFA000)],
          icon: Icons.local_pizza_outlined,
          badge: 'Pizza & Flammkuchen',
          subtitle: 'Knusprig aus dem Ofen',
        );
      case 'risotto':
        return (
          colors: const [Color(0xFF795548), Color(0xFFFBC02D)],
          icon: Icons.rice_bowl_outlined,
          badge: 'Tessiner Risotto',
          subtitle: 'Cremig & Aromatisch',
        );
      case 'suppe':
        return (
          colors: const [Color(0xFFE65100), Color(0xFFFFB300)],
          icon: Icons.ramen_dining_outlined,
          badge: 'Suppe & Eintopf',
          subtitle: 'Wärmend & Wohltuend',
        );
      case 'salat':
        return (
          colors: const [Color(0xFF1B5E20), Color(0xFF66BB6A)],
          icon: Icons.eco_outlined,
          badge: 'Frischer Salat',
          subtitle: 'Knackig & Vital',
        );
      case 'dessert':
        return (
          colors: const [Color(0xFF880E4F), Color(0xFFEC407A)],
          icon: Icons.cake_outlined,
          badge: 'Feines Dessert',
          subtitle: 'Süsse Verführung',
        );
      case 'backen':
        return (
          colors: const [Color(0xFF5D4037), Color(0xFFFFA726)],
          icon: Icons.bakery_dining_outlined,
          badge: 'Schweizer Backstube',
          subtitle: 'Frisch gebacken',
        );
      case 'fruehstueck':
        return (
          colors: const [Color(0xFFE65100), Color(0xFFFFEE58)],
          icon: Icons.egg_alt_outlined,
          badge: 'Frühstück & Brunch',
          subtitle: 'Perfekter Start in den Tag',
        );
      case 'curry':
        return (
          colors: const [Color(0xFFD84315), Color(0xFFFF7043)],
          icon: Icons.local_fire_department_outlined,
          badge: 'Curry & Wok',
          subtitle: 'Würzig & Exotisch',
        );
      case 'gemuese':
        return (
          colors: const [Color(0xFF2E7D32), Color(0xFF81C784)],
          icon: Icons.grass_outlined,
          badge: 'Gemüseküche',
          subtitle: 'Bunt & Gesund',
        );
      default:
        return (
          colors: const [Color(0xFF1B5E20), Color(0xFF43A047)],
          icon: Icons.restaurant_menu_outlined,
          badge: 'Rezeptschatz',
          subtitle: 'Hausgemachte Spezialität',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _themeData();
    final hasNetworkImage =
        recipe.imageUrl != null && recipe.imageUrl!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Rich Culinary Graphic Background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: style.colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            // Decorative culinary circles (Plate & Pan silhouettes)
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: height * 1.1,
                height: height * 1.1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                    width: 2,
                  ),
                ),
              ),
            ),
            Positioned(
              left: -35,
              bottom: -40,
              child: Container(
                width: height * 0.9,
                height: height * 0.9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.12),
                ),
              ),
            ),
            // Centered Recipe Graphic Emblem
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(height > 180 ? 14 : 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        style.icon,
                        size: height > 180 ? 44 : 32,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        style.badge,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (height > 160) ...[
                      const SizedBox(height: 3),
                      Text(
                        style.subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Offline-cached network image overlay if available
            if (hasNetworkImage)
              _CachedRecipePhoto(
                url: recipe.imageUrl!.trim(),
                authToken: authToken,
              ),
            ?overlayChild,
          ],
        ),
      ),
    );
  }
}

class _CachedRecipePhoto extends StatefulWidget {
  final String url;
  final String? authToken;

  const _CachedRecipePhoto({
    required this.url,
    this.authToken,
  });

  @override
  State<_CachedRecipePhoto> createState() => _CachedRecipePhotoState();
}

class _CachedRecipePhotoState extends State<_CachedRecipePhoto> {
  Future<Uint8List?>? _future;

  @override
  void initState() {
    super.initState();
    _future = loadCachedRecipeImage(widget.url, authToken: widget.authToken);
  }

  @override
  void didUpdateWidget(covariant _CachedRecipePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.authToken != widget.authToken) {
      _future = loadCachedRecipeImage(widget.url, authToken: widget.authToken);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return const SizedBox.shrink();
        }
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        );
      },
    );
  }
}
