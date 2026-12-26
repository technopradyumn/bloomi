import 'package:bloomi/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Canonical dietary classification for any dish in Bloomi.
enum FoodDietType {
  vegan,
  jain,
  pureVeg,
  veg,
  eggetarian,
  nonVeg,
}

/// Classifies a food item into a [FoodDietType] using its explicit [dietTags]
/// first, with accurate name/category fallbacks for legacy seed entries.
FoodDietType classifyFoodDiet({
  String? dietTags,
  required String name,
  String category = '',
}) {
  final tags = (dietTags ?? '').toLowerCase();
  final n = name.toLowerCase();
  final c = category.toLowerCase();

  final isNonVeg = tags.contains('non-veg') ||
      tags.contains('non_veg') ||
      tags.contains('nonveg') ||
      c.contains('meat') ||
      c.contains('poultry') ||
      c.contains('seafood') ||
      c.contains('fish') ||
      n.contains('chicken') ||
      n.contains('mutton') ||
      n.contains('lamb') ||
      n.contains('beef') ||
      n.contains('pork') ||
      n.contains('turkey') ||
      n.contains('salmon') ||
      n.contains('fish') ||
      n.contains('prawn') ||
      n.contains('shrimp') ||
      n.contains('barramundi') ||
      n.contains('sausage') ||
      n.contains('boerewors');
  if (isNonVeg) return FoodDietType.nonVeg;

  final isEgg = tags.contains('egg') ||
      c.contains('egg') ||
      n.contains('egg') ||
      n.contains('omelette') ||
      n.contains('omlet') ||
      n.contains('bhurji') ||
      n.contains('tamagoyaki') ||
      n.contains('shakshuka') ||
      n.contains('menemen') ||
      n.contains('silog');
  if (isEgg) return FoodDietType.eggetarian;

  if (tags.contains('jain')) return FoodDietType.jain;

  final containsDairy = c.contains('dairy') ||
      n.contains('milk') ||
      n.contains('paneer') ||
      n.contains('cheese') ||
      n.contains('curd') ||
      n.contains('dahi') ||
      n.contains('ghee') ||
      n.contains('butter') ||
      n.contains('yogurt') ||
      n.contains('lassi') ||
      n.contains('cream') ||
      n.contains('syrniki');

  if (tags.contains('vegan') && !containsDairy) return FoodDietType.vegan;

  final hasOnionGarlicPotato = n.contains('onion') ||
      n.contains('garlic') ||
      n.contains('potato') ||
      n.contains('aloo') ||
      n.contains('paella');

  if (tags.contains('pure_veg') || tags.contains('pure veg')) {
    return FoodDietType.pureVeg;
  }

  // Fruits, plain grains, salads, plain dal/legumes without dairy or onion/garlic
  if (!containsDairy &&
      !hasOnionGarlicPotato &&
      (c.contains('fruit') || c.contains('seed') || c.contains('nut'))) {
    return FoodDietType.vegan;
  }

  return FoodDietType.veg;
}

/// Checks whether a dish passes a user-selected diet filter chip.
/// Rules:
/// - `'all'` and `'non-veg'` show ALL dishes (since non-vegetarians also eat veg/vegan/jain).
/// - `'veg'` shows `veg`, `pureVeg`, `vegan`, and `jain`.
/// - `'pure_veg'` shows `pureVeg`, `vegan`, and `jain`.
/// - `'vegan'` shows only `vegan`.
/// - `'jain'` shows `jain` and dairy/root-free veg items without onion/garlic/potato.
/// - `'egg'` shows `veg`, `pureVeg`, `vegan`, `jain`, and `eggetarian`.
bool matchesDietFilter({
  required String filter,
  required FoodDietType dietType,
  required String name,
}) {
  final f = filter.toLowerCase();
  if (f == 'all' || f == 'non-veg' || f == 'nonveg') {
    return true;
  }
  switch (f) {
    case 'veg':
      return dietType == FoodDietType.veg ||
          dietType == FoodDietType.pureVeg ||
          dietType == FoodDietType.vegan ||
          dietType == FoodDietType.jain;
    case 'pure_veg':
    case 'pure veg':
      return dietType == FoodDietType.pureVeg ||
          dietType == FoodDietType.vegan ||
          dietType == FoodDietType.jain;
    case 'vegan':
      return dietType == FoodDietType.vegan;
    case 'jain':
      if (dietType == FoodDietType.nonVeg ||
          dietType == FoodDietType.eggetarian) {
        return false;
      }
      if (dietType == FoodDietType.jain) return true;
      final n = name.toLowerCase();
      return !n.contains('onion') &&
          !n.contains('garlic') &&
          !n.contains('potato') &&
          !n.contains('aloo');
    case 'egg':
    case 'eggetarian':
      return dietType != FoodDietType.nonVeg;
    default:
      return true;
  }
}

/// Crisp, color-coded dietary badge pill shown everywhere dishes appear.
class DietBadge extends StatelessWidget {
  const DietBadge({
    required this.dietType,
    this.compact = true,
    super.key,
  });

  factory DietBadge.fromFood({
    Key? key,
    String? dietTags,
    required String name,
    String category = '',
    bool compact = true,
  }) {
    return DietBadge(
      key: key,
      dietType: classifyFoodDiet(
        dietTags: dietTags,
        name: name,
        category: category,
      ),
      compact: compact,
    );
  }

  final FoodDietType dietType;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final (label, fgLight, fgDark, bgLight, bgDark) = switch (dietType) {
      FoodDietType.vegan => (
          'Vegan',
          const Color(0xFF047857),
          const Color(0xFF34D399),
          const Color(0xFFD1FAE5),
          const Color(0xFF13382D),
        ),
      FoodDietType.jain => (
          'Jain',
          const Color(0xFF0F766E),
          const Color(0xFF2DD4BF),
          const Color(0xFFCCFBF1),
          const Color(0xFF133534),
        ),
      FoodDietType.pureVeg => (
          'Pure Veg',
          const Color(0xFF15803D),
          const Color(0xFF4ADE80),
          const Color(0xFFDCFCE7),
          const Color(0xFF143521),
        ),
      FoodDietType.veg => (
          'Veg',
          const Color(0xFF15803D),
          const Color(0xFF4ADE80),
          const Color(0xFFDCFCE7),
          const Color(0xFF143521),
        ),
      FoodDietType.eggetarian => (
          'Egg',
          const Color(0xFFB45309),
          const Color(0xFFFBBF24),
          const Color(0xFFFEF3C7),
          const Color(0xFF3B2C12),
        ),
      FoodDietType.nonVeg => (
          'Non-Veg',
          const Color(0xFFB91C1C),
          const Color(0xFFF87171),
          const Color(0xFFFEE2E2),
          const Color(0xFF3B1A1E),
        ),
    };

    final fg = isDark ? fgDark : fgLight;
    final bg = isDark ? bgDark : bgLight;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: Border.all(color: fg.withAlpha(isDark ? 90 : 70), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // FSSAI-style indicator square + dot
          Container(
            width: compact ? 8 : 9,
            height: compact ? 8 : 9,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: fg, width: 1),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Container(
              width: compact ? 4 : 4.5,
              height: compact ? 4 : 4.5,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: compact ? 9.5 : 11,
              fontWeight: FontWeight.w800,
              color: fg,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
