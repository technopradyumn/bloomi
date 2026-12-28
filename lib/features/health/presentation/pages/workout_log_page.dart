import 'dart:async';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/utils/health_calculators.dart';
import 'package:bloomi/core/widgets/bloomi_date_selector.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/features/exercise/presentation/widgets/guided_workouts_hero_card.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/features/health/presentation/pages/workout_editor_page.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:drift/drift.dart' as drift;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WorkoutLogPage extends StatefulWidget {
  const WorkoutLogPage({super.key});

  @override
  State<WorkoutLogPage> createState() => _WorkoutLogPageState();
}

class _WorkoutLogPageState extends State<WorkoutLogPage> {
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;
  late DateTime _selectedDate;
  late Stream<List<WorkoutLog>> _workoutsStream;
  late final Stream<List<WorkoutLog>> _allWorkoutsStream;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _workoutsStream = sl<HealthRepository>().watchWorkoutLogs(date: _selectedDate);
    _allWorkoutsStream = sl<HealthRepository>().watchWorkoutLogs();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
  }

  void _onDateSelected(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (normalized == _selectedDate) return;
    setState(() {
      _selectedDate = normalized;
      _workoutsStream = sl<HealthRepository>().watchWorkoutLogs(date: _selectedDate);
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _checkPremium() async {
    try {
      final prem = await sl<BillingService>().isPremium();
      if (mounted) setState(() => _isPremium = prem);
    } catch (_) {
      if (mounted) setState(() => _isPremium = false);
    }
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    super.dispose();
  }

  void _openAddWorkoutScreen() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => WorkoutEditorPage(initialDate: _selectedDate),
      ),
    );
  }

  void _openEditWorkoutScreen(WorkoutLog workout) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => WorkoutEditorPage(existingWorkout: workout),
      ),
    );
  }

  Future<void> _confirmAndDelete(WorkoutLog workout) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('${context.tr('delete')}?'),
        content: Text(
          'Are you sure you want to delete "${workout.type}" (${workout.durationMinutes} mins)?',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await sl<HealthRepository>().softDeleteWorkoutLog(workout.id);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Deleted "${workout.type}" workout'),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Undo',
              textColor: Theme.of(context).colorScheme.primary,
              onPressed: () async {
                final db = sl<AppDatabase>();
                await (db.update(db.workoutLogs)..where((tbl) => tbl.id.equals(workout.id)))
                    .write(const WorkoutLogsCompanion(deleted: drift.Value(false)));
              },
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          context.tr('workout_title'),
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: context.appInk,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isPremium)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                icon: BloomiIconBadge(
                  icon: CupertinoIcons.add,
                  accent: context.isDarkMode
                      ? const Color(0xFFFB923C)
                      : const Color(0xFFEA580C),
                  size: 36,
                  iconSize: 18,
                  borderRadius: 12,
                ),
                tooltip: context.tr('workout_add_exercise'),
                onPressed: _openAddWorkoutScreen,
              ),
            ),
        ],
      ),
      body: !_isPremium
          ? ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                GuidedWorkoutsHeroCard(
                  showProBadge: true,
                  onTap: () => context.push('/settings/premium'),
                ),
                const SizedBox(height: AppSpacing.md),
                PremiumLockView(
                  scrollable: false,
                  icon: Icons.fitness_center_rounded,
                  title: 'Workout Log 🔒',
                  description:
                      'Upgrade to Bloomi Premium to log workouts, track exercise duration & intensity, and monitor burned calories.',
                  benefits: const [
                    (Icons.fitness_center_rounded, '15+ workout presets with automatic MET burn'),
                    (Icons.local_fire_department_rounded, 'Synced workout calories & active energy balance'),
                    (Icons.history_rounded, 'Complete workout history & edit logs'),
                  ],
                  onUnlock: () => context.push('/settings/premium'),
                ),
              ],
            )
          : StreamBuilder<List<WorkoutLog>>(
        stream: _workoutsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                GuidedWorkoutsHeroCard(
                  showProBadge: true,
                  onTap: () => context.push('/settings/premium'),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.exclamationmark_circle,
                        size: 40,
                        color: context.appSlate,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Could not load workout logs.',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          color: context.appInk,
                        ),
                      ),
                      const SizedBox(height: 12),
                      PillButton(
                        label: 'Retry',
                        onPressed: () => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          final workouts = snapshot.data ?? [];
          final isToday = _isSameDay(_selectedDate, DateTime.now());
          final dateLabel = isToday
              ? 'today'
              : 'on ${DateFormat('EEE, d MMM').format(_selectedDate)}';

          final totalMinutes = workouts.fold<int>(0, (acc, w) => acc + w.durationMinutes);
          final totalCalories = workouts.fold<double>(0.0, (acc, w) => acc + w.calories);

          return StreamBuilder<List<WorkoutLog>>(
            stream: _allWorkoutsStream,
            builder: (context, allSnap) {
              final activeDates = (allSnap.data ?? const <WorkoutLog>[])
                  .map((w) => DateTime(w.recordedAt.year, w.recordedAt.month, w.recordedAt.day))
                  .toSet();

              return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // 7-day strip / Calendar date selector (default: 7 days)
              BloomiDateSelector(
                selectedDate: _selectedDate,
                activeDates: activeDates,
                accentLight: const Color(0xFFEA580C),
                accentDark: const Color(0xFFFB923C),
                padding: EdgeInsets.zero,
                onDateSelected: _onDateSelected,
              ),
              const SizedBox(height: AppSpacing.md),
              // Guided Workouts Entry Hero Card (Free, no paywall)
              GuidedWorkoutsHeroCard(
                showProBadge: !_isPremium,
                onTap: () => context.push(
                  _isPremium ? '/exercise' : '/settings/premium',
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // 3 Pastel Mini Stat Pills (Sessions / Minutes / Burned)
              Row(
                children: [
                  _workoutStatPill(
                    context,
                    '${workouts.length}',
                    'Sessions',
                    const Color(0xFF7C3AED),
                    const Color(0xFFA78BFA),
                    const Color(0xFFF3EEFF),
                    const Color(0xFF251D3D),
                  ),
                  const SizedBox(width: 8),
                  _workoutStatPill(
                    context,
                    '$totalMinutes',
                    'Minutes',
                    const Color(0xFF0284C7),
                    const Color(0xFF38BDF8),
                    const Color(0xFFE3F3FD),
                    const Color(0xFF142B3A),
                  ),
                  const SizedBox(width: 8),
                  _workoutStatPill(
                    context,
                    HealthCalculators.formatCalories(totalCalories),
                    'kcal Burned',
                    const Color(0xFFEA580C),
                    const Color(0xFFFB923C),
                    const Color(0xFFFFF0E4),
                    const Color(0xFF352014),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Workout History List Header
              BloomiSectionHeader(
                title: 'Recorded Workouts',
                icon: CupertinoIcons.flame_fill,
                accentLight: const Color(0xFFEA580C),
                accentDark: const Color(0xFFFB923C),
                actionLabel: context.tr('workout_add_exercise'),
                onActionTap: _openAddWorkoutScreen,
              ),
              const SizedBox(height: AppSpacing.sm),

              if (workouts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: context.isDarkMode
                          ? const [Color(0xFF2A1D16), Color(0xFF1E2228)]
                          : const [Color(0xFFFFF5EC), Color(0xFFFFFFFF)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFEA580C).withAlpha(
                        context.isDarkMode ? 55 : 48,
                      ),
                    ),
                    boxShadow: context.appCardShadow,
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        BloomiIconBadge(
                          icon: CupertinoIcons.flame_fill,
                          accent: context.isDarkMode
                              ? const Color(0xFFFB923C)
                              : const Color(0xFFEA580C),
                          size: 56,
                          iconSize: 26,
                          borderRadius: 18,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          isToday
                              ? 'No workouts logged yet'
                              : 'No workouts logged $dateLabel',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: context.appInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Wear your connected watch or record your sessions manually here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.appSlate,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PillButton(
                          label: '+ Log Workout',
                          variant: PillButtonVariant.primary,
                          onPressed: _openAddWorkoutScreen,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...workouts.map((w) {
                  final dateStr = DateFormat('MMM d, h:mm a').format(w.recordedAt);
                  final accent = _getActivityAccent(context, w.type);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withAlpha(context.isDarkMode ? 55 : 52),
                      ),
                      boxShadow: context.appCardShadow,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openEditWorkoutScreen(w),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            BloomiIconBadge(
                              icon: _getActivityIcon(w.type),
                              accent: accent,
                              size: 44,
                              iconSize: 20,
                              borderRadius: 14,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    w.type,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Baloo 2',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      color: context.appInk,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${w.durationMinutes} mins · ${HealthCalculators.formatCalories(w.calories)} kcal · $dateStr',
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
                            IconButton(
                              icon: Icon(
                                CupertinoIcons.pencil,
                                color: context.isDarkMode
                                    ? AppColors.darkMint
                                    : AppColors.mintDark,
                                size: 18,
                              ),
                              tooltip: context.tr('edit'),
                              onPressed: () => _openEditWorkoutScreen(w),
                            ),
                            IconButton(
                              icon: Icon(
                                CupertinoIcons.trash,
                                color: context.appSlate,
                                size: 18,
                              ),
                              tooltip: context.tr('delete'),
                              onPressed: () => _confirmAndDelete(w),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: AppSpacing.xl),
            ],
          );
            },
          );
        },
      ),
    );
  }

  Widget _workoutStatPill(
    BuildContext context,
    String value,
    String label,
    Color accentLight,
    Color accentDark,
    Color bgLight,
    Color bgDark,
  ) {
    final isDark = context.isDarkMode;
    final accent = isDark ? accentDark : accentLight;
    final bg = isDark ? bgDark : bgLight;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withAlpha(isDark ? 55 : 40)),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Baloo 2',
                fontWeight: FontWeight.w800,
                fontSize: 19,
                height: 1.05,
                color: accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: context.appSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getActivityAccent(BuildContext context, String type) {
    final isDark = context.isDarkMode;
    switch (type.toLowerCase()) {
      case 'running':
      case 'hiit':
        return isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
      case 'yoga':
        return isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
      case 'cycling':
      case 'swimming':
        return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      case 'strength training':
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      default:
        return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type.toLowerCase()) {
      case 'running':
        return CupertinoIcons.flame_fill;
      case 'yoga':
        return CupertinoIcons.sportscourt_fill;
      case 'cycling':
        return CupertinoIcons.sportscourt_fill;
      case 'swimming':
        return CupertinoIcons.sportscourt_fill;
      case 'strength training':
        return CupertinoIcons.bolt_fill;
      default:
        return CupertinoIcons.compass;
    }
  }
}

