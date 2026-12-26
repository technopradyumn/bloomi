import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/utils/health_calculators.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/core/widgets/step_target_sheet.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/widgets/activity_vital_detail_view.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class MetricDetailPage extends StatefulWidget {
  final String metricType;

  const MetricDetailPage({super.key, this.metricType = 'steps'});

  @override
  State<MetricDetailPage> createState() => _MetricDetailPageState();
}

class _MetricDetailPageState extends State<MetricDetailPage> {
  HealthDataBundleEntity? _bundle;
  VitalTimeRange _selectedRange = VitalTimeRange.day;
  final Map<VitalTimeRange, MetricRangeData> _rangeCache = {};
  bool _isLoadingInitial = true;
  bool _isLoadingRange = false;
  bool _isPremium = false;
  int _stepTarget = 10000;
  StreamSubscription<bool>? _premiumSub;

  bool get _isStepsMetric => widget.metricType.toLowerCase() == 'steps';

  @override
  void initState() {
    super.initState();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _loadData();
  }

  @override
  void didUpdateWidget(covariant MetricDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.metricType != widget.metricType) {
      _selectedRange = VitalTimeRange.day;
      _rangeCache.clear();
      _isLoadingInitial = true;
      _isLoadingRange = false;
      _loadData();
    }
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    super.dispose();
  }

  Future<void> _checkPremium() async {
    try {
      final prem = await sl<BillingService>().isPremium();
      if (mounted) setState(() => _isPremium = prem);
    } catch (_) {
      if (mounted) setState(() => _isPremium = false);
    }
  }

  HealthMetricTimeRange _toRepoRange(VitalTimeRange range) {
    switch (range) {
      case VitalTimeRange.day:
        return HealthMetricTimeRange.day;
      case VitalTimeRange.week:
        return HealthMetricTimeRange.week;
      case VitalTimeRange.month:
        return HealthMetricTimeRange.month;
      case VitalTimeRange.year:
        return HealthMetricTimeRange.year;
    }
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (forceRefresh) _rangeCache.clear();
    try {
      final repo = sl<HealthRepository>();
      final b = await repo.getLatestBundle(forceRefresh: forceRefresh);
      final target = await repo.getStepTarget();
      final rangeData = await repo.getMetricRangeData(
        metricType: widget.metricType,
        range: _toRepoRange(_selectedRange),
      );
      if (mounted) {
        setState(() {
          _bundle = b;
          _stepTarget = target;
          _rangeCache[_selectedRange] = rangeData;
          _isLoadingInitial = false;
          _isLoadingRange = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingInitial = false;
          _isLoadingRange = false;
        });
      }
    }
  }

  Future<void> _onRangeChanged(VitalTimeRange newRange) async {
    setState(() {
      _selectedRange = newRange;
      _isLoadingRange = !_rangeCache.containsKey(newRange);
    });
    if (_rangeCache.containsKey(newRange)) return;

    try {
      final data = await sl<HealthRepository>().getMetricRangeData(
        metricType: widget.metricType,
        range: _toRepoRange(newRange),
      );
      if (mounted) {
        setState(() {
          _rangeCache[newRange] = data;
          _isLoadingRange = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingRange = false);
    }
  }

  Future<void> _openStepTargetModal() async {
    await showStepTargetModal(
      context,
      currentTarget: _stepTarget,
      onTargetSaved: (newTarget) async {
        await sl<HealthRepository>().updateStepTarget(newTarget);
        if (mounted) {
          setState(() => _stepTarget = newTarget);
        }
      },
    );
  }

  String _formatInt(int n) {
    return n.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  String _formatDurationFromMinutes(int totalMinutes) {
    if (totalMinutes <= 0) return '0m';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  String _rangeTag(VitalTimeRange r) {
    switch (r) {
      case VitalTimeRange.day:
        return '';
      case VitalTimeRange.week:
        return ' (7d)';
      case VitalTimeRange.month:
        return ' (30d)';
      case VitalTimeRange.year:
        return ' (1y)';
    }
  }

  (String deltaText, bool isPositive, String? suffixOverride) _computeDelta({
    required double current,
    required double previous,
    required VitalTimeRange range,
    double? fallbackGoal,
  }) {
    if (previous > 0) {
      final pct = (((current - previous) / previous) * 100).round();
      return ('${pct.abs()}%', pct >= 0, null);
    }
    if (range == VitalTimeRange.day && fallbackGoal != null && fallbackGoal > 0) {
      final pct = ((current / fallbackGoal) * 100).round().clamp(0, 200);
      return ('$pct%', current > 0, 'of daily goal');
    }
    return (current > 0 ? 'Active' : '0%', current > 0, range.comparisonText);
  }

  String _screenTitle() {
    switch (widget.metricType.toLowerCase()) {
      case 'heart_rate':
        return 'Heart Rate';
      case 'spo2':
        return 'Blood Oxygen';
      case 'calories':
        return 'Active Calories';
      case 'distance':
        return 'Distance';
      case 'blood_pressure':
        return 'Blood Pressure';
      case 'steps':
      default:
        return 'Steps';
    }
  }

  IconData _metricIcon(String metric) {
    switch (metric) {
      case 'heart_rate':
        return Icons.favorite_rounded;
      case 'spo2':
        return Icons.bloodtype_rounded;
      case 'calories':
        return Icons.local_fire_department_rounded;
      case 'distance':
        return Icons.route_rounded;
      case 'blood_pressure':
        return Icons.monitor_heart_rounded;
      case 'steps':
      default:
        return Icons.directions_walk_rounded;
    }
  }

  IconData _topRightActionIcon(String metric) {
    switch (metric) {
      case 'steps':
      case 'distance':
        return Icons.tune_rounded;
      case 'calories':
        return Icons.fitness_center_rounded;
      case 'blood_pressure':
        return Icons.add_circle_outline_rounded;
      case 'heart_rate':
      case 'spo2':
      default:
        return Icons.watch_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _screenTitle();
    final metricKey = widget.metricType.toLowerCase();
    final featureIcon = _metricIcon(metricKey);
    final primaryStrong = context.appPrimaryStrong;

    if (!_isStepsMetric && !_isPremium) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          backgroundColor: context.appBackground,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(CupertinoIcons.chevron_back, color: context.appInk),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 20,
              color: context.appInk,
            ),
          ),
        ),
        body: PremiumLockView(
          icon: featureIcon,
          title: '$title Insights 🔒',
          description:
              'Upgrade to Bloomi Premium to unlock detailed charts, daily ranges, vitals stats, and personalized insights for $title.',
          benefits: const [
            (
              CupertinoIcons.chart_bar_fill,
              'Interactive Day, Week, Month & Year trends',
            ),
            (
              CupertinoIcons.waveform_path_ecg,
              'Full heart rate, SpO2, BP, sleep & burn stats',
            ),
            (
              CupertinoIcons.sparkles,
              'Smart progress insights & personalized targets',
            ),
          ],
          onUnlock: () => context.push('/settings/premium'),
        ),
      );
    }

    if (_isLoadingInitial) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          backgroundColor: context.appBackground,
          elevation: 0,
          centerTitle: true,
          title: Text(title, style: TextStyle(color: context.appInk)),
        ),
        body: Center(
          child: CircularProgressIndicator(color: primaryStrong),
        ),
      );
    }

    final b = _bundle;
    final rangeData = _rangeCache[_selectedRange];
    final metric = widget.metricType.toLowerCase();
    final tag = _rangeTag(_selectedRange);

    late final String heroValue;
    late final String unit;
    late final String deltaText;
    late final bool isPositiveDelta;
    String? suffixOverride;
    late final List<double> series;
    late final List<String> axisLabels;
    late final List<VitalStatTileData> stats;
    late final String insightTitle;
    late final String insightSubtitle;
    VoidCallback? onInsightTap;
    VoidCallback? onTopRightTap;

    final int stepsVal = (rangeData?.primaryValue ?? (b?.steps ?? 0).toDouble())
        .round();
    final double distMeters =
        rangeData?.distanceMeters ??
        ((b != null && b.distanceMeters > 0)
            ? b.distanceMeters
            : (stepsVal * 0.762));
    final double totalKcal =
        rangeData?.caloriesBurned ??
        ((b?.activeCalories ?? 0.0) > 0
            ? b!.activeCalories
            : stepsVal * 0.04);
    final int activeMinutes =
        rangeData?.activeMinutes ?? (stepsVal / 115).round();

    series = rangeData?.buckets ?? List<double>.filled(24, 0.0);
    axisLabels =
        rangeData?.axisLabels ?? const ['12AM', '6AM', '12PM', '6PM', '12AM'];

    switch (metric) {
      case 'calories':
        final burned = rangeData?.primaryValue ?? totalKcal;
        final activeOnly = rangeData?.caloriesBurned ?? (b?.activeCalories ?? 0.0);
        final workoutOnly = rangeData?.workoutCalories ?? 0.0;
        heroValue = HealthCalculators.formatCalories(burned);
        unit = 'kcal$tag';
        final d = _computeDelta(
          current: burned,
          previous: rangeData?.previousPrimaryValue ?? 0.0,
          range: _selectedRange,
          fallbackGoal: 500,
        );
        deltaText = d.$1;
        isPositiveDelta = d.$2;
        suffixOverride = d.$3;
        stats = [
          VitalStatTileData(
            icon: Icons.local_fire_department_rounded,
            value: '${HealthCalculators.formatCalories(activeOnly)} kcal',
            label: 'Active Energy',
          ),
          VitalStatTileData(
            icon: Icons.fitness_center_rounded,
            value: '${HealthCalculators.formatCalories(workoutOnly)} kcal',
            label: 'Workouts',
          ),
          VitalStatTileData(
            icon: Icons.timer_outlined,
            value: _formatDurationFromMinutes(activeMinutes),
            label: 'Active Time',
          ),
        ];
        insightTitle = burned >= 300
            ? "You're burning strong!"
            : burned > 0
            ? "You're on track!"
            : 'Start moving today!';
        insightSubtitle = _selectedRange == VitalTimeRange.day
            ? 'Active burn combines movement and logged workouts.'
            : 'Total burned across ${rangeData?.activeDays ?? 0} active days in this period.';
        onInsightTap = () => context.push('/health/workout');
        onTopRightTap = () => context.push('/health/workout');
        break;

      case 'heart_rate':
        final avgHr = rangeData?.avgValue ?? (b?.heartRate ?? 0.0);
        final minHr = rangeData?.minValue ?? (b?.minHeartRate ?? 0.0);
        final maxHr = rangeData?.maxValue ?? (b?.maxHeartRate ?? 0.0);
        final resting = (b?.restingHeartRate ?? 0.0) > 0
            ? b!.restingHeartRate
            : avgHr;
        heroValue = avgHr > 0 ? avgHr.round().toString() : '--';
        unit = 'BPM${_selectedRange == VitalTimeRange.day ? '' : ' avg'}';
        final d = _computeDelta(
          current: avgHr,
          previous: resting > 0 && avgHr > 0 ? resting : 0.0,
          range: _selectedRange,
        );
        deltaText = avgHr > 0 ? d.$1 : '0%';
        isPositiveDelta = d.$2;
        suffixOverride = resting > 0 && avgHr > 0 ? 'vs resting' : null;
        stats = [
          VitalStatTileData(
            icon: Icons.favorite_border_rounded,
            value: resting > 0 ? '${resting.round()} bpm' : '--',
            label: 'Resting',
          ),
          VitalStatTileData(
            icon: Icons.arrow_downward_rounded,
            value: minHr > 0 ? '${minHr.round()} bpm' : '--',
            label: 'Minimum',
          ),
          VitalStatTileData(
            icon: Icons.monitor_heart_rounded,
            value: maxHr > 0 ? '${maxHr.round()} bpm' : '--',
            label: 'Peak',
          ),
        ];
        insightTitle = avgHr > 0
            ? (avgHr <= 90 ? 'Healthy heart rhythm!' : 'Elevated pulse recorded')
            : 'No heart rate synced';
        insightSubtitle = avgHr > 0
            ? 'Normal adult resting heart rate typically sits at 60–100 BPM.'
            : 'Wear your smartwatch or connect Health Connect to sync BPM.';
        onInsightTap = () => context.push('/health/devices');
        onTopRightTap = () => context.push('/health/devices');
        break;

      case 'spo2':
        final avgSpo2 = rangeData?.avgValue ?? (b?.spo2Percentage ?? 0.0);
        final minSpo2 = rangeData?.minValue ?? avgSpo2;
        heroValue = avgSpo2 > 0 ? avgSpo2.toStringAsFixed(0) : '--';
        unit = '%${_selectedRange == VitalTimeRange.day ? '' : ' avg'}';
        deltaText = avgSpo2 > 0 ? 'Normal' : '0%';
        isPositiveDelta = avgSpo2 >= 95;
        suffixOverride = 'saturation';
        stats = [
          VitalStatTileData(
            icon: Icons.bloodtype_rounded,
            value: avgSpo2 > 0 ? '${avgSpo2.toStringAsFixed(0)}%' : '--',
            label: 'Average',
          ),
          VitalStatTileData(
            icon: Icons.arrow_downward_rounded,
            value: minSpo2 > 0 ? '${minSpo2.toStringAsFixed(0)}%' : '--',
            label: 'Lowest',
          ),
          VitalStatTileData(
            icon: Icons.verified_outlined,
            value: avgSpo2 >= 95 ? 'Normal' : (avgSpo2 > 0 ? 'Low' : '--'),
            label: 'Range',
          ),
        ];
        insightTitle = avgSpo2 >= 95
            ? 'Oxygen levels optimal!'
            : avgSpo2 > 0
            ? 'Check SpO2 sensor fit'
            : 'No SpO2 reading yet';
        insightSubtitle =
            'Typical healthy blood oxygen saturation is between 95% and 100%.';
        onInsightTap = () => context.push('/health/devices');
        onTopRightTap = () => context.push('/health/devices');
        break;

      case 'distance':
        final distM = rangeData?.primaryValue ?? distMeters;
        final isMeters = distM > 0 && distM < 1000;
        final distDisplay = isMeters
            ? distM.round().toString()
            : (distM / 1000.0).toStringAsFixed(1);
        final distUnit = '${isMeters ? 'm' : 'km'}$tag';
        heroValue = distM > 0 ? distDisplay : '0.0';
        unit = distUnit;
        final d = _computeDelta(
          current: distM,
          previous: rangeData?.previousPrimaryValue ?? 0.0,
          range: _selectedRange,
          fallbackGoal: 7000,
        );
        deltaText = d.$1;
        isPositiveDelta = d.$2;
        suffixOverride = d.$3;
        final totalPeriodSteps = (distM / 0.762).round();
        stats = [
          VitalStatTileData(
            icon: Icons.directions_walk_rounded,
            value: _formatInt(totalPeriodSteps),
            label: 'Est. Steps',
          ),
          VitalStatTileData(
            icon: Icons.local_fire_department_rounded,
            value: '${HealthCalculators.formatCalories(totalKcal)} kcal',
            label: 'Calories',
          ),
          VitalStatTileData(
            icon: Icons.timer_outlined,
            value: _formatDurationFromMinutes(activeMinutes),
            label: 'Active Time',
          ),
        ];
        insightTitle = distM >= 5000
            ? "You're covering great distance!"
            : distM > 0
            ? "You're on track!"
            : 'Take a short walk today!';
        insightSubtitle =
            'Total distance tracked across ${_selectedRange == VitalTimeRange.day ? 'today' : '${rangeData?.activeDays ?? 0} active days'}.';
        onInsightTap = _openStepTargetModal;
        onTopRightTap = _openStepTargetModal;
        break;

      case 'blood_pressure':
        final sys = rangeData?.primaryValue ?? (b?.systolicBp ?? 0.0);
        final dia = (rangeData?.secondaryValue ?? 0.0) > 0
            ? rangeData!.secondaryValue
            : (b?.diastolicBp ?? 0.0);
        heroValue = (sys > 0 && dia > 0)
            ? '${sys.round()}/${dia.round()}'
            : '--/--';
        unit = 'mmHg$tag';
        deltaText = sys > 0 ? (sys <= 125 ? 'Optimal' : 'Elevated') : '0%';
        isPositiveDelta = sys <= 125;
        suffixOverride = 'range';
        stats = [
          VitalStatTileData(
            icon: Icons.arrow_upward_rounded,
            value: sys > 0 ? '${sys.round()} mmHg' : '--',
            label: 'Systolic',
          ),
          VitalStatTileData(
            icon: Icons.arrow_downward_rounded,
            value: dia > 0 ? '${dia.round()} mmHg' : '--',
            label: 'Diastolic',
          ),
          VitalStatTileData(
            icon: Icons.verified_outlined,
            value: sys == 0
                ? '--'
                : (sys <= 120 && dia <= 80 ? 'Optimal' : 'Monitor'),
            label: 'Status',
          ),
        ];
        insightTitle = sys > 0
            ? (sys <= 125 && dia <= 85
                  ? 'Blood pressure in normal range!'
                  : 'Elevated reading noted')
            : 'Log a Blood Pressure reading';
        insightSubtitle =
            'Tap to record a manual blood pressure check anytime.';
        onInsightTap = () => context.push('/health/manual-body?type=bp');
        onTopRightTap = () => context.push('/health/manual-body?type=bp');
        break;

      case 'steps':
      default:
        final distKmText = distMeters >= 1000
            ? '${(distMeters / 1000.0).toStringAsFixed(1)} km'
            : '${distMeters.round()} m';
        final dailyAvgSteps = (rangeData?.avgValue ?? stepsVal.toDouble()).round();
        final d = _computeDelta(
          current: stepsVal.toDouble(),
          previous: rangeData?.previousPrimaryValue ?? 0.0,
          range: _selectedRange,
          fallbackGoal: _stepTarget.toDouble(),
        );

        heroValue = _formatInt(stepsVal);
        unit = 'Steps$tag';
        deltaText = d.$1;
        isPositiveDelta = d.$2;
        suffixOverride = d.$3;

        stats = _selectedRange == VitalTimeRange.day
            ? [
                VitalStatTileData(
                  icon: Icons.route_rounded,
                  value: distKmText,
                  label: 'Distance',
                ),
                VitalStatTileData(
                  icon: Icons.local_fire_department_rounded,
                  value: '${HealthCalculators.formatCalories(totalKcal)} kcal',
                  label: 'Calories',
                ),
                VitalStatTileData(
                  icon: Icons.timer_outlined,
                  value: _formatDurationFromMinutes(activeMinutes),
                  label: 'Active Time',
                ),
              ]
            : [
                VitalStatTileData(
                  icon: Icons.directions_walk_rounded,
                  value: _formatInt(dailyAvgSteps),
                  label: _selectedRange == VitalTimeRange.year
                      ? 'Avg / Month'
                      : 'Daily Avg',
                ),
                VitalStatTileData(
                  icon: Icons.route_rounded,
                  value: distKmText,
                  label: 'Distance',
                ),
                VitalStatTileData(
                  icon: Icons.local_fire_department_rounded,
                  value: '${HealthCalculators.formatCalories(totalKcal)} kcal',
                  label: 'Calories',
                ),
              ];

        insightTitle = _selectedRange == VitalTimeRange.day
            ? (stepsVal >= _stepTarget
                  ? 'Daily step goal reached!'
                  : "You're on track!")
            : '${_formatInt(stepsVal)} steps${_rangeTag(_selectedRange)}';
        insightSubtitle = _selectedRange == VitalTimeRange.day
            ? (stepsVal >= _stepTarget
                  ? 'Amazing consistency! You crossed ${_formatInt(_stepTarget)} steps today.'
                  : 'Keep going to reach your ${_formatInt(_stepTarget)} daily goal.')
            : 'Tracked across ${rangeData?.activeDays ?? 0} active ${_selectedRange == VitalTimeRange.year ? 'months' : 'days'} (${_formatDurationFromMinutes(activeMinutes)} active).';
        onInsightTap = _openStepTargetModal;
        onTopRightTap = _openStepTargetModal;
        break;
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appBackground,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(CupertinoIcons.chevron_back, color: context.appInk),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: context.appInk,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _topRightActionIcon(metric),
              color: primaryStrong,
              size: 22,
            ),
            tooltip: _isStepsMetric ? 'Edit Step Goal' : 'Log or Refresh',
            onPressed: onTopRightTap,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: primaryStrong,
        onRefresh: () => _loadData(forceRefresh: true),
        child: ActivityVitalDetailView(
          heroValue: heroValue,
          unit: unit,
          deltaPercentText: deltaText,
          isPositiveDelta: isPositiveDelta,
          comparisonSuffixOverride: suffixOverride,
          metricIcon: featureIcon,
          series: series,
          axisLabels: axisLabels,
          selectedRange: _selectedRange,
          onRangeChanged: _onRangeChanged,
          isLoading: _isLoadingRange,
          stats: stats,
          insightTitle: insightTitle,
          insightSubtitle: insightSubtitle,
          onInsightTap: onInsightTap,
          footerWidgets: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.appBorderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.sensors_rounded,
                    size: 16,
                    color: primaryStrong,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Source: ${b?.primarySource ?? 'Health Connect'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.appSlate,
                      ),
                    ),
                  ),
                  if (_isStepsMetric)
                    Text(
                      'Goal: ${_formatInt(_stepTarget)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primaryStrong,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
