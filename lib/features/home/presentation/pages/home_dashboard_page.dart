import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/responsive/responsive_layout.dart';
import 'package:bloomi/core/utils/app_settings_helper.dart';
import 'package:bloomi/core/utils/health_calculators.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/skeleton_loader.dart';
import 'package:bloomi/core/widgets/step_target_sheet.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/presentation/widgets/guided_workouts_hero_card.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/home/data/health_motivation_quotes.dart';
import 'package:bloomi/features/home/presentation/bloc/home_dashboard_bloc.dart';
import 'package:bloomi/features/home/presentation/widgets/home_redesign_widgets.dart';
import 'package:bloomi/features/home/presentation/widgets/home_streak_card.dart';
import 'package:bloomi/features/plan/domain/repositories/plan_repository.dart';
import 'package:bloomi/features/surroundings/domain/entities/surroundings_entity.dart';
import 'package:bloomi/features/surroundings/domain/repositories/surroundings_repository.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:bloomi/services/health/health_service.dart';
import 'package:bloomi/services/widget/widget_sync_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage>
    with WidgetsBindingObserver {
  bool _isPremium = false;
  bool _hasHealthPermission = true;
  WorkoutSessionSnapshot? _pendingWorkout;
  late String _motivationQuote;
  StreamSubscription<bool>? _premiumSub;
  late final Stream<HealthOverviewEntity> _healthOverviewStream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _motivationQuote = HealthMotivationQuotes.forSession();
    _healthOverviewStream = sl<HealthRepository>().watchHealthOverview();
    _checkPremium();
    _checkHealthPermission();
    _loadPendingWorkout();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<HomeDashboardBloc>();
      if (bloc.state is HomeDashboardInitialState) {
        final user = context.read<AuthBloc>().state.user;
        final userName = user?.displayName.split(' ').first ?? '';
        bloc.add(HomeDashboardStarted(userName));
      }
    });
  }

  Future<void> _checkPremium() async {
    final prem = await sl<BillingService>().isPremium();
    if (mounted) setState(() => _isPremium = prem);
  }

  Future<void> _checkHealthPermission() async {
    try {
      final avail = await sl<HealthService>().checkHealthConnectAvailability();
      if (avail != HealthConnectAvailability.unsupportedPlatform) {
        final hasPerm = await sl<HealthService>().hasPermissions();
        if (mounted) setState(() => _hasHealthPermission = hasPerm);
      }
    } catch (_) {}
  }

  Future<void> _loadPendingWorkout() async {
    try {
      if (!sl.isRegistered<ExerciseRepository>()) return;
      final snap = await sl<ExerciseRepository>().loadSnapshot();
      if (mounted) setState(() => _pendingWorkout = snap);
    } catch (_) {}
  }

  Future<void> _openGuidedWorkouts() async {
    if (_isPremium) {
      await context.push('/exercise');
    } else {
      await context.push('/settings/premium');
    }
    await _loadPendingWorkout();
  }

  Future<void> _resumePendingWorkout(WorkoutSessionSnapshot snap) async {
    if (!_isPremium) {
      await context.push('/settings/premium');
      return;
    }
    await context.push('/exercise/player', extra: {
      'snapshot': snap,
      'workoutTitle': snap.workoutTitle,
    });
    await _loadPendingWorkout();
  }

  Widget _buildResumeWorkoutCard(
    BuildContext context,
    WorkoutSessionSnapshot snap,
  ) {
    final accent =
        context.isDarkMode ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
    final total = snap.exerciseIds.length;
    final current = (snap.currentIndex + 1).clamp(1, total > 0 ? total : 1);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withAlpha(110)),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withAlpha(context.isDarkMode ? 45 : 28),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              CupertinoIcons.play_fill,
              size: 18,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('ex_resume_banner_title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: context.appInk,
                    height: 1.1,
                  ),
                ),
                Text(
                  '${snap.workoutTitle} · $current/$total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.appSlate,
                  ),
                ),
              ],
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            minimumSize: const Size(44, 40),
            onPressed: () async {
              await sl<ExerciseRepository>().clearSnapshot();
              if (mounted) setState(() => _pendingWorkout = null);
            },
            child: Text(
              context.tr('ex_dismiss'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.appSlate,
              ),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: accent,
            borderRadius: BorderRadius.circular(16),
            minimumSize: const Size(48, 38),
            onPressed: () => _resumePendingWorkout(snap),
            child: Text(
              context.tr('ex_resume_banner_action'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPremium();
      _checkHealthPermission();
      _loadPendingWorkout();
      sl<HealthRepository>().getLatestBundle(forceRefresh: true).then((_) {
        if (mounted) setState(() {});
        sl<WidgetSyncService>().syncToNativeWidgets();
      });
    }
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _formatNumber(int n) {
    return n.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  double _computeTotalBurned(HealthOverviewEntity? overview) {
    final bundle = overview?.bundle;
    final manualWorkoutBurned =
        overview?.todayWorkouts
            .where((w) => !w.source.toLowerCase().contains('health connect'))
            .fold<double>(0.0, (acc, w) => acc + w.calories) ??
            0.0;
    final activityBurned = bundle?.activeCalories ?? 0.0;
    return activityBurned + manualWorkoutBurned;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeDashboardBloc, HomeDashboardState>(
      builder: (context, state) {
        if (state is HomeDashboardLoadingState ||
            state is HomeDashboardInitialState) {
          return Scaffold(
            backgroundColor: context.appBackground,
            body: const SafeArea(child: _DashboardSkeleton()),
          );
        }

        if (state is HomeDashboardErrorState) {
          return Scaffold(
            backgroundColor: context.appBackground,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.exclamationmark_circle,
                        size: 48,
                        color: AppColors.softOrange,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        context.tr('home_unable_load'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        state.message,
                        style: TextStyle(color: context.appSlate),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PillButton(
                        label: 'Retry',
                        onPressed: () {
                          final user = context.read<AuthBloc>().state.user;
                          final userName =
                              user?.displayName.split(' ').first ?? '';
                          context.read<HomeDashboardBloc>().add(
                            HomeDashboardStarted(userName),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final data = (state as HomeDashboardLoadedState).data;

        return Scaffold(
          backgroundColor: context.appBackground,
          body: StreamBuilder<HealthOverviewEntity>(
            stream: _healthOverviewStream,
            builder: (context, healthSnapshot) {
              final overview = healthSnapshot.data;
              final totalBurned = _computeTotalBurned(overview);

              return RefreshIndicator(
                color: context.appPrimaryStrong,
                onRefresh: () async {
                  await sl<HealthRepository>().getLatestBundle(
                    forceRefresh: true,
                  );
                  if (!context.mounted) return;
                  setState(() {});
                  context.read<HomeDashboardBloc>().add(
                    const HomeDashboardRefreshRequested(),
                  );
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Full-bleed garden illustration behind random motivation quote,
                      // with Guided Workouts card nested directly inside the top bar.
                      HomeHeroBackdrop(
                        greeting: '',
                        subtitle: _motivationQuote,
                        streakDays: data.streakDays,
                        onQuickAdd: () => context.push('/home/quick-add'),
                        onLiveGpsTap: () => context.push('/surroundings'),
                        onNotificationsTap: () =>
                            context.push('/settings/notifications'),
                        bottomCard: GuidedWorkoutsHeroCard(
                          showProBadge: !_isPremium,
                          onTap: _openGuidedWorkouts,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenSide,
                          14,
                          AppSpacing.screenSide,
                          84,
                        ),
                        child: ResponsiveContentWrapper(
                          maxWidth: 880,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_pendingWorkout != null) ...[
                                _buildResumeWorkoutCard(
                                  context,
                                  _pendingWorkout!,
                                ),
                                const SizedBox(height: HomeLayout.sectionGap),
                              ],
                              if (!_hasHealthPermission) ...[
                                _buildMandatoryHealthBanner(context),
                                const SizedBox(height: HomeLayout.sectionGap),
                              ],
                              // 2. Activity & Vitals right below the hero backdrop
                              _buildTopActivityVitals(
                                context,
                                overview,
                                totalBurned,
                              ),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 3. Daily Nutrition card with bowl illustration & 2x2 macro pills
                              HomeNutritionCard(
                                data: data,
                                onTap: () => context.go('/food'),
                              ),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 4. Hydration card with droplet illustration & quick log
                              HomeHydrationCard(
                                data: data,
                                onCardTap: () => context.push('/food/water'),
                                onEditGoal: () => showWaterTargetModal(
                                  context,
                                  currentTargetMl: data.targetWaterMl.toInt(),
                                  onTargetSaved: (newMl) async {
                                    await sl<PlanRepository>()
                                        .updateWaterTarget(newMl.toDouble());
                                    if (context.mounted) {
                                      context.read<HomeDashboardBloc>().add(
                                        const HomeDashboardRefreshRequested(),
                                      );
                                    }
                                    if (sl.isRegistered<WidgetSyncService>()) {
                                      unawaited(
                                        sl<WidgetSyncService>()
                                            .syncToNativeWidgets()
                                            .catchError((_) => false),
                                      );
                                    }
                                  },
                                ),
                                onRemoveWater: () {
                                  final toSubtract = data.consumedWaterMl >= 250
                                      ? 250
                                      : data.consumedWaterMl;
                                  context.read<HomeDashboardBloc>().add(
                                    HomeDashboardWaterQuickLogged(-toSubtract),
                                  );
                                  BloomiToast.show(
                                    context,
                                    message: 'Removed $toSubtract ml of water',
                                  );
                                },
                                onAddWater: () {
                                  context.read<HomeDashboardBloc>().add(
                                    const HomeDashboardWaterQuickLogged(250),
                                  );
                                  BloomiToast.show(
                                    context,
                                    message: 'Added 250 ml of water 💧',
                                  );
                                },
                              ),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 5. Compact Home-only Energy Balance card
                              HomeEnergyBalanceCard(
                                intakeCalories: data.consumedCalories,
                                burnedCalories: totalBurned,
                                isPremium: _isPremium,
                                onTap: () => context.push(
                                  _isPremium
                                      ? '/health/metric-detail?type=calories'
                                      : '/settings/premium',
                                ),
                                onIntakeTap: () => context.go('/food'),
                                onBurnedTap: () => context.push(
                                  '/health/metric-detail?type=calories',
                                ),
                              ),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 6. Daily Plan card with checklist illustration
                              HomePlanCard(
                                data: data,
                                isPremium: _isPremium,
                                onTap: () => context.push(
                                  _isPremium ? '/plan' : '/settings/premium',
                                ),
                              ),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 7. Surroundings & AQI card
                              _buildSurroundingsCard(context),
                              const SizedBox(height: HomeLayout.sectionGap),
                              // 8. Illustrated & animated Streak Card (last on Home)
                              HomeStreakCard(
                                streakDays: data.streakDays,
                                onTap: () => context.push('/insights/streaks'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMandatoryHealthBanner(BuildContext context) {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3F1D1D) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF581C1C) : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              CupertinoIcons.shield_fill,
              color: Color(0xFFEF4444),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('home_health_permission_req'),
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: isDark
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('home_health_permission_desc'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? const Color(0xFFFEE2E2)
                        : const Color(0xFF7F1D1D),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 32,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () async {
                      final granted = await sl<HealthService>()
                          .requestPermissions();
                      if (granted) {
                        if (!context.mounted) return;
                        BloomiToast.show(
                          context,
                          message: 'Health Connect connected! ✨',
                        );
                        await sl<HealthRepository>().getLatestBundle(
                          forceRefresh: true,
                        );
                        await sl<WidgetSyncService>().syncToNativeWidgets();
                        await _checkHealthPermission();
                      } else {
                        await AppSettingsHelper.openHealthConnectSettings();
                      }
                    },
                    child: Text(
                      context.tr('home_allow_health'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopActivityVitals(
      BuildContext context,
      HealthOverviewEntity? overview,
      double totalBurned,
      ) {
    final bundle = overview?.bundle;
    final targetSteps = overview?.stepGoal ?? 10000;
    final steps = bundle?.steps ?? 0;
    final stepsProgress = targetSteps > 0 ? (steps / targetSteps) : 0.0;
    final stepsStr = steps > 0 ? _formatNumber(steps) : '--';
    final double distanceMeters =
    (bundle != null && bundle.distanceMeters > 0)
        ? bundle.distanceMeters
        : (steps * 0.762);
    final stepsCaption = steps > 0
        ? (_isPremium
        ? '${HealthCalculators.formatDistance(distanceMeters)} · ${(stepsProgress * 100).round()}%'
        : '${(stepsProgress * 100).round()}% of ${_formatNumber(targetSteps)}')
        : 'Tap to sync';

    final workoutBurned =
        overview?.todayWorkouts.fold<double>(
          0.0,
              (acc, w) => acc + w.calories,
        ) ??
            0.0;
    final burnedStr = totalBurned > 0
        ? HealthCalculators.formatCalories(totalBurned)
        : '--';
    final burnedCaption = totalBurned > 0
        ? (workoutBurned > 0
        ? '${HealthCalculators.formatCalories(workoutBurned)} workout kcal'
        : 'Active energy')
        : 'No activity yet';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          title: context.tr('health_overview_title'),
          actionLabel: context.tr('home_details'),
          onActionTap: () => context.go('/health'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: HomeVitalMiniCard(
                palette: HomeVitalPalette.steps,
                icon: Icons.directions_walk_rounded,
                label: 'Steps',
                value: stepsStr,
                progress: steps > 0 ? stepsProgress : 0,
                caption: stepsCaption,
                onTap: () async {
                  if (bundle == null || bundle.steps == 0) {
                    final hasPerm = await sl<HealthRepository>()
                        .hasPermissions();
                    if (!hasPerm) {
                      await sl<HealthRepository>().requestPermissions();
                    }
                    await sl<HealthRepository>().getLatestBundle(
                      forceRefresh: true,
                    );
                    if (!mounted) return;
                    setState(() {});
                  }
                  if (context.mounted) {
                    await context.push('/health/metric-detail?type=steps');
                  }
                },
              ),
            ),
            const SizedBox(width: HomeLayout.cardGap),
            Expanded(
              child: HomeVitalMiniCard(
                palette: HomeVitalPalette.burned,
                icon: Icons.local_fire_department_rounded,
                label: 'Burned',
                value: _isPremium ? burnedStr : 'Premium',
                unit: _isPremium && totalBurned > 0 ? 'kcal' : '',
                caption: _isPremium ? burnedCaption : 'Tap to unlock',
                isLocked: !_isPremium,
                onTap: () => context.push(
                  _isPremium
                      ? '/health/metric-detail?type=calories'
                      : '/settings/premium',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSurroundingsCard(BuildContext context) {
    return FutureBuilder<SurroundingsEntity?>(
      future: sl<SurroundingsRepository>().getSurroundingsData(),
      builder: (context, snapshot) {
        final surroundings = snapshot.data;
        if (surroundings == null) {
          return const SizedBox.shrink();
        }
        return HomeSurroundingsCard(
          surroundings: surroundings,
          onTap: () => context.push('/surroundings'),
        );
      },
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(AppSpacing.screenSide),
      child: Column(
        children: [
          SkeletonLoader(height: 250),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: SkeletonLoader(height: 82)),
              SizedBox(width: 10),
              Expanded(child: SkeletonLoader(height: 82)),
            ],
          ),
          SizedBox(height: 16),
          SkeletonLoader(height: 230),
          SizedBox(height: 16),
          SkeletonLoader(height: 170),
          SizedBox(height: 16),
          SkeletonLoader(height: 80),
        ],
      ),
    );
  }
}