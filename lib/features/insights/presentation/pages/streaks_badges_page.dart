import 'dart:convert';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/core/widgets/mascot/mascot_widget.dart';
import 'package:bloomi/features/auth/domain/repositories/auth_repository.dart';
import 'package:bloomi/features/insights/domain/entities/insights_entity.dart';
import 'package:bloomi/features/insights/domain/repositories/insights_repository.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:drift/drift.dart' as drift;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class StreaksBadgesPage extends StatefulWidget {
  const StreaksBadgesPage({super.key});

  @override
  State<StreaksBadgesPage> createState() => _StreaksBadgesPageState();
}

class _StreaksBadgesPageState extends State<StreaksBadgesPage> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  Map<DateTime, _DayStreakSummary> _monthSummaries = {};
  bool _loadingMonth = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month, 1);
    Future.microtask(() async {
      await sl<InsightsRepository>().evaluateAndUnlockMilestones();
      await _loadMonthData(_visibleMonth);
    });
  }

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  double _extractCalories(String jsonStr) {
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final val = map['calories'] ?? map['kcal'] ?? 0;
      if (val is num) return val.toDouble();
    } catch (_) {}
    return 0.0;
  }

  Future<void> _loadMonthData(DateTime month) async {
    if (!mounted) return;
    setState(() => _loadingMonth = true);
    try {
      final db = sl<AppDatabase>();
      final uid = sl<AuthRepository>().currentUserId;
      final start = DateTime(month.year, month.month, 1);
      final end = DateTime(month.year, month.month + 1, 1);

      final meals = await (db.select(db.mealLogs)
            ..where((t) =>
                t.userId.equals(uid) &
                t.deleted.equals(false) &
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerThanValue(end)))
          .get();

      final waters = await (db.select(db.waterLogs)
            ..where((t) =>
                t.userId.equals(uid) &
                t.deleted.equals(false) &
                t.date.isBiggerOrEqualValue(start) &
                t.date.isSmallerThanValue(end)))
          .get();

      final workouts = await (db.select(db.workoutLogs)
            ..where((t) =>
                t.userId.equals(uid) &
                t.deleted.equals(false) &
                t.recordedAt.isBiggerOrEqualValue(start) &
                t.recordedAt.isSmallerThanValue(end)))
          .get();

      final map = <DateTime, _DayStreakSummary>{};
      _DayStreakSummary ensure(DateTime d) {
        final k = _dayKey(d);
        return map.putIfAbsent(k, () => _DayStreakSummary(date: k));
      }

      for (final m in meals) {
        final s = ensure(m.date);
        s.mealCount++;
        s.totalMealCalories += _extractCalories(m.computedNutrientsSnapshot);
        s.mealNames.add(m.foodName);
      }

      for (final w in waters) {
        final s = ensure(w.date);
        s.totalWaterMl += w.ml;
        s.waterEntries++;
      }

      for (final wo in workouts) {
        final s = ensure(wo.recordedAt);
        s.workoutCount++;
        s.workoutMinutes += wo.durationMinutes;
        s.workoutCalories += wo.calories;
        s.workoutNames.add(wo.type);
      }

      if (mounted) {
        setState(() {
          _monthSummaries = map;
          _loadingMonth = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMonth = false);
    }
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    setState(() {
      _visibleMonth = next;
    });
    _loadMonthData(next);
  }

  void _showBadgeDialog(BuildContext context, BadgeEntity badge) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(badge.icon, style: const TextStyle(fontSize: 56)),
              const SizedBox(height: 10),
              Text(
                badge.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Baloo 2',
                  color: context.appInk,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: context.appSlate),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: badge.isUnlocked
                      ? AppColors.mint.withValues(alpha: 0.3)
                      : context.appSlate.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge.isUnlocked
                      ? 'Unlocked on ${DateFormat('d MMM yyyy').format(badge.unlockedAt ?? DateTime.now())}'
                      : 'Locked • Keep logging to unlock!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: badge.isUnlocked ? context.appInk : context.appSlate,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Awesome!', style: TextStyle(fontWeight: FontWeight.bold, color: context.appInk)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          'Streaks & Milestones',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Baloo 2',
            color: context.appInk,
          ),
        ),
        backgroundColor: context.appSurface,
        foregroundColor: context.appInk,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Dynamic Mascot Streak Card
          FutureBuilder<int>(
            future: sl<InsightsRepository>().getCurrentStreak(),
            builder: (context, snapshot) {
              final streak = snapshot.data ?? 0;
              final streakTitle = streak > 0
                  ? '$streak-Day Bloom Streak! 🔥'
                  : 'Start Your Bloom Streak! 🌱';
              final streakSubtitle = streak > 0
                  ? 'You have logged meals and water consistently. Keep blooming at your own gentle pace.'
                  : 'Log today\'s water or a meal to begin your mindful consistency journey.';

              return Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  boxShadow: context.appCardShadow,
                ),
                child: Row(
                  children: [
                    MascotWidget(
                      state: streak > 0 ? MascotState.cheer : MascotState.wave,
                      size: 80,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            streakTitle,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Baloo 2',
                              color: context.appInk,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            streakSubtitle,
                            style: TextStyle(fontSize: 13, color: context.appSlate),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          // Interactive Streak Calendar with daily activity dots & details
          Text(
            'STREAK CALENDAR',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: context.appSlate,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildStreakCalendarCard(context),
          const SizedBox(height: AppSpacing.sm),
          _buildSelectedDayDetailCard(context),
          const SizedBox(height: AppSpacing.lg),

          Text(
            'ACHIEVEMENT BADGES',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: context.appSlate,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          StreamBuilder<List<BadgeEntity>>(
            stream: sl<InsightsRepository>().watchBadges(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: AppColors.mint));
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final badges = snapshot.data ?? [];

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 215,
                ),
                itemCount: badges.length,
                itemBuilder: (context, index) {
                  final badge = badges[index];
                  return InkWell(
                    onTap: () => _showBadgeDialog(context, badge),
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        border: badge.isUnlocked
                            ? Border.all(color: AppColors.mint, width: 1.5)
                            : Border.all(color: context.appSlate.withValues(alpha: 0.15)),
                        boxShadow: context.appCardShadow,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: 155,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Opacity(
                                opacity: badge.isUnlocked ? 1.0 : 0.35,
                                child: Text(badge.icon, style: const TextStyle(fontSize: 40)),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                badge.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Baloo 2',
                                  color: badge.isUnlocked ? context.appInk : context.appSlate,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                badge.description,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: context.appSlate),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: badge.isUnlocked
                                      ? AppColors.mint.withValues(alpha: 0.2)
                                      : context.appBackground,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  badge.isUnlocked ? 'Unlocked ✨' : 'Locked 🔒',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: badge.isUnlocked ? context.appInk : context.appSlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCalendarCard(BuildContext context) {
    final isDark = context.isDarkMode;
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final leadingEmpty = firstDay.weekday - DateTime.monday;
    final today = _dayKey(DateTime.now());
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final cells = <DateTime?>[
      ...List<DateTime?>.filled(leadingEmpty, null),
      ...List.generate(
        daysInMonth,
        (i) => DateTime(_visibleMonth.year, _visibleMonth.month, i + 1),
      ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final activeDaysCount = _monthSummaries.values.where((s) => s.hasAnyActivity).length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.appBorderColor),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(CupertinoIcons.chevron_left, size: 18, color: context.appInk),
                onPressed: () => _shiftMonth(-1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(_visibleMonth),
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: context.appInk,
                      ),
                    ),
                    Text(
                      '$activeDaysCount active days this month',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(CupertinoIcons.chevron_right, size: 18, color: context.appInk),
                onPressed: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: weekdays
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.appSlate,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          if (_loadingMonth)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CupertinoActivityIndicator()),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.96,
              ),
              itemBuilder: (context, index) {
                final day = cells[index];
                if (day == null) return const SizedBox.shrink();
                final summary = _monthSummaries[_dayKey(day)];
                final isSelected = _dayKey(day) == _dayKey(_selectedDate);
                final isToday = _dayKey(day) == today;
                final hasAny = summary?.hasAnyActivity ?? false;
                final hasMeal = (summary?.mealCount ?? 0) > 0;
                final hasWater = (summary?.totalWaterMl ?? 0) > 0;
                final hasWorkout = (summary?.workoutCount ?? 0) > 0;

                return InkWell(
                  onTap: () => setState(() => _selectedDate = _dayKey(day)),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.mintDark
                          : hasAny
                              ? (isDark
                                  ? const Color(0xFF16322A)
                                  : const Color(0xFFEAF7F2))
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.mintDark
                            : isToday
                                ? AppColors.mint
                                : (hasAny
                                    ? AppColors.mint.withAlpha(isDark ? 70 : 110)
                                    : Colors.transparent),
                        width: isToday || isSelected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected || isToday || hasAny
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected ? Colors.white : context.appInk,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (hasMeal)
                              _streakDot(isSelected ? Colors.white : const Color(0xFF10B981)),
                            if (hasWater)
                              _streakDot(isSelected ? Colors.white : const Color(0xFF0EA5E9)),
                            if (hasWorkout)
                              _streakDot(isSelected ? Colors.white : const Color(0xFFF97316)),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 10),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendChip(context, const Color(0xFF10B981), 'Meals'),
              const SizedBox(width: 14),
              _legendChip(context, const Color(0xFF0EA5E9), 'Water'),
              const SizedBox(width: 14),
              _legendChip(context, const Color(0xFFF97316), 'Workouts'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _streakDot(Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      width: 5,
      height: 5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _legendChip(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.appSlate,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDayDetailCard(BuildContext context) {
    final summary = _monthSummaries[_dayKey(_selectedDate)];
    final isDark = context.isDarkMode;
    final hasAny = summary?.hasAnyActivity ?? false;
    final dateTitle = _dayKey(_selectedDate) == _dayKey(DateTime.now())
        ? 'Today · ${DateFormat('d MMM').format(_selectedDate)}'
        : DateFormat('EEEE, d MMM yyyy').format(_selectedDate);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasAny
              ? AppColors.mint.withAlpha(isDark ? 90 : 120)
              : context.appBorderColor,
        ),
        boxShadow: context.appCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateTitle,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: context.appInk,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: hasAny
                      ? const Color(0xFF10B981).withAlpha(isDark ? 45 : 28)
                      : context.appBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  hasAny ? 'Streak Day 🔥' : 'No Activity',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: hasAny
                        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
                        : context.appSlate,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasAny)
            Text(
              'Nothing logged on this day yet. Log a meal, water, or workout to keep your streak alive!',
              style: TextStyle(
                fontSize: 12.5,
                color: context.appSlate,
                height: 1.35,
              ),
            )
          else ...[
            _detailRow(
              context,
              icon: CupertinoIcons.cart_fill,
              color: const Color(0xFF10B981),
              title: 'Meals Logged',
              value:
                  '${summary!.mealCount} items · ${summary.totalMealCalories.round()} kcal',
              subtitle: summary.mealNames.isNotEmpty
                  ? summary.mealNames.take(3).join(', ')
                  : null,
            ),
            const SizedBox(height: 8),
            _detailRow(
              context,
              icon: CupertinoIcons.drop_fill,
              color: const Color(0xFF0EA5E9),
              title: 'Water Intake',
              value: '${summary.totalWaterMl} ml (${summary.waterEntries} entries)',
            ),
            const SizedBox(height: 8),
            _detailRow(
              context,
              icon: CupertinoIcons.flame_fill,
              color: const Color(0xFFF97316),
              title: 'Workouts',
              value:
                  '${summary.workoutCount} sessions · ${summary.workoutMinutes} mins · ${summary.workoutCalories.round()} kcal',
              subtitle: summary.workoutNames.isNotEmpty
                  ? summary.workoutNames.take(3).join(', ')
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String value,
    String? subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withAlpha(32),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
              if (subtitle != null && subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.appSlate,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DayStreakSummary {
  _DayStreakSummary({required this.date});

  final DateTime date;
  int mealCount = 0;
  double totalMealCalories = 0.0;
  final List<String> mealNames = [];
  int totalWaterMl = 0;
  int waterEntries = 0;
  int workoutCount = 0;
  int workoutMinutes = 0;
  double workoutCalories = 0.0;
  final List<String> workoutNames = [];

  bool get hasAnyActivity =>
      mealCount > 0 || totalWaterMl > 0 || workoutCount > 0;
}
