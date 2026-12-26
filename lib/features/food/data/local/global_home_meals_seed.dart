import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';

/// Metadata for a seeded everyday home meal from around the world.
class GlobalHomeMeal {
  const GlobalHomeMeal({
    required this.id,
    required this.countryCode,
    required this.countryName,
    required this.name,
    required this.hindiName,
    required this.mealTypeTags,
    required this.dietTags,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fibre,
  });

  final String id;
  final String countryCode;
  final String countryName;
  final String name;
  final String hindiName;
  final String mealTypeTags;
  final String dietTags;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;

  /// Localization key matching entries in `assets/l10n/*.json`.
  String get l10nKey => 'dish_$id';

  FoodItemsCompanion toCompanion(DateTime now) {
    return FoodItemsCompanion.insert(
      id: 'global_$id',
      name: name,
      hindiName: Value(hindiName),
      category: 'Home Meals · $countryName',
      dietTags: Value(dietTags),
      mealTypeTags: Value(mealTypeTags),
      kcalPer100g: kcal,
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatPer100g: fat,
      fibrePer100g: fibre,
      source: 'global_home_seed',
      createdAt: now,
      updatedAt: now,
    );
  }
}

/// Authentic daily home meal dishes across 24 countries (96 everyday dishes).
abstract final class GlobalHomeMealsSeed {
  static final Map<String, GlobalHomeMeal> _byFoodId = {
    for (final meal in meals) 'global_${meal.id}': meal,
  };

  /// Returns the localized display name for a food item if it belongs to the
  /// global home meals catalog; otherwise returns [fallbackName].
  static String localizedNameFor(
    BuildContext context, {
    required String foodId,
    required String fallbackName,
  }) {
    final meal = _byFoodId[foodId];
    if (meal == null) return fallbackName;
    final translated = context.tr(meal.l10nKey);
    return (translated.isNotEmpty && translated != meal.l10nKey)
        ? translated
        : fallbackName;
  }

