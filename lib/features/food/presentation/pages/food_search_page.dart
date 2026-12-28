import 'dart:async';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/app/di/injection.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/diet_badge.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/food/data/local/global_home_meals_seed.dart';
import 'package:bloomi/features/food/domain/entities/food_search_result_entity.dart';
import 'package:bloomi/features/food/domain/repositories/food_repository.dart';
import 'package:bloomi/features/food/presentation/utils/food_date_helper.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class FoodSearchPage extends StatefulWidget {
  const FoodSearchPage({
    this.mealType = 'lunch',
    this.targetDate,
    super.key,
  });

  final String mealType;
  final DateTime? targetDate;

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  String _selectedDiet = 'all';
  List<FoodSearchResultEntity> _allResults = [];
  List<FoodSearchResultEntity> _results = [];
  bool _isLoading = false;
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;

  static const List<(String, String)> _dietFilters = [
    ('all', 'All Diets'),
    ('veg', 'Veg'),
    ('pure_veg', 'Pure Veg'),
    ('vegan', 'Vegan'),
    ('jain', 'Jain'),
    ('egg', 'Egg'),
    ('non-veg', 'Non-Veg'),
  ];

  final List<String> _categories = [
    'All',
    'Breads & Grains',
    'Vegetables & Sabzis',
    'Dals & Legumes',
    'Fast Food & Street Food',
    'Snacks & Sweets',
    'Fruits',
    'Dairy & Drinks',
    'Eggs & Meats',
    'Regional & Chutneys',
    'Nuts & Snacks',
    'Seeds & Fats',
  ];

  @override
  void initState() {
    super.initState();
    _checkPremium();
    if (sl.isRegistered<BillingService>()) {
      _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
        if (mounted) setState(() => _isPremium = val);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await sl<FoodRepository>().ensureSeeded();
      await _runSearch('');
    });
  }

  Future<void> _checkPremium() async {
    if (!sl.isRegistered<BillingService>()) return;
    final prem = await sl<BillingService>().isPremium();
    if (mounted) setState(() => _isPremium = prem);
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyDietFilter() {
    _results = _allResults.where((item) {
      final diet = classifyFoodDiet(
        dietTags: item.dietTags,
        name: item.name,
        category: item.category,
      );
      return matchesDietFilter(
        filter: _selectedDiet,
        dietType: diet,
        name: item.name,
      );
    }).toList();
  }

  Future<void> _runSearch(String query) async {
    setState(() => _isLoading = true);
    final results = await sl<FoodRepository>().searchFoods(
      query,
      category: _selectedCategory,
      limit: 1000,
    );
    if (mounted) {
      setState(() {
        _allResults = results;
        _applyDietFilter();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.arrow_left, color: context.appInk),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            }
          },
        ),
        title: Text(
          'Food Database',
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: context.appInk,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('foodSearch_custom_food'),
            icon: Icon(CupertinoIcons.add, color: context.appInk),
            onPressed: () => context.push('/food/custom'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input with Custom + Button
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      onChanged: _runSearch,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.appInk,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search food (roti, dal)...',
                        hintStyle: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13,
                          color: context.appSlate,
                        ),
                        prefixIcon: Icon(CupertinoIcons.search, color: context.appSlate, size: 22),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(CupertinoIcons.clear_thick, color: context.appSlate, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _runSearch('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: context.appSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Material(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    elevation: 0,
                    child: InkWell(
                      onTap: () async {
                        await context.push('/food/custom-recipe?mealType=${widget.mealType}');
                        await _runSearch(_searchCtrl.text);
                      },
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Custom +',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: context.appInk,
                              ),
                            ),
                            if (!_isPremium) ...[
                              const SizedBox(width: 5),
                              const ProBadgePill(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Category Filter Pills
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: _categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.mint,
                    backgroundColor: context.appSurface,
                    labelStyle: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: isSelected ? Theme.of(context).colorScheme.onPrimary : context.appSlate,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() => _selectedCategory = cat);
                        _runSearch(_searchCtrl.text);
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Diet Filter Pills (All & Non-Veg show ALL dishes including Veg/Vegan/Jain)
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: _dietFilters.length,
                separatorBuilder: (context, index) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final (key, label) = _dietFilters[index];
                  final isSelected = key == _selectedDiet;
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    selectedColor: context.appPrimaryStrong,
                    backgroundColor: context.appSurface,
                    labelStyle: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      color: isSelected
                          ? context.appOnPrimaryStrong
                          : context.appSlate,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _selectedDiet = key;
                          _applyDietFilter();
                        });
                      }
                    },
                  );
                },
              ),
            ),

            if (!_isLoading && _results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  8,
                  AppSpacing.md,
                  2,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${_results.length} dishes',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: context.appSlate,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 4),

            // Search Results List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.mint))
                  : _results.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(CupertinoIcons.search_circle, size: 48, color: context.appSlate),
                              const SizedBox(height: 8),

            // Diet Filter Pills (All & Non-Veg show ALL dishes including Veg/Vegan/Jain)
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: _dietFilters.length,
                separatorBuilder: (context, index) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final (key, label) = _dietFilters[index];
                  final isSelected = key == _selectedDiet;
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    selectedColor: context.appPrimaryStrong,
                    backgroundColor: context.appSurface,
                    labelStyle: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      color: isSelected
                          ? context.appOnPrimaryStrong
                          : context.appSlate,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _selectedDiet = key;
                          _applyDietFilter();
                        });
                      }
                    },
                  );
                },
              ),
            ),

            if (!_isLoading && _results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  8,
                  AppSpacing.md,
                  2,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${_results.length} dishes',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: context.appSlate,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 4),
                              Text(
                                'No food matches found',
                                style: TextStyle(
                                  fontFamily: 'Baloo 2',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: context.appInk,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.mint,
                                  foregroundColor: context.appInk,
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(CupertinoIcons.add),
                                label: const Text('Add Custom Recipe'),
                                onPressed: () => context.push('/food/custom'),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          itemCount: _results.length,
                          separatorBuilder: (context, index) =>
                              Divider(height: 1, color: context.appBorderColor),
                          itemBuilder: (context, index) {
                            final item = _results[index];
                            final displayName =
                                GlobalHomeMealsSeed.localizedNameFor(
                              context,
                              foodId: item.id,
                              fallbackName: item.name,
                            );
                            return ListTile(
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        text: displayName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: context.appInk,
                                        ),
                                        children: [
                                          if (item.hindiName != null &&
                                              item.hindiName!.isNotEmpty &&
                                              item.hindiName != displayName)
                                            TextSpan(
                                              text: ' (${item.hindiName})',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w400,
                                                fontSize: 12,
                                                color: context.appSlate,
                                              ),
                                            ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    DietBadge.fromFood(
                                      dietTags: item.dietTags,
                                      name: item.name,
                                      category: item.category,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${item.category} · 100g · ${item.proteinPer100g.toStringAsFixed(1)}g P · ${item.carbsPer100g.toStringAsFixed(1)}g C · ${item.fatPer100g.toStringAsFixed(1)}g F',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 11.5, color: context.appSlate),
                                    ),
                                  ],
                                ),
                              ),
                              trailing: Text(
                                '${item.kcalPer100g.round()} kcal',
                                style: TextStyle(
                                  fontFamily: 'Baloo 2',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: context.appInk,
                                ),
                              ),
                              onTap: () {
                                context.push(
                                  '/food/detail/${item.id}?mealType=${widget.mealType}${appendFoodDateQuery(widget.targetDate)}&name=${Uri.encodeComponent(displayName)}&kcal=${item.kcalPer100g}&p=${item.proteinPer100g}&c=${item.carbsPer100g}&f=${item.fatPer100g}&fib=${item.fibrePer100g}&isCustom=${item.isCustom}&servingGrams=${item.defaultServingGrams}',
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

