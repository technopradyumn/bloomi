import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/widgets/activity_vital_detail_view.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class SleepDetailPage extends StatefulWidget {
  const SleepDetailPage({super.key});

  @override
  State<SleepDetailPage> createState() => _SleepDetailPageState();
}

class _SleepDetailPageState extends State<SleepDetailPage> {
  HealthDataBundleEntity? _bundle;
  VitalTimeRange _selectedRange = VitalTimeRange.day;
  final Map<VitalTimeRange, MetricRangeData> _rangeCache = {};
  bool _isLoading = true;
  bool _isLoadingRange = false;
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _loadSleepData();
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

  Future<void> _loadSleepData({bool forceRefresh = false}) async {
    if (forceRefresh) _rangeCache.clear();
    try {
      final repo = sl<HealthRepository>();
      final bundle = await repo.getLatestBundle(forceRefresh: forceRefresh);
      final rangeData = await repo.getMetricRangeData(
        metricType: 'sleep',
        range: _toRepoRange(_selectedRange),
      );
      if (mounted) {
        setState(() {
          _bundle = bundle;
          _rangeCache[_selectedRange] = rangeData;
          _isLoading = false;
          _isLoadingRange = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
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
        metricType: 'sleep',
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

  String _formatDuration(int totalMinutes) {
    if (totalMinutes <= 0) return '0m';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final primaryStrong = context.appPrimaryStrong;

    if (!_isPremium) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: _buildAppBar(context),
        body: PremiumLockView(
          icon: Icons.bedtime_rounded,
          title: 'Sleep Insights 🔒',
          description:
              'Upgrade to Bloomi Premium to unlock sleep score trends, deep & REM stages, and nightly recovery insights.',
          benefits: const [
            (
              Icons.nights_stay_rounded,
              'Deep, REM & Light sleep stage tracking',
            ),
            (
              Icons.bar_chart_rounded,
              'Day, Week, Month & Year sleep duration trends',
            ),
            (
              Icons.auto_awesome_rounded,
              'Actionable bedtime & recovery insights',
            ),
          ],
          onUnlock: () => context.push('/settings/premium'),
        ),
      );
    }

    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.appBackground,
        appBar: _buildAppBar(context),
        body: Center(
          child: CircularProgressIndicator(color: primaryStrong),
        ),
      );
    }

    final bundle = _bundle;
    final rangeData = _rangeCache[_selectedRange];
    final totalDuration = bundle?.sleepDuration ?? Duration.zero;
    final hasTodayData = totalDuration.inMinutes > 0;

    final double displayHours =
        rangeData?.primaryValue ?? (totalDuration.inMinutes / 60.0);
    final int displayMinutes = (displayHours * 60).round();
    final hasRangeData = displayMinutes > 0;
    final sleepScore = hasRangeData
        ? ((displayHours / 8.0) * 100).clamp(20, 99).toInt()
        : 0;

    final timeFmt = DateFormat('h:mm a');
    final bedtimeStr = bundle?.sleepBedtime != null
        ? timeFmt.format(bundle!.sleepBedtime!)
        : '--';
    final wakeTimeStr = bundle?.sleepWakeTime != null
        ? timeFmt.format(bundle!.sleepWakeTime!)
        : '--';

    final deepMinutes = bundle?.sleepStages['deep']?.inMinutes ??
        (hasTodayData ? (totalDuration.inMinutes * 0.22).round() : 0);
    final remMinutes = bundle?.sleepStages['rem']?.inMinutes ??
        (hasTodayData ? (totalDuration.inMinutes * 0.20).round() : 0);
    final lightMinutes = bundle?.sleepStages['light']?.inMinutes ??
        (hasTodayData ? (totalDuration.inMinutes * 0.50).round() : 0);
    final awakeMinutes = bundle?.sleepStages['awake']?.inMinutes ??
        (hasTodayData ? (totalDuration.inMinutes * 0.08).round() : 0);
    final totalStageMinutes =
        deepMinutes + remMinutes + lightMinutes + awakeMinutes;

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: _buildAppBar(context),
      body: RefreshIndicator(
        color: primaryStrong,
        onRefresh: () => _loadSleepData(forceRefresh: true),
        child: ActivityVitalDetailView(
          heroValue: hasRangeData ? _formatDuration(displayMinutes) : '0h 0m',
          unit: _selectedRange == VitalTimeRange.day ? 'Sleep' : 'Avg / night',
          deltaPercentText: hasRangeData ? '$sleepScore%' : '0%',
          isPositiveDelta: displayHours >= 6.5,
          comparisonSuffixOverride: 'sleep score',
          metricIcon: Icons.bedtime_rounded,
          series: rangeData?.buckets ?? List<double>.filled(24, 0.0),
          axisLabels:
              rangeData?.axisLabels ??
              const ['12AM', '6AM', '12PM', '6PM', '12AM'],
          selectedRange: _selectedRange,
          onRangeChanged: _onRangeChanged,
          isLoading: _isLoadingRange,
          formatTooltipValue: (v) => '${v.toStringAsFixed(1)}h',
          stats: _selectedRange == VitalTimeRange.day
              ? [
                  VitalStatTileData(
                    icon: Icons.bedtime_rounded,
                    value: hasTodayData ? _formatDuration(deepMinutes) : '--',
                    label: 'Deep Sleep',
                  ),
                  VitalStatTileData(
                    icon: Icons.nights_stay_rounded,
                    value: hasTodayData ? _formatDuration(remMinutes) : '--',
                    label: 'REM Sleep',
                  ),
                  VitalStatTileData(
                    icon: Icons.verified_rounded,
                    value: hasRangeData ? '$sleepScore%' : '--',
                    label: 'Sleep Score',
                  ),
                ]
              : [
                  VitalStatTileData(
                    icon: Icons.bedtime_rounded,
                    value: rangeData != null && rangeData.totalValue > 0
                        ? '${rangeData.totalValue.toStringAsFixed(1)}h'
                        : '--',
                    label: 'Total Sleep',
                  ),
                  VitalStatTileData(
                    icon: Icons.calendar_month_rounded,
                    value: '${rangeData?.activeDays ?? 0}',
                    label: 'Nights Tracked',
                  ),
                  VitalStatTileData(
                    icon: Icons.verified_rounded,
                    value: hasRangeData ? '$sleepScore%' : '--',
                    label: 'Avg Score',
                  ),
                ],
          insightTitle: hasRangeData
              ? (displayHours >= 7.0
                    ? 'Great sleep recovery!'
                    : 'Try getting a bit more rest')
              : 'No sleep synced yet',
          insightSubtitle: hasRangeData
              ? 'Optimal restorative sleep sits around 7–9 hours nightly.'
              : 'Wear your watch overnight or sync Health Connect to view sleep.',
          onInsightTap: () => context.push('/health/devices'),
          footerWidgets: [
            Row(
              children: [
                Expanded(
                  child: _buildTimeBox(
                    context,
                    'Bedtime',
                    bedtimeStr,
                    Icons.bedtime_rounded,
                    AppColors.lilac,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _buildTimeBox(
                    context,
                    'Wake Time',
                    wakeTimeStr,
                    Icons.wb_sunny_rounded,
                    AppColors.butter,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!hasTodayData)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSpacing.cardRadius),
                  ),
                  boxShadow: context.appCardShadow,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.bedtime_outlined,
                      size: 36,
                      color: primaryStrong,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'No Sleep Sessions Synced',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Wear your smartwatch or fitness tracker to bed. Bloomi syncs automatic sleep stages via Health Connect.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appSlate,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PillButton(
                      label: 'Connect Health Tracker',
                      onPressed: () => context.push('/health/devices'),
                    ),
                  ],
                ),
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
                    Text(
                      'Sleep Stages',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      child: SizedBox(
                        height: 22,
                        child: Row(
                          children: [
                            if (deepMinutes > 0)
                              Expanded(
                                flex: deepMinutes,
                                child: Container(color: const Color(0xFF0E4D36)),
                              ),
                            if (remMinutes > 0)
                              Expanded(
                                flex: remMinutes,
                                child: Container(color: const Color(0xFF1F9D6B)),
                              ),
                            if (lightMinutes > 0)
                              Expanded(
                                flex: lightMinutes,
                                child: Container(color: const Color(0xFF56D497)),
                              ),
                            if (awakeMinutes > 0)
                              Expanded(
                                flex: awakeMinutes,
                                child: Container(color: const Color(0xFFFDBA74)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildStageTile(
                      context,
                      'Deep Sleep',
                      _formatDuration(deepMinutes),
                      totalStageMinutes > 0
                          ? '${((deepMinutes / totalStageMinutes) * 100).toInt()}%'
                          : '0%',
                      const Color(0xFF0E4D36),
                      'Physical recovery & tissue renewal',
                    ),
                    Divider(height: 12, color: context.appBorderColor),
                    _buildStageTile(
                      context,
                      'REM Sleep',
                      _formatDuration(remMinutes),
                      totalStageMinutes > 0
                          ? '${((remMinutes / totalStageMinutes) * 100).toInt()}%'
                          : '0%',
                      const Color(0xFF1F9D6B),
                      'Dreaming & memory consolidation',
                    ),
                    Divider(height: 12, color: context.appBorderColor),
                    _buildStageTile(
                      context,
                      'Light Sleep',
                      _formatDuration(lightMinutes),
                      totalStageMinutes > 0
                          ? '${((lightMinutes / totalStageMinutes) * 100).toInt()}%'
                          : '0%',
                      const Color(0xFF56D497),
                      'Baseline restful phase',
                    ),
                    Divider(height: 12, color: context.appBorderColor),
                    _buildStageTile(
                      context,
                      'Awake',
                      '${awakeMinutes}m',
                      totalStageMinutes > 0
                          ? '${((awakeMinutes / totalStageMinutes) * 100).toInt()}%'
                          : '0%',
                      const Color(0xFFFDBA74),
                      'Brief awakenings throughout night',
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final primaryStrong = context.appPrimaryStrong;
    return AppBar(
      backgroundColor: context.appBackground,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: Icon(CupertinoIcons.chevron_back, color: context.appInk),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        'Sleep',
        style: TextStyle(
          fontFamily: 'Baloo 2',
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: context.appInk,
        ),
      ),
      actions: [
        if (_isPremium)
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: primaryStrong, size: 22),
            onPressed: () => _loadSleepData(forceRefresh: true),
          ),
      ],
    );
  }

  Widget _buildTimeBox(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: context.appInk, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: context.appSlate,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.appInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStageTile(
    BuildContext context,
    String title,
    String duration,
    String pct,
    Color color,
    String desc,
  ) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: context.appInk,
                ),
              ),
              Text(desc, style: TextStyle(fontSize: 11, color: context.appSlate)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              duration,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: context.appInk,
              ),
            ),
            Text(pct, style: TextStyle(fontSize: 11, color: context.appSlate)),
          ],
        ),
      ],
    );
  }
}