  static const List<GlobalHomeMeal> meals = [
    // 1. India (IN)
    GlobalHomeMeal(id: 'in_khichdi', countryCode: 'IN', countryName: 'India', name: 'Moong Dal Khichdi', hindiName: 'मूंग दाल खिचड़ी', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 120, protein: 4.5, carbs: 20.0, fat: 2.5, fibre: 2.8),
    GlobalHomeMeal(id: 'in_poha', countryCode: 'IN', countryName: 'India', name: 'Vegetable Poha', hindiName: 'वेजिटेबल पोहा', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 130, protein: 2.8, carbs: 23.0, fat: 3.2, fibre: 2.2),
    GlobalHomeMeal(id: 'in_upma', countryCode: 'IN', countryName: 'India', name: 'Rava Upma', hindiName: 'रवा उपमा', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 145, protein: 3.5, carbs: 24.0, fat: 4.0, fibre: 2.1),
    GlobalHomeMeal(id: 'in_idli_sambar', countryCode: 'IN', countryName: 'India', name: 'Idli Sambar', hindiName: 'इडली सांभर', mealTypeTags: 'breakfast,dinner', dietTags: 'veg', kcal: 112, protein: 3.8, carbs: 20.5, fat: 1.5, fibre: 2.6),

    // 2. United States (US)
    GlobalHomeMeal(id: 'us_oatmeal', countryCode: 'US', countryName: 'United States', name: 'Oatmeal Bowl with Berries', hindiName: 'बेरीज़ के साथ ओटमील', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 115, protein: 3.8, carbs: 20.0, fat: 2.2, fibre: 3.4),
    GlobalHomeMeal(id: 'us_chicken_salad', countryCode: 'US', countryName: 'United States', name: 'Grilled Chicken Salad', hindiName: 'ग्रिल्ड चिकन सलाद', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 138, protein: 15.2, carbs: 5.5, fat: 6.0, fibre: 2.1),
    GlobalHomeMeal(id: 'us_turkey_sandwich', countryCode: 'US', countryName: 'United States', name: 'Turkey Whole Wheat Sandwich', hindiName: 'टर्की होल व्हीट सैंडविच', mealTypeTags: 'lunch', dietTags: 'non-veg', kcal: 215, protein: 14.0, carbs: 24.5, fat: 6.8, fibre: 3.2),
    GlobalHomeMeal(id: 'us_scrambled_eggs', countryCode: 'US', countryName: 'United States', name: 'Scrambled Eggs & Toast', hindiName: 'स्क्रैम्बल्ड एग्स और टोस्ट', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 195, protein: 10.8, carbs: 16.0, fat: 9.8, fibre: 1.8),

    // 3. United Kingdom (GB)
    GlobalHomeMeal(id: 'gb_porridge', countryCode: 'GB', countryName: 'United Kingdom', name: 'Warm Porridge Oats', hindiName: 'वार्म पॉरिज ओट्स', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 105, protein: 3.6, carbs: 17.5, fat: 2.1, fibre: 2.6),
    GlobalHomeMeal(id: 'gb_beans_toast', countryCode: 'GB', countryName: 'United Kingdom', name: 'Baked Beans on Toast', hindiName: 'बेक्ड बीन्स ऑन टोस्ट', mealTypeTags: 'breakfast,lunch', dietTags: 'veg', kcal: 148, protein: 6.2, carbs: 26.0, fat: 1.6, fibre: 4.5),
    GlobalHomeMeal(id: 'gb_shepherds_pie', countryCode: 'GB', countryName: 'United Kingdom', name: "Shepherd's Pie", hindiName: 'शेपर्ड्स पाई', mealTypeTags: 'dinner', dietTags: 'non-veg', kcal: 142, protein: 8.5, carbs: 14.0, fat: 5.8, fibre: 1.9),
    GlobalHomeMeal(id: 'gb_jacket_potato', countryCode: 'GB', countryName: 'United Kingdom', name: 'Jacket Potato with Cheese', hindiName: 'चीज़ जैकेट पोटैटो', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 155, protein: 5.4, carbs: 21.5, fat: 5.2, fibre: 2.8),

    // 4. Japan (JP)
    GlobalHomeMeal(id: 'jp_miso_soup', countryCode: 'JP', countryName: 'Japan', name: 'Miso Soup with Tofu', hindiName: 'टोफू मिसो सूप', mealTypeTags: 'breakfast,lunch,dinner', dietTags: 'veg', kcal: 42, protein: 3.2, carbs: 3.5, fat: 1.6, fibre: 0.9),
    GlobalHomeMeal(id: 'jp_grilled_salmon', countryCode: 'JP', countryName: 'Japan', name: 'Steamed Rice & Grilled Salmon', hindiName: 'स्टीम्ड राइस और ग्रिल्ड सैल्मन', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 168, protein: 12.0, carbs: 18.0, fat: 5.0, fibre: 0.5),
    GlobalHomeMeal(id: 'jp_tamagoyaki', countryCode: 'JP', countryName: 'Japan', name: 'Tamagoyaki (Rolled Omelette)', hindiName: 'तमागोयाकी (रोल्ड ऑमलेट)', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 152, protein: 10.5, carbs: 6.2, fat: 9.5, fibre: 0.0),
    GlobalHomeMeal(id: 'jp_veg_udon', countryCode: 'JP', countryName: 'Japan', name: 'Vegetable Udon Soup', hindiName: 'वेजिटेबल उडोन सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 96, protein: 3.5, carbs: 18.0, fat: 1.0, fibre: 1.8),

    // 5. China (CN)
    GlobalHomeMeal(id: 'cn_congee', countryCode: 'CN', countryName: 'China', name: 'Rice Congee Porridge', hindiName: 'राइस कॉन्जी दलिया', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 62, protein: 1.4, carbs: 13.0, fat: 0.3, fibre: 0.4),
    GlobalHomeMeal(id: 'cn_egg_fried_rice', countryCode: 'CN', countryName: 'China', name: 'Home-Style Egg Fried Rice', hindiName: 'होम-स्टाइल एग फ्राइड राइस', mealTypeTags: 'lunch,dinner', dietTags: 'eggetarian', kcal: 174, protein: 5.6, carbs: 26.5, fat: 5.0, fibre: 1.2),
    GlobalHomeMeal(id: 'cn_tomato_egg', countryCode: 'CN', countryName: 'China', name: 'Tomato & Egg Stir-Fry', hindiName: 'टमाटर और अंडा स्टर-फ्राई', mealTypeTags: 'lunch,dinner', dietTags: 'eggetarian', kcal: 112, protein: 6.4, carbs: 4.8, fat: 7.5, fibre: 1.0),
    GlobalHomeMeal(id: 'cn_veg_dumplings', countryCode: 'CN', countryName: 'China', name: 'Steamed Vegetable Dumplings', hindiName: 'स्टीम्ड वेजिटेबल डम्पलिंग्स', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 162, protein: 5.2, carbs: 25.0, fat: 4.5, fibre: 2.4),

    // 6. South Korea (KR)
    GlobalHomeMeal(id: 'kr_kimchi_rice', countryCode: 'KR', countryName: 'South Korea', name: 'Kimchi Fried Rice', hindiName: 'किम्ची फ्राइड राइस', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 158, protein: 4.2, carbs: 26.0, fat: 4.2, fibre: 1.8),
    GlobalHomeMeal(id: 'kr_bibimbap', countryCode: 'KR', countryName: 'South Korea', name: 'Mixed Rice Bibimbap', hindiName: 'बिबिम्बाप', mealTypeTags: 'lunch,dinner', dietTags: 'eggetarian', kcal: 145, protein: 5.8, carbs: 22.0, fat: 3.6, fibre: 2.5),
    GlobalHomeMeal(id: 'kr_doenjang_jjigae', countryCode: 'KR', countryName: 'South Korea', name: 'Doenjang Soybean Stew', hindiName: 'डोएनजांग सोयाबीन स्टू', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 64, protein: 4.8, carbs: 5.2, fat: 2.6, fibre: 1.6),
    GlobalHomeMeal(id: 'kr_gimbap', countryCode: 'KR', countryName: 'South Korea', name: 'Vegetable Gimbap Roll', hindiName: 'वेजिटेबल गिम्बाप रोल', mealTypeTags: 'breakfast,lunch', dietTags: 'veg', kcal: 148, protein: 3.8, carbs: 26.5, fat: 2.9, fibre: 1.7),

    // 7. Italy (IT)
    GlobalHomeMeal(id: 'it_pasta_pomodoro', countryCode: 'IT', countryName: 'Italy', name: 'Pasta al Pomodoro', hindiName: 'पास्ता अल पोमोडोरो', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 152, protein: 5.0, carbs: 26.5, fat: 2.8, fibre: 2.1),
    GlobalHomeMeal(id: 'it_minestrone', countryCode: 'IT', countryName: 'Italy', name: 'Minestrone Vegetable Soup', hindiName: 'मिनेस्ट्रोने सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 58, protein: 2.4, carbs: 9.2, fat: 1.2, fibre: 2.5),
    GlobalHomeMeal(id: 'it_caprese', countryCode: 'IT', countryName: 'Italy', name: 'Caprese Tomato Salad', hindiName: 'कैप्रीज़ सलाद', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 135, protein: 7.5, carbs: 3.2, fat: 10.2, fibre: 0.9),
    GlobalHomeMeal(id: 'it_risotto_funghi', countryCode: 'IT', countryName: 'Italy', name: 'Mushroom Risotto', hindiName: 'मशरूम रिसोट्टो', mealTypeTags: 'dinner', dietTags: 'veg', kcal: 162, protein: 3.8, carbs: 24.0, fat: 5.5, fibre: 1.2),

    // 8. France (FR)
    GlobalHomeMeal(id: 'fr_ratatouille', countryCode: 'FR', countryName: 'France', name: 'Classic Ratatouille', hindiName: 'रातातुई', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 68, protein: 1.5, carbs: 7.2, fat: 3.6, fibre: 2.4),
    GlobalHomeMeal(id: 'fr_omelette', countryCode: 'FR', countryName: 'France', name: 'Herb French Omelette', hindiName: 'हर्ब फ्रेंच ऑमलेट', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 165, protein: 11.2, carbs: 1.2, fat: 12.6, fibre: 0.2),
    GlobalHomeMeal(id: 'fr_lentil_salad', countryCode: 'FR', countryName: 'France', name: 'Green Lentil Salad', hindiName: 'हरी दाल का सलाद', mealTypeTags: 'lunch', dietTags: 'veg', kcal: 128, protein: 7.8, carbs: 17.5, fat: 2.9, fibre: 5.4),
    GlobalHomeMeal(id: 'fr_onion_soup', countryCode: 'FR', countryName: 'France', name: 'French Onion Soup', hindiName: 'फ्रेंच अनियन सूप', mealTypeTags: 'dinner', dietTags: 'veg', kcal: 76, protein: 3.2, carbs: 9.0, fat: 3.0, fibre: 1.1),

    // 9. Spain (ES)
    GlobalHomeMeal(id: 'es_tortilla', countryCode: 'ES', countryName: 'Spain', name: 'Spanish Potato Omelette', hindiName: 'स्पेनिश पोटैटो ऑमलेट', mealTypeTags: 'breakfast,lunch', dietTags: 'eggetarian', kcal: 158, protein: 6.4, carbs: 13.5, fat: 8.6, fibre: 1.3),
    GlobalHomeMeal(id: 'es_gazpacho', countryCode: 'ES', countryName: 'Spain', name: 'Chilled Gazpacho Soup', hindiName: 'गज़पाचो सूप', mealTypeTags: 'lunch', dietTags: 'veg', kcal: 46, protein: 1.1, carbs: 6.2, fat: 1.9, fibre: 1.4),
    GlobalHomeMeal(id: 'es_lentejas', countryCode: 'ES', countryName: 'Spain', name: 'Spanish Lentil Stew', hindiName: 'स्पेनिश दाल स्टू', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 118, protein: 7.2, carbs: 16.8, fat: 2.2, fibre: 4.8),
    GlobalHomeMeal(id: 'es_paella', countryCode: 'ES', countryName: 'Spain', name: 'Chicken & Vegetable Paella', hindiName: 'पाएला', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 156, protein: 8.4, carbs: 21.0, fat: 4.0, fibre: 1.6),

    // 10. Germany (DE)
    GlobalHomeMeal(id: 'de_kartoffelsuppe', countryCode: 'DE', countryName: 'Germany', name: 'German Potato Soup', hindiName: 'जर्मन आलू सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 82, protein: 2.3, carbs: 13.0, fat: 2.4, fibre: 2.0),
    GlobalHomeMeal(id: 'de_rye_cheese', countryCode: 'DE', countryName: 'Germany', name: 'Rye Bread with Cheese', hindiName: 'राई ब्रेड और चीज़', mealTypeTags: 'breakfast,dinner', dietTags: 'veg', kcal: 245, protein: 11.5, carbs: 28.0, fat: 9.8, fibre: 4.2),
    GlobalHomeMeal(id: 'de_chicken_schnitzel', countryCode: 'DE', countryName: 'Germany', name: 'Pan-Seared Chicken Schnitzel', hindiName: 'चिकन श्निट्ज़ेल', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 212, protein: 18.5, carbs: 12.0, fat: 9.8, fibre: 0.7),
    GlobalHomeMeal(id: 'de_sauerkraut_potato', countryCode: 'DE', countryName: 'Germany', name: 'Sauerkraut & Boiled Potatoes', hindiName: 'सौरक्राउट और उबले आलू', mealTypeTags: 'dinner', dietTags: 'veg', kcal: 68, protein: 1.9, carbs: 13.5, fat: 0.5, fibre: 2.4),

    // 11. Mexico (MX)
    GlobalHomeMeal(id: 'mx_chilaquiles', countryCode: 'MX', countryName: 'Mexico', name: 'Home-Style Chilaquiles', hindiName: 'चिलाक्विलेस', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 178, protein: 6.2, carbs: 21.5, fat: 7.5, fibre: 2.9),
    GlobalHomeMeal(id: 'mx_huevos_rancheros', countryCode: 'MX', countryName: 'Mexico', name: 'Huevos Rancheros', hindiName: 'हुएवोस रांचेरोस', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 146, protein: 7.8, carbs: 12.0, fat: 7.4, fibre: 2.5),
    GlobalHomeMeal(id: 'mx_black_bean_tacos', countryCode: 'MX', countryName: 'Mexico', name: 'Black Bean Corn Tacos', hindiName: 'ब्लैक बीन टैकोस', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 168, protein: 6.5, carbs: 26.0, fat: 4.2, fibre: 5.2),
    GlobalHomeMeal(id: 'mx_chicken_pozole', countryCode: 'MX', countryName: 'Mexico', name: 'Chicken Pozole Stew', hindiName: 'चिकन पोज़ोले', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 96, protein: 8.6, carbs: 9.5, fat: 2.5, fibre: 1.8),

    // 12. Brazil (BR)
    GlobalHomeMeal(id: 'br_arroz_feijao', countryCode: 'BR', countryName: 'Brazil', name: 'Brazilian Rice & Beans', hindiName: 'ब्राज़ीलियाई चावल और बीन्स', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 132, protein: 4.8, carbs: 24.5, fat: 1.4, fibre: 3.8),
    GlobalHomeMeal(id: 'br_tapioca_crepe', countryCode: 'BR', countryName: 'Brazil', name: 'Tapioca Cheese Crepe', hindiName: 'टैपिओका चीज़ क्रेप', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 210, protein: 5.2, carbs: 34.0, fat: 5.8, fibre: 0.9),
    GlobalHomeMeal(id: 'br_moqueca', countryCode: 'BR', countryName: 'Brazil', name: 'Moqueca Fish Stew', hindiName: 'मोक्वेका फिश स्टू', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 118, protein: 12.2, carbs: 4.0, fat: 5.8, fibre: 1.1),
    GlobalHomeMeal(id: 'br_feijoada', countryCode: 'BR', countryName: 'Brazil', name: 'Black Bean Feijoada', hindiName: 'ब्लैक बीन फ़ेइजोआदा', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 152, protein: 9.6, carbs: 14.5, fat: 6.2, fibre: 4.1),

    // 13. Thailand (TH)
    GlobalHomeMeal(id: 'th_pad_thai', countryCode: 'TH', countryName: 'Thailand', name: 'Vegetable Pad Thai', hindiName: 'वेजिटेबल पैड थाई', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 168, protein: 5.4, carbs: 25.0, fat: 5.2, fibre: 2.0),
    GlobalHomeMeal(id: 'th_tom_yum', countryCode: 'TH', countryName: 'Thailand', name: 'Tom Yum Soup', hindiName: 'टॉम यम सूप', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 54, protein: 5.2, carbs: 4.8, fat: 1.5, fibre: 0.8),
    GlobalHomeMeal(id: 'th_basil_chicken', countryCode: 'TH', countryName: 'Thailand', name: 'Thai Basil Chicken', hindiName: 'थाई बेसिल चिकन', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 148, protein: 15.8, carbs: 5.2, fat: 7.0, fibre: 0.9),
    GlobalHomeMeal(id: 'th_green_curry', countryCode: 'TH', countryName: 'Thailand', name: 'Thai Green Curry', hindiName: 'थाई ग्रीन करी', mealTypeTags: 'dinner', dietTags: 'veg', kcal: 132, protein: 4.6, carbs: 8.5, fat: 8.8, fibre: 2.1),

    // 14. Vietnam (VN)
    GlobalHomeMeal(id: 'vn_pho', countryCode: 'VN', countryName: 'Vietnam', name: 'Chicken Pho Noodle Soup', hindiName: 'चिकन फो नूडल सूप', mealTypeTags: 'breakfast,lunch,dinner', dietTags: 'non-veg', kcal: 88, protein: 7.2, carbs: 11.5, fat: 1.4, fibre: 0.8),
    GlobalHomeMeal(id: 'vn_banh_mi', countryCode: 'VN', countryName: 'Vietnam', name: 'Banh Mi Sandwich', hindiName: 'बान्ह मी सैंडविच', mealTypeTags: 'lunch', dietTags: 'non-veg', kcal: 218, protein: 10.5, carbs: 28.0, fat: 6.8, fibre: 2.4),
    GlobalHomeMeal(id: 'vn_spring_rolls', countryCode: 'VN', countryName: 'Vietnam', name: 'Fresh Rice Paper Spring Rolls', hindiName: 'ताज़े स्प्रिंग रोल्स', mealTypeTags: 'breakfast,lunch', dietTags: 'veg', kcal: 112, protein: 3.4, carbs: 18.0, fat: 2.6, fibre: 2.1),
    GlobalHomeMeal(id: 'vn_com_tam', countryCode: 'VN', countryName: 'Vietnam', name: 'Broken Rice (Com Tam)', hindiName: 'ब्रोकन राइस (कॉम टैम)', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 162, protein: 10.2, carbs: 21.0, fat: 4.1, fibre: 1.0),

    // 15. Indonesia (ID)
    GlobalHomeMeal(id: 'id_nasi_goreng', countryCode: 'ID', countryName: 'Indonesia', name: 'Home-Style Nasi Goreng', hindiName: 'नासी गोरेंग', mealTypeTags: 'breakfast,lunch,dinner', dietTags: 'eggetarian', kcal: 175, protein: 6.0, carbs: 25.0, fat: 5.8, fibre: 1.5),
    GlobalHomeMeal(id: 'id_soto_ayam', countryCode: 'ID', countryName: 'Indonesia', name: 'Soto Ayam Chicken Soup', hindiName: 'सोटो अयाम सूप', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 74, protein: 6.8, carbs: 6.2, fat: 2.4, fibre: 0.9),
    GlobalHomeMeal(id: 'id_gado_gado', countryCode: 'ID', countryName: 'Indonesia', name: 'Gado-Gado Peanut Salad', hindiName: 'गाडो-गाडो सलाद', mealTypeTags: 'lunch', dietTags: 'veg', kcal: 138, protein: 6.4, carbs: 11.2, fat: 7.8, fibre: 3.4),
    GlobalHomeMeal(id: 'id_tempeh_stir_fry', countryCode: 'ID', countryName: 'Indonesia', name: 'Tempeh Vegetable Stir-Fry', hindiName: 'टेम्पेह स्टर-फ्राई', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 162, protein: 11.5, carbs: 10.8, fat: 8.2, fibre: 4.0),

    // 16. Turkey (TR)
    GlobalHomeMeal(id: 'tr_menemen', countryCode: 'TR', countryName: 'Turkey', name: 'Menemen (Tomato & Eggs)', hindiName: 'मेनेमेन', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 118, protein: 6.8, carbs: 5.4, fat: 7.6, fibre: 1.4),
    GlobalHomeMeal(id: 'tr_lentil_soup', countryCode: 'TR', countryName: 'Turkey', name: 'Turkish Red Lentil Soup', hindiName: 'तुर्की लाल दाल सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 78, protein: 4.2, carbs: 12.0, fat: 1.5, fibre: 3.1),
    GlobalHomeMeal(id: 'tr_dolma', countryCode: 'TR', countryName: 'Turkey', name: 'Rice-Stuffed Peppers (Dolma)', hindiName: 'भरवां शिमला मिर्च (डोलमा)', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 122, protein: 2.8, carbs: 19.0, fat: 3.8, fibre: 2.6),
    GlobalHomeMeal(id: 'tr_kofte', countryCode: 'TR', countryName: 'Turkey', name: 'Grilled Kofte with Salad', hindiName: 'ग्रिल्ड कोफ्ते', mealTypeTags: 'dinner', dietTags: 'non-veg', kcal: 192, protein: 16.0, carbs: 6.5, fat: 11.2, fibre: 1.2),

    // 17. Egypt & Middle East (EG)
    GlobalHomeMeal(id: 'eg_ful_medames', countryCode: 'EG', countryName: 'Egypt', name: 'Ful Medames (Fava Beans)', hindiName: 'फुल मेदामेस', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 112, protein: 6.8, carbs: 15.0, fat: 2.8, fibre: 5.1),
    GlobalHomeMeal(id: 'eg_koshari', countryCode: 'EG', countryName: 'Egypt', name: 'Egyptian Koshari', hindiName: 'कोशारी', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 148, protein: 5.4, carbs: 26.8, fat: 2.2, fibre: 3.6),
    GlobalHomeMeal(id: 'eg_shakshuka', countryCode: 'EG', countryName: 'Egypt', name: 'Spiced Shakshuka', hindiName: 'शकशूका', mealTypeTags: 'breakfast,dinner', dietTags: 'eggetarian', kcal: 116, protein: 6.5, carbs: 6.8, fat: 7.1, fibre: 1.9),
    GlobalHomeMeal(id: 'eg_chicken_kabsa', countryCode: 'EG', countryName: 'Egypt', name: 'Spiced Chicken Kabsa', hindiName: 'चिकन कब्सा', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 164, protein: 11.2, carbs: 20.5, fat: 4.1, fibre: 1.3),

    // 18. Nigeria (NG)
    GlobalHomeMeal(id: 'ng_jollof_rice', countryCode: 'NG', countryName: 'Nigeria', name: 'Nigerian Jollof Rice', hindiName: 'जोलोफ राइस', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 152, protein: 3.1, carbs: 26.0, fat: 4.0, fibre: 1.8),
    GlobalHomeMeal(id: 'ng_moi_moi', countryCode: 'NG', countryName: 'Nigeria', name: 'Moi Moi (Bean Pudding)', hindiName: 'मोई मोई (बीन पुडिंग)', mealTypeTags: 'breakfast,lunch', dietTags: 'veg', kcal: 144, protein: 7.6, carbs: 18.5, fat: 4.5, fibre: 4.2),
    GlobalHomeMeal(id: 'ng_egusi_eba', countryCode: 'NG', countryName: 'Nigeria', name: 'Egusi Soup & Eba', hindiName: 'एगुसी सूप और एबा', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 168, protein: 7.2, carbs: 19.5, fat: 6.8, fibre: 2.9),
    GlobalHomeMeal(id: 'ng_yam_egg', countryCode: 'NG', countryName: 'Nigeria', name: 'Boiled Yam & Egg Sauce', hindiName: 'उबला याम और अंडा सॉस', mealTypeTags: 'breakfast,dinner', dietTags: 'eggetarian', kcal: 138, protein: 5.2, carbs: 21.0, fat: 3.8, fibre: 2.5),

    // 19. South Africa (ZA)
    GlobalHomeMeal(id: 'za_pap_chakalaka', countryCode: 'ZA', countryName: 'South Africa', name: 'Pap & Chakalaka', hindiName: 'पैप और चकलाका', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 124, protein: 3.2, carbs: 22.0, fat: 2.6, fibre: 3.0),
    GlobalHomeMeal(id: 'za_bobotie', countryCode: 'ZA', countryName: 'South Africa', name: 'Baked Bobotie', hindiName: 'बोबोटी', mealTypeTags: 'dinner', dietTags: 'non-veg', kcal: 168, protein: 11.4, carbs: 10.5, fat: 9.0, fibre: 1.5),
    GlobalHomeMeal(id: 'za_boerewors_veg', countryCode: 'ZA', countryName: 'South Africa', name: 'Grilled Sausage & Veggies', hindiName: 'ग्रिल्ड सॉसेज और सब्ज़ियाँ', mealTypeTags: 'dinner', dietTags: 'non-veg', kcal: 186, protein: 12.2, carbs: 7.0, fat: 12.0, fibre: 2.1),
    GlobalHomeMeal(id: 'za_bean_maize', countryCode: 'ZA', countryName: 'South Africa', name: 'Bean & Maize Stew (Samp)', hindiName: 'बीन और मकई स्टू', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 134, protein: 6.1, carbs: 23.5, fat: 1.6, fibre: 4.8),

    // 20. Russia (RU)
    GlobalHomeMeal(id: 'ru_grechka', countryCode: 'RU', countryName: 'Russia', name: 'Buckwheat Porridge (Grechka)', hindiName: 'बकव्हीट दलिया (ग्रेचका)', mealTypeTags: 'breakfast,lunch', dietTags: 'veg', kcal: 112, protein: 4.2, carbs: 21.5, fat: 1.2, fibre: 2.8),
    GlobalHomeMeal(id: 'ru_borscht', countryCode: 'RU', countryName: 'Russia', name: 'Beetroot Borscht Soup', hindiName: 'बोर्श्च सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 56, protein: 2.1, carbs: 8.8, fat: 1.5, fibre: 2.2),
    GlobalHomeMeal(id: 'ru_syrniki', countryCode: 'RU', countryName: 'Russia', name: 'Cottage Cheese Pancakes (Syrniki)', hindiName: 'सीरनिकी पैनकेक', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 196, protein: 12.5, carbs: 16.0, fat: 9.0, fibre: 0.6),
    GlobalHomeMeal(id: 'ru_pelmeni', countryCode: 'RU', countryName: 'Russia', name: 'Boiled Pelmeni Dumplings', hindiName: 'पेलमेनी डम्पलिंग्स', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 218, protein: 10.2, carbs: 24.5, fat: 8.8, fibre: 1.1),

    // 21. Australia (AU)
    GlobalHomeMeal(id: 'au_avo_toast', countryCode: 'AU', countryName: 'Australia', name: 'Smashed Avocado Toast', hindiName: 'एवोकाडो टोस्ट', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 192, protein: 5.2, carbs: 21.0, fat: 9.8, fibre: 4.5),
    GlobalHomeMeal(id: 'au_vegemite_toast', countryCode: 'AU', countryName: 'Australia', name: 'Wholegrain Vegemite Toast', hindiName: 'वेजेमाइट टोस्ट', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 224, protein: 8.8, carbs: 35.0, fat: 5.2, fibre: 4.8),
    GlobalHomeMeal(id: 'au_barramundi_veg', countryCode: 'AU', countryName: 'Australia', name: 'Grilled Barramundi & Veggies', hindiName: 'ग्रिल्ड फिश और सब्ज़ियाँ', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 132, protein: 16.2, carbs: 5.4, fat: 4.9, fibre: 1.9),
    GlobalHomeMeal(id: 'au_lamb_salad', countryCode: 'AU', countryName: 'Australia', name: 'Grilled Lamb & Garden Salad', hindiName: 'ग्रिल्ड लैम्ब सलाद', mealTypeTags: 'dinner', dietTags: 'non-veg', kcal: 165, protein: 15.0, carbs: 4.2, fat: 9.8, fibre: 1.6),

    // 22. Canada (CA)
    GlobalHomeMeal(id: 'ca_maple_oatmeal', countryCode: 'CA', countryName: 'Canada', name: 'Maple Apple Oatmeal', hindiName: 'मेपल एप्पल ओटमील', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 128, protein: 3.4, carbs: 24.0, fat: 2.0, fibre: 3.2),
    GlobalHomeMeal(id: 'ca_salmon_wild_rice', countryCode: 'CA', countryName: 'Canada', name: 'Salmon & Wild Rice', hindiName: 'सैल्मन और वाइल्ड राइस', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 162, protein: 13.8, carbs: 14.5, fat: 5.4, fibre: 1.4),
    GlobalHomeMeal(id: 'ca_split_pea_soup', countryCode: 'CA', countryName: 'Canada', name: 'Yellow Split Pea Soup', hindiName: 'स्प्लिट पी सूप', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 88, protein: 5.6, carbs: 14.5, fat: 0.9, fibre: 4.2),
    GlobalHomeMeal(id: 'ca_wholegrain_pancakes', countryCode: 'CA', countryName: 'Canada', name: 'Whole Grain Pancakes', hindiName: 'होल ग्रेन पैनकेक', mealTypeTags: 'breakfast', dietTags: 'veg', kcal: 198, protein: 6.4, carbs: 32.0, fat: 4.8, fibre: 3.5),

    // 23. Philippines (PH)
    GlobalHomeMeal(id: 'ph_chicken_adobo', countryCode: 'PH', countryName: 'Philippines', name: 'Chicken Adobo', hindiName: 'चिकन अडोबो', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 168, protein: 16.5, carbs: 4.2, fat: 9.2, fibre: 0.4),
    GlobalHomeMeal(id: 'ph_sinigang', countryCode: 'PH', countryName: 'Philippines', name: 'Tamarind Sinigang Soup', hindiName: 'सिनिगांग सूप', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 62, protein: 5.8, carbs: 5.5, fat: 1.8, fibre: 1.5),
    GlobalHomeMeal(id: 'ph_silog', countryCode: 'PH', countryName: 'Philippines', name: 'Garlic Rice & Fried Egg (Silog)', hindiName: 'गार्लिक राइस और अंडा', mealTypeTags: 'breakfast', dietTags: 'eggetarian', kcal: 176, protein: 6.8, carbs: 24.5, fat: 5.6, fibre: 0.9),
    GlobalHomeMeal(id: 'ph_lugaw', countryCode: 'PH', countryName: 'Philippines', name: 'Ginger Rice Porridge (Lugaw)', hindiName: 'अदरक राइस दलिया (लुगाव)', mealTypeTags: 'breakfast,dinner', dietTags: 'non-veg', kcal: 78, protein: 4.1, carbs: 12.8, fat: 1.1, fibre: 0.5),

    // 24. Pakistan & Bangladesh (PK)
    GlobalHomeMeal(id: 'pk_chicken_karahi', countryCode: 'PK', countryName: 'Pakistan', name: 'Chicken Karahi', hindiName: 'चिकन कड़ाही', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 162, protein: 15.2, carbs: 4.8, fat: 9.0, fibre: 1.2),
    GlobalHomeMeal(id: 'pk_haleem', countryCode: 'PK', countryName: 'Pakistan', name: 'Lentil & Wheat Haleem', hindiName: 'हलीम', mealTypeTags: 'lunch,dinner', dietTags: 'non-veg', kcal: 146, protein: 9.4, carbs: 16.5, fat: 4.8, fibre: 3.5),
    GlobalHomeMeal(id: 'pk_daal_chawal', countryCode: 'PK', countryName: 'Pakistan', name: 'Home-Style Daal Chawal', hindiName: 'दाल चावल', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 128, protein: 4.9, carbs: 22.5, fat: 2.0, fibre: 2.9),
    GlobalHomeMeal(id: 'bd_bhuna_khichuri', countryCode: 'BD', countryName: 'Bangladesh', name: 'Bhuna Khichuri', hindiName: 'भुना खिचुरी', mealTypeTags: 'lunch,dinner', dietTags: 'veg', kcal: 142, protein: 4.6, carbs: 23.0, fat: 3.6, fibre: 2.6),
  ];
}
