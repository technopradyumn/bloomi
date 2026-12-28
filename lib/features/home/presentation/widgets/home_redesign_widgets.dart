import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/utils/health_calculators.dart';
import 'package:bloomi/core/widgets/macro_bars.dart';
import 'package:bloomi/core/widgets/metric_animations/health_metric_animations.dart';
import 'package:bloomi/core/widgets/progress_ring.dart';
import 'package:bloomi/features/home/domain/entities/home_dashboard_entity.dart';
import 'package:bloomi/features/surroundings/domain/entities/surroundings_entity.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Shared spacing tokens for the Home dashboard.
abstract final class HomeLayout {
  static const double sectionGap = 16;
  static const double cardGap = 10;
  static const double cardRadius = 24;
  static const double miniCardRadius = 20;
}

/// Harmonious pastel palettes for the compact Home-only Activity & Vitals tiles.
/// Light mode uses soft, legible pastel washes matching Bloomi's brand palette.
/// Dark mode uses deep opaque tinted surfaces for strong WCAG AA contrast.
class HomeVitalPalette {
  const HomeVitalPalette({
    required this.accentLight,
    required this.accentDark,
    required this.bgLight,
    required this.bgDark,
    required this.badgeLight,
    required this.badgeDark,
  });

  final Color accentLight;
  final Color accentDark;
  final Color bgLight;
  final Color bgDark;
  final Color badgeLight;
  final Color badgeDark;

  Color accent(BuildContext context) =>
      context.isDarkMode ? accentDark : accentLight;

  Color bg(BuildContext context) => context.isDarkMode ? bgDark : bgLight;

  Color badge(BuildContext context) =>
      context.isDarkMode ? badgeDark : badgeLight;

  Color border(BuildContext context) =>
      context.isDarkMode ? accentDark.withAlpha(55) : accentLight.withAlpha(38);

  static const steps = HomeVitalPalette(
    accentLight: Color(0xFF0D9488),
    accentDark: Color(0xFF2DD4BF),
    bgLight: Color(0xFFE5F8F3),
    bgDark: Color(0xFF13332E),
    badgeLight: Color(0xFFFFFFFF),
    badgeDark: Color(0xFF1B453F),
  );

  static const burned = HomeVitalPalette(
    accentLight: Color(0xFFEA580C),
    accentDark: Color(0xFFFB923C),
    bgLight: Color(0xFFFFF0E4),
    bgDark: Color(0xFF352014),
    badgeLight: Color(0xFFFFFFFF),
    badgeDark: Color(0xFF4A2C1B),
  );

  static const heartRate = HomeVitalPalette(
    accentLight: Color(0xFFE11D48),
    accentDark: Color(0xFFFB7185),
    bgLight: Color(0xFFFFEAF0),
    bgDark: Color(0xFF361923),
    badgeLight: Color(0xFFFFFFFF),
    badgeDark: Color(0xFF4A2331),
  );

  static const sleep = HomeVitalPalette(
    accentLight: Color(0xFF7C3AED),
    accentDark: Color(0xFFA78BFA),
    bgLight: Color(0xFFF1ECFF),
    bgDark: Color(0xFF241C3D),
    badgeLight: Color(0xFFFFFFFF),
    badgeDark: Color(0xFF322752),
  );
}

/// Compact, horizontal, pastel-tinted Activity & Vitals pill card used ONLY on
/// the Home screen — intentionally smaller and visually distinct from the large
/// square `PastelStatCard`s on the Health Overview screen.
class HomeVitalMiniCard extends StatefulWidget {
  const HomeVitalMiniCard({
    required this.palette,
    required this.icon,
    required this.label,
    required this.value,
    this.unit = '',
    this.caption = '',
    this.progress,
    this.isLocked = false,
    this.onTap,
    super.key,
  });

  final HomeVitalPalette palette;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String caption;
  final double? progress;
  final bool isLocked;
  final VoidCallback? onTap;

  @override
  State<HomeVitalMiniCard> createState() => _HomeVitalMiniCardState();
}

