import 'dart:async';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/widgets/activity_vital_detail_view.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:drift/drift.dart' as drift;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WeightBodyPage extends StatefulWidget {
  const WeightBodyPage({super.key});

  @override
  State<WeightBodyPage> createState() => _WeightBodyPageState();
}

class _WeightBodyPageState extends State<WeightBodyPage> {
  VitalTimeRange _selectedRange = VitalTimeRange.week;
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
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

  (List<double> series, List<String> labels, List<BodyEntry> filtered)
  _computeRangeSeries(List<BodyEntry> weightEntries) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    late final DateTime start;
    late final int slotCount;
    late final List<String> labels;
    late final List<(DateTime, DateTime)> slots;

    switch (_selectedRange) {
      case VitalTimeRange.day:
        start = todayStart;
        slotCount = 24;
        slots = List.generate(slotCount, (i) {
          final s = todayStart.add(Duration(hours: i));
          return (s, s.add(const Duration(hours: 1)));
        });
        labels = const ['12AM', '6AM', '12PM', '6PM', '12AM'];
        break;
      case VitalTimeRange.week:
        start = todayStart.subtract(const Duration(days: 6));
        slotCount = 7;
        slots = List.generate(slotCount, (i) {
          final s = start.add(Duration(days: i));
          return (s, s.add(const Duration(days: 1)));
        });
        labels = List.generate(
          7,
          (i) => i == 6 ? 'Today' : DateFormat('E').format(slots[i].$1),
        );
        break;
      case VitalTimeRange.month:
        start = todayStart.subtract(const Duration(days: 29));
        slotCount = 30;
        slots = List.generate(slotCount, (i) {
          final s = start.add(Duration(days: i));
          return (s, s.add(const Duration(days: 1)));
        });
        labels = [
          DateFormat('d MMM').format(slots[0].$1),
          DateFormat('d MMM').format(slots[9].$1),
          DateFormat('d MMM').format(slots[19].$1),
          'Today',
        ];
        break;
      case VitalTimeRange.year:
        start = DateTime(now.year, now.month - 11, 1);
        slotCount = 12;
        slots = List.generate(slotCount, (i) {
          final s = DateTime(now.year, now.month - 11 + i, 1);
          final e = DateTime(now.year, now.month - 10 + i, 1);
          return (s, e);
        });
        labels = [
          DateFormat('MMM').format(slots[0].$1),
          DateFormat('MMM').format(slots[3].$1),
          DateFormat('MMM').format(slots[6].$1),
          DateFormat('MMM').format(slots[9].$1),
          DateFormat('MMM').format(slots[11].$1),
        ];
        break;
    }

    final filtered = weightEntries
        .where((e) => !e.measuredAt.isBefore(start))
        .toList();

