import 'dart:async';

import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/core/widgets/mascot/mascot_widget.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/progress_ring.dart';
import 'package:bloomi/core/widgets/step_target_sheet.dart';
import 'package:bloomi/features/home/presentation/widgets/home_redesign_widgets.dart';
import 'package:bloomi/features/plan/domain/entities/daily_plan_entity.dart';
import 'package:bloomi/features/plan/domain/repositories/plan_repository.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class DailyPlanPage extends StatefulWidget {
  const DailyPlanPage({super.key});

  @override
  State<DailyPlanPage> createState() => _DailyPlanPageState();
}

class _DailyPlanPageState extends State<DailyPlanPage> {
  DailyPlanBundleEntity? _bundle;
  bool _isLoading = true;
  bool _isPremium = false;
  String? _error;
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<DailyPlanBundleEntity>? _planSub;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _loadPlan();
    _planSub = sl<PlanRepository>().watchDailyPlan().listen((plan) {
      if (mounted) {
        setState(() {
          _bundle = plan;
          _isLoading = false;
        });
      }
    });
  }

  Future<void> _checkPremium() async {
    final prem = await sl<BillingService>().isPremium();
    if (mounted) setState(() => _isPremium = prem);
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    _planSub?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadPlan({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final plan = await sl<PlanRepository>().generateDailyPlan();
      if (mounted) {
        setState(() {
          _bundle = plan;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleChecklist(String key) async {
    await sl<PlanRepository>().toggleChecklistItem(
      itemKey: key,
      date: DateTime.now(),
    );
    await _loadPlan(silent: true);
  }

  Future<void> _openStepTargetModal(
    BuildContext context,
    int currentGoal,
  ) async {
    await showStepTargetModal(
      context,
      currentTarget: currentGoal,
      onTargetSaved: (newTarget) async {
        await sl<PlanRepository>().updateStepTarget(newTarget);
      },
    );
  }

  Future<void> _openGoals() async {
    await context.push('/plan/goals');
    await _loadPlan(silent: true);
  }

  String _formatNumber(int n) {
    return n.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      body: _isLoading
          ? SafeArea(
              child: Center(
                child: CircularProgressIndicator(
                  color: context.appPrimaryStrong,
                ),
              ),
            )
          : _error != null
              ? SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.exclamationmark_circle,
                            size: 48,
                            color: context.appSlate,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Could not load plan: $_error',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.appInk,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PillButton(
                            label: 'Retry',
                            variant: PillButtonVariant.primary,
                            onPressed: _loadPlan,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : _isPremium && _bundle != null
                  ? _buildPlanContent(_bundle!)
                  : _buildLockedView(context),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context, {
    required Widget? embeddedCard,
    required bool showEditTargets,
  }) {
    final isDark = context.isDarkMode;
    final canPop = Navigator.of(context).canPop();
    final primary = context.appPrimaryStrong;
    final ink = context.appInk;
    final buttonBg = isDark
        ? Colors.white.withAlpha(24)
        : Colors.white.withAlpha(210);
    final buttonBorder = isDark
        ? primary.withAlpha(75)
        : primary.withAlpha(45);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _PlanHeroBackdropPainter(
                primaryColor: primary,
                backgroundColor: context.appBackground,
                isDark: isDark,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenSide,
                10,
                AppSpacing.screenSide,
                18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (canPop) ...[
                        _PlanCircleButton(
                          icon: CupertinoIcons.back,
                          tooltip: 'Back',
                          background: buttonBg,
                          borderColor: buttonBorder,
                          foreground: ink,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('plan_title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w800,
                                fontSize: 26,
                                height: 1.05,
                                color: ink,
                              ),
                            ),
                            Text(
                              'Your personalized rhythm for today',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                color: context.appSlate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showEditTargets) ...[
                        const SizedBox(width: 8),
                        _PlanCircleButton(
                          icon: CupertinoIcons.slider_horizontal_3,
                          tooltip: context.tr('plan_targets_title'),
                          background: buttonBg,
                          borderColor: buttonBorder,
                          foreground: primary,
                          onTap: _openGoals,
                        ),
                      ],
                    ],
                  ),
                  if (embeddedCard != null) ...[
                    const SizedBox(height: 16),
                    embeddedCard,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedView(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildHeroHeader(context, embeddedCard: null, showEditTargets: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenSide,
            AppSpacing.md,
            AppSpacing.screenSide,
            AppSpacing.xl,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark ? const Color(0xFF221B36) : const Color(0xFFF3EEFF),
                  context.appSurface,
                ],
              ),
              borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
              border: Border.all(
                color: isDark
                    ? accent.withAlpha(80)
                    : AppColors.lilac.withAlpha(165),
              ),
              boxShadow: context.appCardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.lilac.withAlpha(isDark ? 90 : 190),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withAlpha(isDark ? 45 : 30),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/images/home_plan_garden.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      CupertinoIcons.lock_fill,
                      color: accent,
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softOrange.withAlpha(isDark ? 48 : 32),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.lock_fill,
                        size: 12,
                        color: AppColors.softOrange,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'BLOOMI PREMIUM',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: AppColors.softOrange,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your Personalized Daily Plan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: context.appInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Personalized calorie targets, macro distribution, smart coach guidance, and synced daily checklists are available with Bloomi Premium.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.appSlate,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: PillButton(
                    label: 'Unlock with Premium',
                    variant: PillButtonVariant.primary,
                    onPressed: () => context.push('/settings/premium'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanContent(DailyPlanBundleEntity bundle) {
    final progress = bundle.totalCaloriesTarget > 0
        ? (bundle.consumedCalories / bundle.totalCaloriesTarget).clamp(0.0, 1.0)
        : 0.0;

    return RefreshIndicator(
      color: context.appPrimaryStrong,
      onRefresh: () => _loadPlan(silent: true),
      child: ListView(
        key: const PageStorageKey('daily_plan_list_view'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          // 1. Illustrated Hero Backdrop + Embedded Calorie Target Ring Card
          _buildHeroHeader(
            context,
            showEditTargets: true,
            embeddedCard: _buildCalorieHeroCard(context, bundle, progress),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenSide,
              16,
              AppSpacing.screenSide,
              40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 2. Active Nutrition Targets (2x2 Home-style pastel tiles)
                HomeSectionHeader(
                  title: 'Active Nutrition Plan',
                  actionLabel: 'Edit Plan',
                  onActionTap: _openGoals,
                ),
                const SizedBox(height: 8),
                _buildTargetsGrid(context, bundle),
                const SizedBox(height: HomeLayout.sectionGap),

                // 3. Coach Insight Card (Home garden illustration vibe)
                _buildPlanInsightCard(context, bundle),
                const SizedBox(height: HomeLayout.sectionGap),

                // 4. Activity Targets (Home-style horizontal mini cards)
                const HomeSectionHeader(title: 'Activity Targets'),
                const SizedBox(height: 8),
                _buildActivityTargetsRow(context, bundle),
                const SizedBox(height: HomeLayout.sectionGap),

                // 5. Daily Checklist (Synced with live data)
                _buildSyncedChecklist(context, bundle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalorieHeroCard(
    BuildContext context,
    DailyPlanBundleEntity bundle,
    double progress,
  ) {
    final isDark = context.isDarkMode;
    final primary = context.appPrimaryStrong;
    final pct = (progress * 100).round();
    final isOver = bundle.consumedCalories > bundle.totalCaloriesTarget &&
        bundle.totalCaloriesTarget > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appSurface.withAlpha(isDark ? 235 : 246),
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        border: Border.all(
          color: isDark
              ? primary.withAlpha(70)
              : primary.withAlpha(42),
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Animated Calorie Progress Ring
              ProgressRing(
                progress: progress,
                currentValue: bundle.consumedCalories,
                targetValue: bundle.totalCaloriesTarget,
                label: 'done',
                size: 76,
                strokeWidth: 8.5,
                ringColor: isOver ? AppColors.softOrange : primary,
                backgroundColor: context.appPrimaryContainerTint,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        height: 1.0,
                        color: context.appInk,
                      ),
                    ),
                    Text(
                      'done',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOver ? 'Target Exceeded' : 'Remaining Calories',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.appSlate,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            _formatNumber(bundle.remainingCalories.round()),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontWeight: FontWeight.w800,
                              fontSize: 32,
                              height: 1.0,
                              color: context.appInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'kcal',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _MiniStatPill(
                          label:
                              'In ${_formatNumber(bundle.consumedCalories.round())}',
                          color: primary,
                        ),
                        _MiniStatPill(
                          label:
                              'Goal ${_formatNumber(bundle.totalCaloriesTarget.round())}',
                          color: context.appSlate,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              MascotWidget(
                state: bundle.remainingCalories < 200 &&
                        bundle.consumedCalories > 0
                    ? MascotState.cheer
                    : MascotState.happy,
                size: 52,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetsGrid(
    BuildContext context,
    DailyPlanBundleEntity bundle,
  ) {
    final t = bundle.targets;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: HomeVitalMiniCard(
                palette: HomeVitalPalette.steps,
                icon: CupertinoIcons.flame_fill,
                label: 'Daily Target',
                value: _formatNumber(t.calories.round()),
                unit: 'kcal',
                caption: 'Calorie budget',
                onTap: _openGoals,
              ),
            ),
            const SizedBox(width: HomeLayout.cardGap),
            Expanded(
              child: HomeVitalMiniCard(
                palette: HomeVitalPalette.sleep,
                icon: Icons.fitness_center_rounded,
                label: 'Protein',
                value: '${t.protein.round()}',
                unit: 'g',
                caption: 'Muscle & repair',
                onTap: _openGoals,
              ),
            ),
          ],
        ),
        const SizedBox(height: HomeLayout.cardGap),
        Row(
          children: [
            Expanded(
              child: HomeVitalMiniCard(
                palette: HomeVitalPalette.burned,
                icon: Icons.grain_rounded,
                label: 'Carbs',
                value: '${t.carbs.round()}',
                unit: 'g',
                caption: 'Steady energy',
                onTap: _openGoals,
              ),
            ),
            const SizedBox(width: HomeLayout.cardGap),
            Expanded(
              child: HomeVitalMiniCard(
                palette: const HomeVitalPalette(
                  accentLight: Color(0xFF0284C7),
                  accentDark: Color(0xFF38BDF8),
                  bgLight: Color(0xFFE0F2FE),
                  bgDark: Color(0xFF102A3A),
                  badgeLight: Color(0xFFFFFFFF),
                  badgeDark: Color(0xFF163A50),
                ),
                icon: CupertinoIcons.drop_fill,
                label: 'Water',
                value: _formatNumber(t.waterMl.round()),
                unit: 'ml',
                caption:
                    '${_formatNumber(bundle.waterLoggedMl)} ml logged',
                progress: t.waterMl > 0
                    ? (bundle.waterLoggedMl / t.waterMl).clamp(0.0, 1.0)
                    : 0.0,
                onTap: () => context.push('/food/water'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlanInsightCard(
    BuildContext context,
    DailyPlanBundleEntity bundle,
  ) {
    final isDark = context.isDarkMode;
    final topTint = isDark ? const Color(0xFF221B36) : const Color(0xFFF3EEFF);
    final accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);

    String insight;
    if (bundle.remainingCalories > 600) {
      insight =
          'You have ${_formatNumber(bundle.remainingCalories.round())} kcal left. Balance your day with a nutrient-rich meal packed with protein and fibre.';
    } else if (bundle.remainingCalories > 100) {
      insight =
          'Right on track today! A light snack or balanced evening meal will meet your calorie target smoothly.';
    } else {
      insight =
          'Daily calorie goal reached! Focus on steady hydration and restful recovery for the rest of the day.';
    }

    return Container(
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
              : AppColors.lilac.withAlpha(155),
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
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
                CupertinoIcons.lightbulb_fill,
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
                  'Daily Plan Coach',
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.1,
                    color: context.appInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  insight,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.appSlate,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTargetsRow(
    BuildContext context,
    DailyPlanBundleEntity bundle,
  ) {
    final stepsGoal = bundle.targets.steps > 0 ? bundle.targets.steps : 1;
    final stepsPct = (bundle.stepsRecorded / stepsGoal).clamp(0.0, 1.0);
    final workoutPct = (bundle.workoutMinutesRecorded / 30.0).clamp(0.0, 1.0);

    return Row(
      children: [
        Expanded(
          child: HomeVitalMiniCard(
            palette: HomeVitalPalette.steps,
            icon: Icons.directions_walk_rounded,
            label: 'Daily Steps',
            value: _formatNumber(bundle.stepsRecorded),
            unit: '/ ${_formatNumber(bundle.targets.steps)}',
            progress: stepsPct,
            caption: '${(stepsPct * 100).round()}% of goal · Tap to edit',
            onTap: () => _openStepTargetModal(context, bundle.targets.steps),
          ),
        ),
        const SizedBox(width: HomeLayout.cardGap),
        Expanded(
          child: HomeVitalMiniCard(
            palette: HomeVitalPalette.heartRate,
            icon: CupertinoIcons.timer_fill,
            label: 'Workout Mins',
            value: '${bundle.workoutMinutesRecorded}',
            unit: '/ 30 min',
            progress: workoutPct,
            caption: '${(workoutPct * 100).round()}% active today',
            onTap: () => context.push('/exercise'),
          ),
        ),
      ],
    );
  }

  Widget _buildSyncedChecklist(
    BuildContext context,
    DailyPlanBundleEntity bundle,
  ) {
    final waterDone = bundle.waterLoggedMl >= bundle.targets.waterMl.toInt() ||
        bundle.checklistItems.any((c) => c.item == 'water' && c.done);

    final loggedCount = bundle.mealSuggestions.where((m) => m.isLogged).length;
    final mealsDone = loggedCount >= 3 ||
        bundle.checklistItems.any((c) => c.item == 'meals' && c.done);

    final stepsDone =
        (bundle.stepsRecorded >= bundle.targets.steps &&
            bundle.targets.steps > 0) ||
        bundle.checklistItems.any((c) => c.item == 'steps' && c.done);

    final sleepDone =
        bundle.checklistItems.any((c) => c.item == 'sleep' && c.done);

    final doneCount = [waterDone, mealsDone, stepsDone, sleepDone]
        .where((e) => e)
        .length;
    final primary = context.appPrimaryStrong;
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius),
        border: Border.all(
          color: context.appSlate.withAlpha(isDark ? 38 : 26),
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Checklist',
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: context.appInk,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: primary.withAlpha(isDark ? 45 : 28),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$doneCount / 4 done',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildChecklistTile(
            context,
            itemKey: 'water',
            icon: CupertinoIcons.drop_fill,
            accent: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
            title: 'Drink ${_formatNumber(bundle.targets.waterMl.round())} ml water',
            subtitle:
                '${_formatNumber(bundle.waterLoggedMl)} / ${_formatNumber(bundle.targets.waterMl.round())} ml logged',
            isDone: waterDone,
          ),
          const SizedBox(height: 8),
          _buildChecklistTile(
            context,
            itemKey: 'meals',
            icon: Icons.restaurant_rounded,
            accent: isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
            title: 'Log all 3 main meals',
            subtitle: '$loggedCount of 3 main meals logged today',
            isDone: mealsDone,
          ),
          const SizedBox(height: 8),
          _buildChecklistTile(
            context,
            itemKey: 'steps',
            icon: Icons.directions_walk_rounded,
            accent: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488),
            title: 'Reach ${_formatNumber(bundle.targets.steps)} daily steps',
            subtitle:
                '${_formatNumber(bundle.stepsRecorded)} / ${_formatNumber(bundle.targets.steps)} steps taken',
            isDone: stepsDone,
            trailing: IconButton(
              icon: Icon(
                CupertinoIcons.pencil,
                size: 17,
                color: primary,
              ),
              tooltip: 'Change Step Target',
              onPressed: () =>
                  _openStepTargetModal(context, bundle.targets.steps),
            ),
          ),
          const SizedBox(height: 8),
          _buildChecklistTile(
            context,
            itemKey: 'sleep',
            icon: CupertinoIcons.moon_stars_fill,
            accent: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
            title:
                'Get ${bundle.targets.sleepHours.toStringAsFixed(1)} hours of sleep',
            subtitle: 'Restful night recovery',
            isDone: sleepDone,
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistTile(
    BuildContext context, {
    required String itemKey,
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required bool isDone,
    Widget? trailing,
  }) {
    final isDark = context.isDarkMode;
    final bg = isDone
        ? accent.withAlpha(isDark ? 36 : 24)
        : context.appBackground;
    final border = isDone
        ? accent.withAlpha(isDark ? 105 : 80)
        : context.appSlate.withAlpha(isDark ? 30 : 20);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _toggleChecklist(itemKey),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDone
                      ? accent
                      : context.appSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDone ? accent : context.appSlate.withAlpha(90),
                    width: 1.8,
                  ),
                ),
                child: isDone
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : Icon(icon, size: 13.5, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: context.appInk,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(context.isDarkMode ? 38 : 24),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _PlanCircleButton extends StatelessWidget {
  const _PlanCircleButton({
    required this.icon,
    required this.tooltip,
    required this.background,
    required this.borderColor,
    required this.foreground,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color background;
  final Color borderColor;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: CircleBorder(side: BorderSide(color: borderColor, width: 1.2)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 40,
            child: Icon(icon, size: 19, color: foreground),
          ),
        ),
      ),
    );
  }
}

class _PlanHeroBackdropPainter extends CustomPainter {
  const _PlanHeroBackdropPainter({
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

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                Color.lerp(const Color(0xFF0A1418), primaryColor, 0.24)!,
                Color.lerp(const Color(0xFF102024), primaryColor, 0.14)!,
                Color.lerp(backgroundColor, primaryColor, 0.08)!,
              ]
            : [
                Color.lerp(const Color(0xFFDFF4FB), primaryColor, 0.18)!,
                Color.lerp(const Color(0xFFEAF7F2), primaryColor, 0.12)!,
                Color.lerp(backgroundColor, primaryColor, 0.06)!,
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Soft sun halo
    final sunCenter = Offset(w * 0.84, h * 0.28);
    canvas.drawCircle(
      sunCenter,
      w * 0.30,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isDark ? primaryColor : const Color(0xFFFFFFFF))
                .withAlpha(isDark ? 65 : 170),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: w * 0.30)),
    );

    // Soft layered garden hills matching Home hero
    final hill1 = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.28, h * 0.56, w * 0.58, h * 0.68)
      ..quadraticBezierTo(w * 0.84, h * 0.78, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      hill1,
      Paint()
        ..color = primaryColor.withAlpha(isDark ? 36 : 30),
    );

    final hill2 = Path()
      ..moveTo(0, h * 0.84)
      ..quadraticBezierTo(w * 0.35, h * 0.70, w * 0.72, h * 0.84)
      ..quadraticBezierTo(w * 0.90, h * 0.90, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()
        ..color = primaryColor.withAlpha(isDark ? 24 : 22),
    );
  }

  @override
  bool shouldRepaint(covariant _PlanHeroBackdropPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.isDark != isDark;
}
