import 'dart:async';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/utils/health_calculators.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:drift/drift.dart' as drift;
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/empty_state_widget.dart';
import 'package:bloomi/core/widgets/pastel_stat_card.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/core/widgets/step_target_sheet.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/pages/workout_editor_page.dart';
import 'package:bloomi/features/health/presentation/widgets/calories_in_out_card.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:bloomi/services/health/health_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

class HealthOverviewPage extends StatefulWidget {
  const HealthOverviewPage({super.key});

  @override
  State<HealthOverviewPage> createState() => _HealthOverviewPageState();
}

class _HealthOverviewPageState extends State<HealthOverviewPage>
    with WidgetsBindingObserver {
  late Stream<HealthOverviewEntity> _overviewStream;
  bool _hasHealthPermissions = false;
  bool _hasActivityPermission = false;
  bool _isHealthConnectSupported = true;
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _overviewStream = sl<HealthRepository>().watchHealthOverview();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _checkPermissions();
  }

  Future<void> _checkPremium() async {
    try {
      final prem = await sl<BillingService>().isPremium();
      if (mounted) setState(() => _isPremium = prem);
    } catch (_) {
      if (mounted) setState(() => _isPremium = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _checkPermissions();
      _checkPremium();
    }
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    try {
      final hasHealth = await sl<HealthService>().hasPermissions();
      final act = await Permission.activityRecognition.isGranted;
      final avail = await sl<HealthService>().checkHealthConnectAvailability();
      if (mounted) {
        setState(() {
          _hasHealthPermissions = hasHealth;
          _hasActivityPermission = act;
          _isHealthConnectSupported =
              avail != HealthConnectAvailability.unsupportedPlatform;
        });
      }
    } catch (_) {}
  }

  void _refresh() {
    setState(() {
      _overviewStream = sl<HealthRepository>().watchHealthOverview();
    });
  }

  String _formatNumber(int n) {
    return n.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  Future<void> _openStepTargetModal(
    BuildContext context,
    int currentGoal,
  ) async {
    await showStepTargetModal(
      context,
      currentTarget: currentGoal,
      onTargetSaved: (newTarget) async {
        await sl<HealthRepository>().updateStepTarget(newTarget);
        if (mounted) {
          _refresh();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          'Health Overview',
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 24,
            color: context.appInk,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: BloomiIconBadge(
              icon: CupertinoIcons.device_laptop,
              accent: context.isDarkMode
                  ? const Color(0xFFA78BFA)
                  : const Color(0xFF7C3AED),
              size: 36,
              iconSize: 17,
              borderRadius: 12,
            ),
            tooltip: context.tr('health_devices_hub'),
            onPressed: () => context.push('/health/devices'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              icon: BloomiIconBadge(
                icon: CupertinoIcons.plus,
                accent: context.isDarkMode
                    ? const Color(0xFF2DD4BF)
                    : const Color(0xFF0D9488),
                size: 36,
                iconSize: 18,
                borderRadius: 12,
              ),
              tooltip: context.tr('health_add_manual'),
              onPressed: () => context.push(
                _isPremium ? '/health/manual-body' : '/settings/premium',
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<HealthOverviewEntity>(
        stream: _overviewStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return Center(
              child: CircularProgressIndicator(color: context.appPrimaryStrong),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: EmptyStateWidget(
                message: 'Could not read health metrics: ${snapshot.error}',
                actionLabel: 'Retry',
                onActionPressed: _refresh,
              ),
            );
          }

          final data = snapshot.data;
          if (data == null) {
            return Center(
              child: CircularProgressIndicator(color: context.appPrimaryStrong),
            );
          }

          final bundle = data.bundle;
          final timeStr = DateFormat('h:mm a').format(bundle.lastUpdated);
          final double effectiveDistMeters = bundle.distanceMeters > 0
              ? bundle.distanceMeters
              : (bundle.steps * 0.762);
          final distComponents = HealthCalculators.getDistanceComponents(
            effectiveDistMeters,
          );

          // Calculate burned calories combining health sensors and manual logged workouts
          final workoutBurned = data.todayWorkouts.fold<double>(
            0.0,
            (acc, w) => acc + w.calories,
          );
          final manualWorkoutBurned = data.todayWorkouts
              .where((w) => !w.source.toLowerCase().contains('health connect'))
              .fold<double>(0.0, (acc, w) => acc + w.calories);
          final activityBurned = bundle.activeCalories;
          final totalBurned = activityBurned + manualWorkoutBurned;

          String burnedTrend;
          if (totalBurned > 0) {
            if (workoutBurned > 0 && activityBurned > 0) {
              burnedTrend =
                  '${HealthCalculators.formatCalories(workoutBurned)}w + ${HealthCalculators.formatCalories(activityBurned)}a';
            } else if (workoutBurned > 0) {
              burnedTrend =
                  '${HealthCalculators.formatCalories(workoutBurned)} kcal wkt';
            } else {
              burnedTrend = 'Active';
            }
          } else {
            burnedTrend = 'No activity';
          }

          // Extract latest body metrics
          final glucoseEntry = data.recentBodyEntries
              .where((e) => e.type == 'blood_glucose')
              .firstOrNull;
          final tempEntry = data.recentBodyEntries
              .where((e) => e.type == 'temperature')
              .firstOrNull;
          final waistEntry = data.recentBodyEntries
              .where((e) => e.type == 'waist')
              .firstOrNull;
          final hipEntry = data.recentBodyEntries
              .where((e) => e.type == 'hip')
              .firstOrNull;

          return RefreshIndicator(
            color: context.appPrimaryStrong,
            onRefresh: () async {
              await sl<HealthRepository>().getLatestBundle(forceRefresh: true);
              _refresh();
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                // Home-matched Pastel Hero Header Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: context.isDarkMode
                          ? const [Color(0xFF152924), Color(0xFF182430)]
                          : const [Color(0xFFEAF7F2), Color(0xFFECF6FD)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: context.isDarkMode
                          ? AppColors.darkMint.withAlpha(65)
                          : AppColors.mint.withAlpha(110),
                    ),
                    boxShadow: context.appCardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.mint.withAlpha(
                              context.isDarkMode ? 70 : 130,
                            ),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/images/home_hero_bloomi.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: AppColors.mintLight,
                            child: const Icon(
                              Icons.eco_rounded,
                              color: AppColors.mintDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Wellness Snapshot',
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                                height: 1.1,
                                color: context.appInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Wellness tracker only · Not a medical device.',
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: context.isDarkMode
                              ? const Color(0xFF1F3B34)
                              : Colors.white.withAlpha(220),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          CupertinoIcons.heart_fill,
                          size: 18,
                          color: context.isDarkMode
                              ? const Color(0xFFFB7185)
                              : const Color(0xFFE11D48),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Permission status warning banner if permissions are missing
                if (!_hasHealthPermissions && !_hasActivityPermission) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.isDarkMode
                          ? const Color(0xFFD97706).withAlpha(40)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                      border: Border.all(
                        color: context.isDarkMode
                            ? const Color(0xFFF59E0B).withAlpha(140)
                            : const Color(0xFFF59E0B).withAlpha(140),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle,
                              color: context.isDarkMode
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFD97706),
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Step & Health Permissions Not Granted',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: context.isDarkMode
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Permissions are required to sync steps, heart rate, and workouts. Tap below to manage permissions in settings.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.isDarkMode
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFF78350F),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            PillButton(
                              label: 'Manage Permissions',
                              icon: CupertinoIcons.shield,
                              height: 38,
                              variant: PillButtonVariant.primary,
                              onPressed: () =>
                                  context.push('/settings/permissions'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ] else if (!_isHealthConnectSupported) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sky.withAlpha(40),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                      border: Border.all(color: AppColors.sky.withAlpha(120)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.compass,
                          color: context.isDarkMode
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF0284C7),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Health Connect unavailable on this device · Tracking steps with hardware motion sensor.',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.isDarkMode
                                  ? const Color(0xFF7DD3FC)
                                  : const Color(0xFF0369A1),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Source & Sync Status Bar
                InkWell(
                  onTap: () => context.push('/health/devices'),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSpacing.cardRadius),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppSpacing.cardRadius),
                      ),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.arrow_2_circlepath,
                          size: 18,
                          color: context.appPrimaryStrong,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Source: ${bundle.stepsSourceLabel != 'Health Connect' ? bundle.stepsSourceLabel : bundle.primarySource} · Synced $timeStr',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.appSlate,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 20,
                          color: context.appSlate,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Section Header with Target Edit Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Activity & Vitals',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: context.appInk,
                      ),
                    ),
                    InkWell(
                      onTap: () => _openStepTargetModal(context, data.stepGoal),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: context.appSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.appPrimary.withAlpha(180),
                          ),
                          boxShadow: context.appCardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.pencil,
                              size: 14,
                              color: context.appPrimaryStrong,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Goal: ${_formatNumber(data.stepGoal)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.appPrimaryStrong,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Metrics Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 1.05,
                  children: [
                    // 1. Steps
                    PastelStatCard(
                      label: 'Steps',
                      value: bundle.steps.toString(),
                      unit: '/ ${_formatNumber(data.stepGoal)}',
                      icon: Icons.directions_walk_rounded,
                      animationMetricType: 'steps',
                      backgroundColor: const Color(0xFFE5F8F3),
                      trend: _isPremium
                          ? HealthCalculators.formatDistance(
                              effectiveDistMeters,
                            )
                          : 'Daily Goal',
                      onTap: () async {
                        if (bundle.steps == 0) {
                          final hasPerm = await sl<HealthRepository>()
                              .hasPermissions();
                          if (!hasPerm) {
                            await sl<HealthRepository>().requestPermissions();
                          }
                          await sl<HealthRepository>().getLatestBundle(
                            forceRefresh: true,
                          );
                          _refresh();
                        }
                        if (context.mounted) {
                          await context.push(
                            '/health/metric-detail?type=steps',
                          );
                        }
                      },
                    ),

                    // 2. Heart Rate
                    PastelStatCard(
                      label: 'Heart Rate',
                      value: bundle.heartRate > 0
                          ? bundle.heartRate.toInt().toString()
                          : '--',
                      unit: 'BPM',
                      icon: Icons.favorite_rounded,
                      animationMetricType: 'heart_rate',
                      backgroundColor: const Color(0xFFFFEAF0),
                      trend: bundle.minHeartRate > 0
                          ? '${bundle.minHeartRate.toInt()}-${bundle.maxHeartRate.toInt()} bpm'
                          : '~${bundle.restingHeartRate.toInt()} bpm',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/metric-detail?type=heart_rate'
                            : '/settings/premium',
                      ),
                    ),

                    // 3. Sleep
                    PastelStatCard(
                      label: 'Sleep',
                      value: bundle.sleepDuration.inMinutes > 0
                          ? '${bundle.sleepDuration.inHours}h ${bundle.sleepDuration.inMinutes % 60}m'
                          : '--',
                      unit: '',
                      icon: Icons.bedtime_rounded,
                      animationMetricType: 'sleep',
                      backgroundColor: const Color(0xFFF1ECFF),
                      trend: bundle.sleepDuration.inMinutes > 0
                          ? 'Recorded'
                          : 'No data yet',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/sleep-detail'
                            : '/settings/premium',
                      ),
                    ),

                    // 4. SpO2 Blood Oxygen
                    PastelStatCard(
                      label: 'Blood Oxygen',
                      value: bundle.spo2Percentage > 0
                          ? '${bundle.spo2Percentage.toStringAsFixed(0)}%'
                          : '--',
                      unit: '',
                      icon: Icons.bloodtype_rounded,
                      animationMetricType: 'spo2',
                      backgroundColor: const Color(0xFFE3F3FD),
                      trend: bundle.spo2Percentage > 0
                          ? 'Healthy Range'
                          : 'No reading',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/metric-detail?type=spo2'
                            : '/settings/premium',
                      ),
                    ),

                    // 5. Active & Workout Burned Calories
                    PastelStatCard(
                      label: 'Burned',
                      value: totalBurned > 0
                          ? HealthCalculators.formatCalories(totalBurned)
                          : '--',
                      unit: totalBurned > 0 ? 'kcal' : '',
                      icon: Icons.local_fire_department_rounded,
                      animationMetricType: 'burned',
                      backgroundColor: const Color(0xFFFFF0E4),
                      trend: burnedTrend,
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/metric-detail?type=calories'
                            : '/settings/premium',
                      ),
                    ),

                    // 6. Weight & BMI
                    PastelStatCard(
                      label: 'Weight',
                      value: data.latestWeightKg > 0
                          ? data.latestWeightKg.toStringAsFixed(1)
                          : '--',
                      unit: data.latestWeightKg > 0 ? 'kg' : '',
                      icon: Icons.monitor_weight_rounded,
                      animationMetricType: 'weight',
                      backgroundColor: const Color(0xFFE5F8F3),
                      trend: data.latestWeightKg > 0
                          ? 'Recorded'
                          : 'Tap to log',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/weight-body'
                            : '/settings/premium',
                      ),
                    ),

                    // 7. Blood Pressure
                    PastelStatCard(
                      label: 'Blood Pressure',
                      value:
                          data.latestSystolicBp != null &&
                              data.latestDiastolicBp != null
                          ? '${data.latestSystolicBp!.toInt()}/${data.latestDiastolicBp!.toInt()}'
                          : '--/--',
                      unit: data.latestSystolicBp != null ? 'mmHg' : '',
                      icon: Icons.monitor_heart_rounded,
                      animationMetricType: 'blood_pressure',
                      backgroundColor: const Color(0xFFFFEAF0),
                      trend: data.latestSystolicBp != null
                          ? 'Recorded'
                          : 'Tap to log',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/metric-detail?type=blood_pressure'
                            : '/settings/premium',
                      ),
                    ),

                    // 8. Distance
                    PastelStatCard(
                      label: 'Distance',
                      value: distComponents.value,
                      unit: distComponents.unit,
                      icon: Icons.route_rounded,
                      animationMetricType: 'distance',
                      backgroundColor: const Color(0xFFE3F3FD),
                      trend: 'Total movement',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/metric-detail?type=distance'
                            : '/settings/premium',
                      ),
                    ),

                    // 9. Blood Glucose
                    PastelStatCard(
                      label: 'Blood Glucose',
                      value: glucoseEntry != null
                          ? glucoseEntry.value.toStringAsFixed(0)
                          : '--',
                      unit: glucoseEntry != null ? glucoseEntry.unit : '',
                      icon: Icons.water_drop_rounded,
                      backgroundColor: const Color(0xFFE5F8F3),
                      trend: glucoseEntry != null
                          ? DateFormat(
                              'MMM d, h:mm a',
                            ).format(glucoseEntry.measuredAt)
                          : 'Tap to log',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/manual-body?type=sugar'
                            : '/settings/premium',
                      ),
                    ),

                    // 10. Temperature
                    PastelStatCard(
                      label: 'Temperature',
                      value: tempEntry != null
                          ? tempEntry.value.toStringAsFixed(1)
                          : '--',
                      unit: tempEntry != null ? tempEntry.unit : '',
                      icon: Icons.thermostat_rounded,
                      backgroundColor: const Color(0xFFFFF0E4),
                      trend: tempEntry != null
                          ? DateFormat(
                              'MMM d, h:mm a',
                            ).format(tempEntry.measuredAt)
                          : 'Tap to log',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/manual-body?type=temp'
                            : '/settings/premium',
                      ),
                    ),

                    // 11. Waist & Hip
                    PastelStatCard(
                      label: 'Waist / Hip',
                      value: (waistEntry != null || hipEntry != null)
                          ? '${waistEntry?.value.toInt() ?? '--'}/${hipEntry?.value.toInt() ?? '--'}'
                          : '--/--',
                      unit: 'cm',
                      icon: Icons.straighten_rounded,
                      backgroundColor: const Color(0xFFFFF8E1),
                      trend: waistEntry != null
                          ? DateFormat(
                              'MMM d, h:mm a',
                            ).format(waistEntry.measuredAt)
                          : 'Tap to log',
                      isLocked: !_isPremium,
                      onTap: () => context.push(
                        _isPremium
                            ? '/health/manual-body?type=circumference'
                            : '/settings/premium',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Calories In vs Out - Daily Insights & 7-Day Trend
                CaloriesInOutCard(
                  onBurnedTap: () =>
                      context.push('/health/metric-detail?type=calories'),
                  onIntakeTap: () => context.push('/food'),
                ),
                const SizedBox(height: AppSpacing.md),

                // Workouts Section
                if (!_isPremium)
                  PremiumLockedTile(
                    title: "Today's Workouts",
                    subtitle:
                        'Log workouts, sets & active burn with Bloomi Premium.',
                    onTap: () => context.push('/settings/premium'),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppSpacing.cardRadius),
                      ),
                      boxShadow: context.appCardShadow,
                    ),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.clock_fill,
                                color: context.appInk,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Today's Workouts",
                                style: TextStyle(
                                  fontFamily: 'Baloo 2',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: context.appInk,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => context.push('/health/workout'),
                            child: Text(
                              context.tr('home_view_all'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (data.todayWorkouts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            'No workouts logged today yet.',
                            style: TextStyle(
                              color: context.appSlate,
                              fontSize: 13,
                            ),
                          ),
                        )
                      else
                        ...data.todayWorkouts.map(
                          (w) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.lilac.withAlpha(
                                  context.isDarkMode ? 80 : 255,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CupertinoIcons.bolt_fill,
                                color: context.appInk,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              w.type,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: context.appInk,
                              ),
                            ),
                            subtitle: Text(
                              '${w.durationMinutes} mins · ${HealthCalculators.formatCalories(w.calories)} kcal burned · ${w.source}',
                              style: TextStyle(color: context.appSlate),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    CupertinoIcons.pencil,
                                    color: context.isDarkMode
                                        ? AppColors.darkMint
                                        : AppColors.mintDark,
                                    size: 18,
                                  ),
                                  tooltip: context.tr('edit'),
                                  onPressed: () {
                                    Navigator.of(context).push<void>(
                                      CupertinoPageRoute<void>(
                                        builder: (_) => WorkoutEditorPage(
                                          existingWorkout: w,
                                          onSaved: _refresh,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: Icon(
                                    CupertinoIcons.trash,
                                    color: context.appSlate,
                                    size: 18,
                                  ),
                                  tooltip: context.tr('delete'),
                                  onPressed: () async {
                                    final confirmed =
                                        await showCupertinoDialog<bool>(
                                          context: context,
                                          builder: (ctx) => CupertinoAlertDialog(
                                            title: Text(
                                              '${context.tr('delete')}?',
                                            ),
                                            content: Text(
                                              'Are you sure you want to delete "${w.type}" (${w.durationMinutes} mins)?',
                                            ),
                                            actions: [
                                              CupertinoDialogAction(
                                                isDefaultAction: true,
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: Text(
                                                  context.tr('cancel'),
                                                ),
                                              ),
                                              CupertinoDialogAction(
                                                isDestructiveAction: true,
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: Text(
                                                  context.tr('delete'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                    if (confirmed == true) {
                                      await sl<HealthRepository>()
                                          .softDeleteWorkoutLog(w.id);
                                      _refresh();
                                      if (context.mounted) {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        messenger.hideCurrentSnackBar();
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Deleted "${w.type}" workout',
                                            ),
                                            duration: const Duration(
                                              seconds: 4,
                                            ),
                                            action: SnackBarAction(
                                              label: 'Undo',
                                              textColor: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              onPressed: () async {
                                                final db = sl<AppDatabase>();
                                                await (db.update(db.workoutLogs)
                                                      ..where(
                                                        (tbl) =>
                                                            tbl.id.equals(w.id),
                                                      ))
                                                    .write(
                                                      const WorkoutLogsCompanion(
                                                        deleted: drift.Value(
                                                          false,
                                                        ),
                                                      ),
                                                    );
                                                _refresh();
                                              },
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.of(context).push<void>(
                                CupertinoPageRoute<void>(
                                  builder: (_) => WorkoutEditorPage(
                                    existingWorkout: w,
                                    onSaved: _refresh,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Quick Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: _isPremium
                            ? 'Manual Body Entry'
                            : 'Manual Body Entry 🔒',
                        icon: CupertinoIcons.square_pencil,
                        variant: PillButtonVariant.secondary,
                        onPressed: () => context.push(
                          _isPremium
                              ? '/health/manual-body'
                              : '/settings/premium',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PillButton(
                        label: 'Connect Watch',
                        icon: CupertinoIcons.radiowaves_right,
                        variant: PillButtonVariant.primary,
                        onPressed: () => context.push('/health/devices'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }
}