    final sums = List<double>.filled(slotCount, 0.0);
    final counts = List<int>.filled(slotCount, 0);
    for (final e in filtered) {
      for (int i = 0; i < slots.length; i++) {
        if (!e.measuredAt.isBefore(slots[i].$1) &&
            e.measuredAt.isBefore(slots[i].$2)) {
          sums[i] += e.value;
          counts[i] += 1;
          break;
        }
      }
    }
    final series = List<double>.generate(
      slotCount,
      (i) => counts[i] > 0 ? sums[i] / counts[i] : 0.0,
    );
    return (series, labels, filtered);
  }

  @override
  Widget build(BuildContext context) {
    final repo = sl<HealthRepository>();
    final primaryStrong = context.appPrimaryStrong;

    if (!_isPremium) {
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
            'Weight & Body',
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 20,
              color: context.appInk,
            ),
          ),
        ),
        body: PremiumLockView(
          icon: Icons.monitor_weight_rounded,
          title: 'Weight & Body Insights 🔒',
          description:
              'Upgrade to Bloomi Premium to track body weight trends, live BMI, waist/hip ratios, and measurement history.',
          benefits: const [
            (
              Icons.bar_chart_rounded,
              'Progress charts & weight change insights',
            ),
            (
              Icons.monitor_weight_rounded,
              'Live BMI & waist/hip circumference tracking',
            ),
            (Icons.history_rounded, 'Unlimited measurement log history'),
          ],
          onUnlock: () => context.push('/settings/premium'),
        ),
      );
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
          'Weight & Body',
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
              Icons.add_circle_outline_rounded,
              color: primaryStrong,
              size: 22,
            ),
            tooltip: 'Add Measurement',
            onPressed: () => context.push('/health/manual-body'),
          ),
        ],
      ),
      body: StreamBuilder<List<BodyEntry>>(
        stream: repo.watchBodyEntries(),
        builder: (context, snapshot) {
          final entries = snapshot.data ?? [];
          final weightEntries = entries
              .where((e) => e.type == 'weight')
              .toList();

          final (series, axisLabels, periodEntries) = _computeRangeSeries(
            weightEntries,
          );
          final hasAnyWeight = weightEntries.isNotEmpty;
          final periodHasWeight = periodEntries.isNotEmpty;
          final displayWeight = periodHasWeight
              ? (_selectedRange == VitalTimeRange.day
                    ? periodEntries.first.value
                    : periodEntries
                              .map((e) => e.value)
                              .reduce((a, b) => a + b) /
                          periodEntries.length)
              : (hasAnyWeight ? weightEntries.first.value : 0.0);

          final prevWeight = periodEntries.length >= 2
              ? periodEntries.last.value
              : displayWeight;
          final diffKg = displayWeight - prevWeight;
          final diffPct = prevWeight > 0
              ? ((diffKg.abs() / prevWeight) * 100).toStringAsFixed(1)
              : '0.0';

          const heightM = 1.70;
          final bmi = displayWeight > 0
              ? displayWeight / (heightM * heightM)
              : 0.0;
          String bmiCategory = displayWeight > 0 ? 'Healthy' : '--';
          if (displayWeight > 0) {
            if (bmi < 18.5) {
              bmiCategory = 'Under';
            } else if (bmi >= 25.0 && bmi < 30.0) {
              bmiCategory = 'Over';
            } else if (bmi >= 30.0) {
              bmiCategory = 'High';
            }
          }

          final waistEntry = entries.where((e) => e.type == 'waist').firstOrNull;
          final hipEntry = entries.where((e) => e.type == 'hip').firstOrNull;
          final chestEntry = entries.where((e) => e.type == 'chest').firstOrNull;

          return ActivityVitalDetailView(
            heroValue: displayWeight > 0 ? displayWeight.toStringAsFixed(1) : '--',
            unit: _selectedRange == VitalTimeRange.day ? 'kg' : 'kg avg',
            deltaPercentText: '$diffPct%',
            isPositiveDelta: diffKg <= 0,
            metricIcon: Icons.monitor_weight_rounded,
            series: series,
            axisLabels: axisLabels,
            selectedRange: _selectedRange,
            onRangeChanged: (r) => setState(() => _selectedRange = r),
            formatTooltipValue: (v) => '${v.toStringAsFixed(1)}kg',
            stats: [
              VitalStatTileData(
                icon: Icons.accessibility_new_rounded,
                value: displayWeight > 0 ? bmi.toStringAsFixed(1) : '--',
                label: 'BMI ($bmiCategory)',
              ),
              VitalStatTileData(
                icon: Icons.swap_vert_rounded,
                value: periodEntries.length >= 2
                    ? '${diffKg >= 0 ? '+' : ''}${diffKg.toStringAsFixed(1)} kg'
                    : '--',
                label: 'Change',
              ),
              VitalStatTileData(
                icon: Icons.fact_check_outlined,
                value: '${periodEntries.length}',
                label: 'Check-ins',
              ),
            ],
            insightTitle: periodHasWeight
                ? "You're tracking steadily!"
                : 'No entries in this period',
            insightSubtitle: periodHasWeight
                ? 'Tap to record a new weight or circumference measurement.'
                : 'Tap to log a weigh-in for this period.',
            onInsightTap: () => context.push('/health/manual-body'),
            footerWidgets: [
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
                        Text(
                          'Body Circumferences',
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: context.appInk,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/health/manual-body'),
                          child: const Text(
                            '+ Record',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMeasureBox(
                            context,
                            'Waist',
                            waistEntry != null
                                ? '${waistEntry.value.toInt()} cm'
                                : '--',
                            Icons.straighten_rounded,
                            AppColors.butter,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _buildMeasureBox(
                            context,
                            'Hip',
                            hipEntry != null
                                ? '${hipEntry.value.toInt()} cm'
                                : '--',
                            Icons.accessibility_new_rounded,
                            AppColors.sky,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _buildMeasureBox(
                            context,
                            'Chest',
                            chestEntry != null
                                ? '${chestEntry.value.toInt()} cm'
                                : '--',
                            Icons.checkroom_rounded,
                            AppColors.peach,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                      'Measurement History',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (entries.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: Center(
                          child: Text(
                            'No body entries recorded yet.\nTap below to record weight or waist.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.appSlate,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    else
                      ...entries.take(12).map((e) {
                        final dateStr = DateFormat(
                          'MMM d, h:mm a',
                        ).format(e.measuredAt);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.appBackground,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              CupertinoIcons.gauge,
                              size: 20,
                              color: context.appInk,
                            ),
                          ),
                          title: Text(
                            '${e.type.toUpperCase()}: ${e.value % 1 == 0 ? e.value.toInt() : e.value} ${e.unit}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: context.appInk,
                            ),
                          ),
                          subtitle: Text(
                            '$dateStr · ${e.source}',
                            style: TextStyle(color: context.appSlate),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              CupertinoIcons.trash,
                              color: context.appSlate,
                              size: 18,
                            ),
                            onPressed: () async {
                              await repo.softDeleteBodyEntry(e.id);
                              if (context.mounted) {
                                final messenger = ScaffoldMessenger.of(context);
                                messenger.hideCurrentSnackBar();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Deleted ${e.type} measurement',
                                    ),
                                    duration: const Duration(seconds: 4),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      textColor: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      onPressed: () async {
                                        final db = sl<AppDatabase>();
                                        await (db.update(db.bodyEntries)
                                              ..where(
                                                (tbl) => tbl.id.equals(e.id),
                                              ))
                                            .write(
                                          const BodyEntriesCompanion(
                                            deleted: drift.Value(false),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PillButton(
                label: 'Record New Measurement',
                icon: CupertinoIcons.plus,
                variant: PillButtonVariant.primary,
                onPressed: () => context.push('/health/manual-body'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMeasureBox(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withAlpha(context.isDarkMode ? 50 : 80),
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: context.appInk),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: context.appSlate,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: context.appInk,
            ),
          ),
        ],
      ),
    );
  }
}