class _HomeVitalMiniCardState extends State<HomeVitalMiniCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.palette.accent(context);
    final bg = widget.palette.bg(context);
    final badgeBg = widget.palette.badge(context);
    final borderColor = widget.palette.border(context);

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutQuad,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(HomeLayout.miniCardRadius),
        child: InkWell(
          onTapDown: (_) {
            if (widget.onTap != null) setState(() => _pressed = true);
          },
          onTapUp: (_) {
            if (_pressed) setState(() => _pressed = false);
          },
          onTapCancel: () {
            if (_pressed) setState(() => _pressed = false);
          },
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(HomeLayout.miniCardRadius),
          child: Container(
            padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HomeLayout.miniCardRadius),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Crisp elevated icon badge
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withAlpha(
                              context.isDarkMode ? 35 : 22,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(widget.icon, size: 18, color: accent),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: context.appSlate,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              if (widget.isLocked) ...[
                                const SizedBox(width: 3),
                                Icon(
                                  CupertinoIcons.lock_fill,
                                  size: 10,
                                  color: accent,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(
                                  widget.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Baloo 2',
                                    fontSize: widget.isLocked ? 15.5 : 19,
                                    fontWeight: FontWeight.w700,
                                    color: widget.isLocked
                                        ? accent
                                        : context.appInk,
                                    height: 1.05,
                                  ),
                                ),
                              ),
                              if (widget.unit.isNotEmpty) ...[
                                const SizedBox(width: 2.5),
                                Text(
                                  widget.unit,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: context.appSlate,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (widget.progress != null) ...[
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: widget.progress!.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: badgeBg.withAlpha(
                        context.isDarkMode ? 120 : 210,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
                if (widget.caption.isNotEmpty) ...[
                  SizedBox(height: widget.progress != null ? 4 : 5),
                  Text(
                    widget.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Redesigned Daily Nutrition Card featuring bespoke bowl illustration,
/// crisp calorie ring, and a compact 2x2 pastel macro chip grid.
class HomeNutritionCard extends StatelessWidget {
  const HomeNutritionCard({
    required this.data,
    required this.onTap,
    super.key,
  });

  final HomeDashboardEntity data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final topTint = isDark ? const Color(0xFF152924) : const Color(0xFFEFFBF6);
    final accent = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final percent = (data.calorieProgress * 100).round();

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topTint, context.appSurface],
            ),
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: isDark
                  ? AppColors.darkMint.withAlpha(55)
                  : AppColors.mint.withAlpha(90),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Card header with bespoke illustration
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF7F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.mint.withAlpha(isDark ? 60 : 120),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/home_nutrition_bowl.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.restaurant_rounded,
                        color: accent,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('home_calories_budget'),
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.appInk,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          context.tr('home_eaten_target', {
                            'consumed': HealthCalculators.formatCalories(
                              data.consumedCalories,
                            ),
                            'target': HealthCalculators.formatCalories(
                              data.targetCalories,
                            ),
                          }),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1A3A31)
                          : const Color(0xFFDDF7EC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Diary',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 12,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Hero calories remaining + ring
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('home_calories_remaining_label'),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              HealthCalculators.formatCalories(
                                data.caloriesRemaining,
                              ),
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontSize: 38,
                                fontWeight: FontWeight.w700,
                                color: context.appInk,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'kcal left',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: context.appSlate,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ProgressRing(
                    progress: data.calorieProgress,
                    currentValue: data.consumedCalories,
                    targetValue: data.targetCalories,
                    label: 'Calories',
                    size: 76,
                    strokeWidth: 8,
                    ringColor: accent,
                    backgroundColor: isDark
                        ? accent.withAlpha(42)
                        : const Color(0xFFD8F3E7),
                    child: Text(
                      '$percent%',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // 2x2 compact pastel macro pills
              Row(
                children: [
                  Expanded(
                    child: _MacroChipTile(
                      data: data.protein,
                      bgLight: const Color(0xFFFFEFE6),
                      bgDark: const Color(0xFF332119),
                      accentLight: const Color(0xFFEA580C),
                      accentDark: const Color(0xFFFB923C),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroChipTile(
                      data: data.carbs,
                      bgLight: const Color(0xFFFFF8E1),
                      bgDark: const Color(0xFF332B14),
                      accentLight: const Color(0xFFD97706),
                      accentDark: const Color(0xFFFBBF24),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MacroChipTile(
                      data: data.fat,
                      bgLight: const Color(0xFFF3EEFF),
                      bgDark: const Color(0xFF251D3D),
                      accentLight: const Color(0xFF7C3AED),
                      accentDark: const Color(0xFFA78BFA),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroChipTile(
                      data: data.fibre,
                      bgLight: const Color(0xFFE7F6FB),
                      bgDark: const Color(0xFF142B36),
                      accentLight: const Color(0xFF0284C7),
                      accentDark: const Color(0xFF38BDF8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroChipTile extends StatelessWidget {
  const _MacroChipTile({
    required this.data,
    required this.bgLight,
    required this.bgDark,
    required this.accentLight,
    required this.accentDark,
  });

  final MacroData data;
  final Color bgLight;
  final Color bgDark;
  final Color accentLight;
  final Color accentDark;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bg = isDark ? bgDark : bgLight;
    final accent = isDark ? accentDark : accentLight;
    final ratio = data.ratio.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.appInk,
                  ),
                ),
              ),
              Text(
                '${data.currentGrams.toInt()}/${data.targetGrams.toInt()}g',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: context.appSlate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: isDark
                  ? Colors.white.withAlpha(24)
                  : Colors.white.withAlpha(190),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// Redesigned Hydration Card featuring the cute smiling water droplet
/// illustration, sky-blue wash, and crisp inline quick-log controls.
class HomeHydrationCard extends StatelessWidget {
  const HomeHydrationCard({
    required this.data,
    required this.onCardTap,
    required this.onEditGoal,
    required this.onAddWater,
    required this.onRemoveWater,
    super.key,
  });

  final HomeDashboardEntity data;
  final VoidCallback onCardTap;
  final VoidCallback onEditGoal;
  final VoidCallback onAddWater;
  final VoidCallback onRemoveWater;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final softBg = isDark ? const Color(0xFF142B3A) : const Color(0xFFE3F3FD);
    final topTint = isDark ? const Color(0xFF132635) : const Color(0xFFEDF8FE);
    final progress = data.waterProgress.clamp(0.0, 1.0);
    final remainingMl = (data.targetWaterMl - data.consumedWaterMl)
        .clamp(0, data.targetWaterMl)
        .toInt();
    final goalReached = remainingMl == 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onCardTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topTint, context.appSurface],
            ),
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: isDark
                  ? accent.withAlpha(55)
                  : const Color(0xFFBAE6FD),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: softBg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withAlpha(isDark ? 120 : 90),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: AnimatedWaterWaveMetric(
                        progress: progress,
                        size: 42,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('home_water_title'),
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: context.appInk,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          goalReached
                              ? context.tr('home_water_goal_reached')
                              : context.tr('home_water_to_daily_goal', {
                            'remaining': remainingMl,
                          }),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: onEditGoal,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: softBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.pencil, size: 11, color: accent),
                          const SizedBox(width: 3),
                          Text(
                            'Goal',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                duration: const Duration(milliseconds: 750),
                curve: Curves.easeInOutCubic,
                builder: (context, animatedProgress, _) {
                  final animatedPercent = (animatedProgress * 100).round();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${data.consumedWaterMl}',
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: context.appInk,
                              height: 1.0,
                            ),
                          ),
                          Text(
                            ' / ${data.targetWaterMl.toInt()} ml',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.appSlate,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: softBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$animatedPercent%',
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Smoothly filling/draining water progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: animatedProgress.clamp(0.0, 1.0),
                          minHeight: 9,
                          backgroundColor: softBg,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (data.consumedWaterMl > 0) ...[
                    Expanded(
                      child: _WaterActionPill(
                        label: '-250 ml',
                        bgColor: softBg,
                        fgColor: accent,
                        onTap: onRemoveWater,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: data.consumedWaterMl > 0 ? 2 : 1,
                    child: _WaterActionPill(
                      label: '+250 ml',
                      icon: Icons.water_drop_rounded,
                      bgColor: accent,
                      fgColor: Colors.white,
                      onTap: onAddWater,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaterActionPill extends StatelessWidget {
  const _WaterActionPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
    this.icon,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fgColor),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact Home-only Energy Balance card (Intake vs Burned), intentionally
/// lighter and cleaner than the full `CaloriesInOutCard` on Health Overview.
class HomeEnergyBalanceCard extends StatelessWidget {
  const HomeEnergyBalanceCard({
    required this.intakeCalories,
    required this.burnedCalories,
    required this.isPremium,
    required this.onTap,
    this.onIntakeTap,
    this.onBurnedTap,
    super.key,
  });

  final double intakeCalories;
  final double burnedCalories;
  final bool isPremium;
  final VoidCallback onTap;
  final VoidCallback? onIntakeTap;
  final VoidCallback? onBurnedTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final topTint = isDark ? const Color(0xFF2B2118) : const Color(0xFFFFF6EE);
    final orangeAccent = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);
    final greenAccent = isDark
        ? const Color(0xFF34D399)
        : const Color(0xFF059669);

    if (!isPremium) {
      return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [topTint, context.appSurface],
              ),
              borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
              border: Border.all(
                color: orangeAccent.withAlpha(isDark ? 75 : 95),
              ),
              boxShadow: context.appCardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF422717)
                        : const Color(0xFFFFE5D1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.balance_rounded,
                    color: orangeAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Energy Balance',
                        style: TextStyle(
                          fontFamily: 'Baloo 2',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.appInk,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        'Compare calories eaten vs burned',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.appSlate,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: orangeAccent.withAlpha(isDark ? 55 : 28),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.lock_fill,
                        size: 10,
                        color: orangeAccent,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'PRO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: orangeAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final net = intakeCalories - burnedCalories;
    final total = (intakeCalories + burnedCalories).clamp(1.0, double.infinity);
    final intakeFraction = (intakeCalories / total).clamp(0.0, 1.0);
    final netColor = net <= 0 ? greenAccent : orangeAccent;
    final netLabel = net == 0
        ? 'Balanced'
        : '${net > 0 ? '+' : ''}${net.round()} net';

    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: isDark
                  ? AppColors.darkDivider
                  : AppColors.peach.withAlpha(110),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3E2617)
                          : const Color(0xFFFFEFE3),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.balance_rounded,
                      size: 17,
                      color: orangeAccent,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Energy Balance',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: netColor.withAlpha(isDark ? 45 : 24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      netLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: netColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onIntakeTap,
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Intake',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFF38BDF8)
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                          Text(
                            '${intakeCalories.round()} kcal',
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.appInk,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: onBurnedTap,
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            context.tr('home_calories_burned'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: orangeAccent,
                            ),
                          ),
                          Text(
                            '${burnedCalories.round()} kcal',
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.appInk,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Dual opposing balance bar
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (intakeFraction * 100).round().clamp(1, 99),
                        child: Container(
                          color: isDark
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF0EA5E9),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: ((1 - intakeFraction) * 100).round().clamp(1, 99),
                        child: Container(color: orangeAccent),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Redesigned Daily Plan card featuring the bespoke pastel checklist illustration.
class HomePlanCard extends StatelessWidget {
  const HomePlanCard({
    required this.data,
    required this.isPremium,
    required this.onTap,
    super.key,
  });

  final HomeDashboardEntity data;
  final bool isPremium;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final topTint = isDark ? const Color(0xFF221B36) : const Color(0xFFF3EEFF);
    final accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topTint, context.appSurface],
            ),
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: isDark
                  ? accent.withAlpha(65)
                  : AppColors.lilac.withAlpha(150),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EEFF),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppColors.lilac.withAlpha(isDark ? 70 : 180),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/home_plan_garden.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    CupertinoIcons.flag_fill,
                    color: accent,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('plan_title'),
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPremium
                          ? '${HealthCalculators.formatCalories(data.targetCalories)} kcal · ${data.targetWaterMl.toInt()} ml water'
                          : context.tr('home_upgrade_plan_desc'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isPremium)
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: accent,
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    context.tr('home_unlock'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact modern Surroundings & AQI card matching the refreshed Home palette.
class HomeSurroundingsCard extends StatelessWidget {
  const HomeSurroundingsCard({
    required this.surroundings,
    required this.onTap,
    super.key,
  });

  final SurroundingsEntity surroundings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final topTint = isDark ? const Color(0xFF2B2818) : const Color(0xFFFFFAEA);
    final tipBg = isDark ? const Color(0xFF1A2535) : const Color(0xFFF3F8FC);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topTint, context.appSurface],
            ),
            borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
            border: Border.all(
              color: isDark
                  ? AppColors.darkDivider
                  : AppColors.butter.withAlpha(180),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3E3315)
                          : const Color(0xFFFFF0BC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      surroundings.weatherIcon,
                      size: 24,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${surroundings.temperatureC.round()}°C',
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w700,
                                fontSize: 22,
                                height: 1.05,
                                color: context.appInk,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Feels ${surroundings.feelsLikeC.round()}°C',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.appSlate,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          surroundings.weatherDescription,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: surroundings.aqiColor.withAlpha(isDark ? 55 : 28),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: surroundings.aqiColor.withAlpha(110),
                      ),
                    ),
                    child: Text(
                      'AQI ${surroundings.aqi}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: surroundings.aqiColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (surroundings.kindnessTips.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tipBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        CupertinoIcons.sparkles,
                        size: 14,
                        color: isDark
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFF0284C7),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          surroundings.kindnessTips.first,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: context.appInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact section header helper for Home screen sections.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    required this.title,
    this.actionLabel,
    this.onActionTap,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: context.appInk,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.appPrimaryStrong,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 13,
                    color: context.appPrimaryStrong,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}



/// One daily goal, drawn as a flower whose petals fill as [progress] grows.
class HomeBloom {
  const HomeBloom({
    required this.icon,
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final double progress;
  final Color color;
  final VoidCallback? onTap;
}

/// Home hero: greeting and actions over the garden, today's blooms below.
class HomeHeroBackdrop extends StatelessWidget {
  const HomeHeroBackdrop({
    required this.greeting,
    required this.subtitle,
    required this.streakDays,
    required this.onQuickAdd,
    required this.onLiveGpsTap,
    required this.onNotificationsTap,
    this.bottomCard,
    super.key,
  });

  final String greeting;
  final String subtitle;
  final int streakDays;
  final VoidCallback onQuickAdd;
  final VoidCallback onLiveGpsTap;
  final VoidCallback onNotificationsTap;
  final Widget? bottomCard;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final topInset = MediaQuery.paddingOf(context).top;
    final ink = isDark ? Colors.white : const Color(0xFF0F2922);
    final scrim = isDark ? const Color(0xFF0E1B18) : const Color(0xFFEAF7FC);
    final glass = isDark
        ? const Color(0xFF132620).withAlpha(230)
        : Colors.white.withAlpha(232);
    final bellBorder = isDark
        ? AppColors.darkMint.withAlpha(150)
        : const Color(0xFF10B981);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HomeHeroIllustrationPainter(
                primaryColor: context.appPrimary,
                backgroundColor: context.appBackground,
                isDark: isDark,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scrim.withAlpha(isDark ? 40 : 12),
                    scrim.withAlpha(isDark ? 95 : 16),
                    context.appBackground.withAlpha(isDark ? 185 : 125),
                  ],
                  stops: const [0.0, 0.58, 1.0],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, topInset + 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Baloo 2',
                          fontSize: 19.5,
                          fontWeight: FontWeight.w700,
                          color: ink,
                          height: 1.18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeroButton(
                      tooltip: context.tr('home_notifications'),
                      icon: CupertinoIcons.bell_fill,
                      background: glass,
                      foreground: isDark
                          ? const Color(0xFF34D399)
                          : AppColors.mintDark,
                      borderColor: bellBorder,
                      onTap: onNotificationsTap,
                    ),
                    const SizedBox(width: 8),
                    _HeroButton(
                      tooltip: context.tr('home_quick_add'),
                      icon: CupertinoIcons.add,
                      background: const Color(0xFF059669),
                      foreground: Colors.white,
                      onTap: onQuickAdd,
                    ),
                  ],
                ),
                if (streakDays > 0) ...[
                  const SizedBox(height: 8),
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push('/insights/streaks'),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: glass,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.flame_fill,
                                size: 13,
                                color: Color(0xFFEA580C),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${streakDays}d',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                CupertinoIcons.calendar,
                                size: 11,
                                color: ink.withAlpha(180),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (bottomCard != null) ...[
                  const SizedBox(height: 14),
                  bottomCard!,
                ] else
                  const SizedBox(height: 110),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: borderColor != null
              ? BorderSide(color: borderColor!, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icon, size: 20, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _HomeHeroIllustrationPainter extends CustomPainter {
  const _HomeHeroIllustrationPainter({
    required this.primaryColor,
    required this.backgroundColor,
    required this.isDark,
  });

  final Color primaryColor;
  final Color backgroundColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);

    // 1. Theme-adaptive sky gradient
    final topSky = isDark
        ? Color.lerp(const Color(0xFF0A1418), primaryColor, 0.22)!
        : Color.lerp(const Color(0xFFDFF4FB), primaryColor, 0.20)!;
    final midSky = isDark
        ? Color.lerp(const Color(0xFF102024), primaryColor, 0.14)!
        : Color.lerp(const Color(0xFFEAF7F2), primaryColor, 0.12)!;
    final bottomSky = Color.lerp(backgroundColor, primaryColor, isDark ? 0.08 : 0.06)!;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topSky, midSky, bottomSky],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // 2. Soft ambient glow (sun in light mode, moon glow in dark mode)
    final orbCenter = Offset(w * 0.80, h * 0.26);
    final orbRadius = (h * 0.34).clamp(32.0, 68.0);
    canvas.drawCircle(
      orbCenter,
      orbRadius * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: isDark
              ? [
                  primaryColor.withAlpha(55),
                  primaryColor.withAlpha(0),
                ]
              : [
                  const Color(0xFFFFF4C2).withAlpha(200),
                  const Color(0xFFFFF4C2).withAlpha(0),
                ],
        ).createShader(Rect.fromCircle(center: orbCenter, radius: orbRadius * 1.45)),
    );

    if (isDark) {
      // Crescent moon
      final moonColor = Color.lerp(const Color(0xFFE2E8F0), primaryColor, 0.22)!;
      final moonPath = Path()
        ..addOval(Rect.fromCircle(center: orbCenter, radius: orbRadius * 0.38));
      final cutout = Path()
        ..addOval(Rect.fromCircle(
          center: Offset(orbCenter.dx + orbRadius * 0.16, orbCenter.dy - orbRadius * 0.08),
          radius: orbRadius * 0.34,
        ));
      final crescent = Path.combine(PathOperation.difference, moonPath, cutout);
      canvas.drawPath(crescent, Paint()..color = moonColor.withAlpha(190));

      // Subtle stars
      final starPaint = Paint()..color = Colors.white.withAlpha(135);
      final stars = [
        Offset(w * 0.14, h * 0.18),
        Offset(w * 0.28, h * 0.12),
        Offset(w * 0.44, h * 0.22),
        Offset(w * 0.58, h * 0.14),
        Offset(w * 0.68, h * 0.34),
        Offset(w * 0.90, h * 0.16),
      ];
      for (var i = 0; i < stars.length; i++) {
        canvas.drawCircle(stars[i], i.isEven ? 1.8 : 1.2, starPaint);
      }
    } else {
      // Soft morning sun disc
      canvas.drawCircle(
        orbCenter,
        orbRadius * 0.38,
        Paint()..color = const Color(0xFFFDE68A).withAlpha(185),
      );

      // Gentle drifting clouds
      final cloudPaint = Paint()..color = Colors.white.withAlpha(165);
      _drawCloud(canvas, Offset(w * 0.22, h * 0.22), 26, cloudPaint);
      _drawCloud(canvas, Offset(w * 0.58, h * 0.16), 20, cloudPaint);
    }

    // 3. Far layered rolling hill
    final farHill = Path()
      ..moveTo(0, h * 0.66)
      ..quadraticBezierTo(w * 0.24, h * 0.44, w * 0.54, h * 0.60)
      ..quadraticBezierTo(w * 0.78, h * 0.72, w, h * 0.50)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      farHill,
      Paint()
        ..color = isDark
            ? Color.lerp(const Color(0xFF0E1D1B), primaryColor, 0.20)!.withAlpha(165)
            : primaryColor.withAlpha(65),
    );

    // 4. Mid layered rolling hill
    final midHill = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.32, h * 0.58, w * 0.64, h * 0.72)
      ..quadraticBezierTo(w * 0.86, h * 0.80, w, h * 0.62)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      midHill,
      Paint()
        ..color = isDark
            ? Color.lerp(const Color(0xFF0D1716), primaryColor, 0.28)!.withAlpha(190)
            : primaryColor.withAlpha(95),
    );

    // 5. Subtle botanical leaf accents on left & right corners
    _drawLeaf(
      canvas,
      Offset(w * 0.06, h * 0.72),
      angle: -0.55,
      size: 32,
      color: primaryColor.withAlpha(isDark ? 95 : 115),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.12, h * 0.78),
      angle: 0.25,
      size: 24,
      color: (isDark ? Colors.white : primaryColor).withAlpha(isDark ? 45 : 75),
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.92, h * 0.72),
      angle: 0.45,
      size: 30,
      color: primaryColor.withAlpha(isDark ? 85 : 105),
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double r, Paint paint) {
    canvas.drawCircle(center, r * 0.65, paint);
    canvas.drawCircle(Offset(center.dx - r * 0.55, center.dy + r * 0.12), r * 0.48, paint);
    canvas.drawCircle(Offset(center.dx + r * 0.55, center.dy + r * 0.10), r * 0.50, paint);
  }

  void _drawLeaf(
    Canvas canvas,
    Offset base, {
    required double angle,
    required double size,
    required Color color,
  }) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size * 0.45, -size * 0.45, 0, -size)
      ..quadraticBezierTo(-size * 0.45, -size * 0.45, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HomeHeroIllustrationPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.isDark != isDark;
}