import 'dart:async';

import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/core/widgets/premium_lock_view.dart';
import 'package:bloomi/core/widgets/skeleton_loader.dart';
import 'package:bloomi/features/exercise/data/models/exercise_models.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/presentation/widgets/exercise_palette.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class GuidedLibraryPage extends StatefulWidget {
  const GuidedLibraryPage({super.key});

  @override
  State<GuidedLibraryPage> createState() => _GuidedLibraryPageState();
}

class _GuidedLibraryPageState extends State<GuidedLibraryPage>
    with WidgetsBindingObserver {
  ExerciseCatalog? _catalog;
  WorkoutSessionSnapshot? _pendingSnapshot;
  bool _isLoading = true;
  bool _isPremium = false;
  StreamSubscription<bool>? _premiumSub;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSnapshotAndPremium();
    }
  }

  Future<void> _refreshSnapshotAndPremium() async {
    try {
      final prem = await sl<BillingService>().isPremium();
      final snap = await sl<ExerciseRepository>().loadSnapshot();
      if (mounted) {
        setState(() {
          _isPremium = prem;
          _pendingSnapshot = snap;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final prem = await sl<BillingService>().isPremium();
      final repo = sl<ExerciseRepository>();
      final catalog = await repo.loadCatalog();
      final snap = await repo.loadSnapshot();
      if (mounted) {
        setState(() {
          _isPremium = prem;
          _catalog = catalog;
          _pendingSnapshot = snap;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appBackground,
      child: CupertinoPageScaffold(
        backgroundColor: context.appBackground,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: context.appBackground,
          border: null,
          middle: Text(
            context.tr('ex_guided_title'),
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 21,
              color: context.appInk,
            ),
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? _buildLoading()
              : !_isPremium
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        PremiumLockView(
                          scrollable: false,
                          icon: CupertinoIcons.flame_fill,
                          title: 'Guided 3D Workouts 🔒',
                          description:
                              'Upgrade to Bloomi Premium to unlock 116 guided exercises across 11 categories with male & female 3D trainers, front/side views, and natural voice coaching.',
                          benefits: const [
                            (
                              CupertinoIcons.person_2_fill,
                              '116 exercises with male & female 3D trainers'
                            ),
                            (
                              CupertinoIcons.rotate_right_fill,
                              'Front & side camera views for every move'
                            ),
                            (
                              CupertinoIcons.mic_fill,
                              'Natural voice coach with rest countdowns'
                            ),
                          ],
                          onUnlock: () => context.push('/settings/premium'),
                        ),
                      ],
                    )
                  : _error != null || _catalog == null
                      ? _buildError(context)
                      : _buildContent(context, _catalog!),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenSide),
      children: const [
        SkeletonLoader(height: 82),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: SkeletonLoader(height: 130)),
            SizedBox(width: 12),
            Expanded(child: SkeletonLoader(height: 130)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: SkeletonLoader(height: 130)),
            SizedBox(width: 12),
            Expanded(child: SkeletonLoader(height: 130)),
          ],
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              size: 44,
              color: context.appSlate,
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('error'),
              style: TextStyle(
                fontFamily: 'Baloo 2',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.appInk,
              ),
            ),
            const SizedBox(height: 12),
            PillButton(
              label: context.tr('retry'),
              onPressed: _load,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ExerciseCatalog catalog) {
    final snap = _pendingSnapshot;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenSide,
        8,
        AppSpacing.screenSide,
        28,
      ),
      children: [
        BloomiPastelHeroBanner(
          title: context.tr('ex_guided_title'),
          subtitle: context.tr('ex_guided_subtitle'),
          icon: CupertinoIcons.play_circle_fill,
        ),
        const SizedBox(height: AppSpacing.md),
        // Workout Log flow card to open logged workouts & add manual sessions
        BloomiGroupedCard(
          children: [
            BloomiSettingRow(
              icon: CupertinoIcons.flame_fill,
              accentLight: const Color(0xFFEA580C),
              accentDark: const Color(0xFFFB923C),
              title: context.tr('ex_workout_log_card_title'),
              subtitle: context.tr('ex_workout_log_card_sub'),
              onTap: () => context.push('/health/workout'),
            ),
          ],
        ),
        if (snap != null) ...[
          const SizedBox(height: AppSpacing.md),
          _ResumeBanner(
            title: context.tr('ex_resume_banner_title'),
            subtitle: snap.workoutTitle,
            resumeLabel: context.tr('ex_resume_banner_action'),
            dismissLabel: context.tr('ex_dismiss'),
            onResume: () async {
              await context.push('/exercise/player', extra: {
                'snapshot': snap,
                'workoutTitle': snap.workoutTitle,
              });
              await _load();
            },
            onDismiss: () async {
              await sl<ExerciseRepository>().clearSnapshot();
              if (mounted) setState(() => _pendingSnapshot = null);
            },
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const BloomiSectionHeader(
          title: 'Categories',
          icon: CupertinoIcons.square_grid_2x2_fill,
          accentLight: Color(0xFF0D9488),
          accentDark: Color(0xFF2DD4BF),
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: catalog.categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.08,
          ),
          itemBuilder: (context, index) {
            final cat = catalog.categories[index];
            final items = catalog.exercisesForCategory(cat.id);
            final totalSec = items.fold<double>(
              0.0,
              (sum, e) => sum + e.targetDurationSeconds + e.restSec,
            );
            final style = styleForCategory(cat.id, cat.colorToken);
            final accent = style.accent(context);
            final bg = style.bg(context);

            return Semantics(
              button: true,
              label:
                  '${context.tr(cat.nameKey)}, ${context.tr('ex_exercises_count', {'count': items.length})}',
              child: GestureDetector(
                onTap: () => context.push('/exercise/category/${cat.id}'),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: accent.withAlpha(context.isDarkMode ? 60 : 48),
                    ),
                    boxShadow: context.appCardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BloomiIconBadge(
                        icon: style.icon,
                        accent: accent,
                        size: 42,
                        iconSize: 20,
                        borderRadius: 14,
                      ),
                      const Spacer(),
                      Text(
                        context.tr(cat.nameKey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Baloo 2',
                          fontWeight: FontWeight.w700,
                          fontSize: 17.5,
                          color: context.appInk,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${context.tr('ex_exercises_count', {'count': items.length})} · ${context.tr('ex_minutes_short', {'mins': formatMinutesLabel(totalSec)})}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ResumeBanner extends StatelessWidget {
  const _ResumeBanner({
    required this.title,
    required this.subtitle,
    required this.resumeLabel,
    required this.dismissLabel,
    required this.onResume,
    required this.onDismiss,
  });

  final String title;
  final String subtitle;
  final String resumeLabel;
  final String dismissLabel;
  final VoidCallback onResume;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final accent =
        context.isDarkMode ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withAlpha(100)),
        boxShadow: context.appCardShadow,
      ),
      child: Row(
        children: [
          BloomiIconBadge(
            icon: CupertinoIcons.play_fill,
            accent: accent,
            size: 40,
            iconSize: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: context.appInk,
                  ),
                ),
                Text(
                  subtitle,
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(48, 48),
            onPressed: onDismiss,
            child: Text(
              dismissLabel,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.appSlate,
              ),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: accent,
            borderRadius: BorderRadius.circular(18),
            minimumSize: const Size(48, 40),
            onPressed: onResume,
            child: Text(
              resumeLabel,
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
}
