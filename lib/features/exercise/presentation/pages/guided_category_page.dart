import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/features/exercise/data/models/exercise_models.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/presentation/widgets/exercise_palette.dart';
import 'package:bloomi/features/exercise/presentation/widgets/trainer_view.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class GuidedCategoryPage extends StatefulWidget {
  const GuidedCategoryPage({
    super.key,
    required this.categoryId,
  });

  final String categoryId;

  @override
  State<GuidedCategoryPage> createState() => _GuidedCategoryPageState();
}

class _GuidedCategoryPageState extends State<GuidedCategoryPage> {
  ExerciseCatalog? _catalog;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final catalog = await sl<ExerciseRepository>().loadCatalog();
    if (mounted) setState(() => _catalog = catalog);
  }

  String _difficultyLabel(BuildContext context, ExerciseDifficulty d) {
    switch (d) {
      case ExerciseDifficulty.beginner:
        return context.tr('ex_difficulty_beginner');
      case ExerciseDifficulty.intermediate:
        return context.tr('ex_difficulty_intermediate');
      case ExerciseDifficulty.advanced:
        return context.tr('ex_difficulty_advanced');
    }
  }

  String _durationLabel(BuildContext context, Exercise e) {
    if (e.mode == ExerciseMode.hold) {
      return '${e.seconds}s';
    }
    return '${e.reps} ${context.tr('ex_reps_label').toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    if (catalog == null) {
      return Material(
        color: context.appBackground,
        child: CupertinoPageScaffold(
          backgroundColor: context.appBackground,
          navigationBar: const CupertinoNavigationBar(
            border: null,
          ),
          child: const Center(child: CupertinoActivityIndicator(radius: 14)),
        ),
      );
    }

    final cat = catalog.findCategory(widget.categoryId);
    final items = catalog.exercisesForCategory(widget.categoryId);
    final style = styleForCategory(
      widget.categoryId,
      cat?.colorToken ?? 'mint',
    );
    final accent = style.accent(context);
    final title = cat != null ? context.tr(cat.nameKey) : widget.categoryId;

    return Material(
      color: context.appBackground,
      child: CupertinoPageScaffold(
        backgroundColor: context.appBackground,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: context.appBackground,
          border: null,
          middle: Text(
            title,
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 21,
              color: context.appInk,
            ),
          ),
        ),
        child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenSide,
            8,
            AppSpacing.screenSide,
            28,
          ),
          children: [
            BloomiPastelHeroBanner(
              title: title,
              subtitle: context.tr('ex_exercises_count', {
                'count': items.length,
              }),
              icon: style.icon,
              accentLight: style.accentLight,
              accentDark: style.accentDark,
              bgTopLight: style.bgLight,
              bgBottomLight: const Color(0xFFFFFFFF),
              bgTopDark: style.bgDark,
              bgBottomDark: const Color(0xFF1A1F26),
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isNotEmpty)
              PillButton(
                label: context.tr('ex_start_all'),
                icon: CupertinoIcons.play_fill,
                onPressed: () {
                  context.push('/exercise/player', extra: {
                    'exercises': items,
                    'workoutTitle': title,
                  });
                },
              ),
            const SizedBox(height: AppSpacing.lg),
            ...items.map((ex) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: accent.withAlpha(context.isDarkMode ? 55 : 44),
                  ),
                  boxShadow: context.appCardShadow,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.push('/exercise/detail/${ex.id}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: LottieTrainerView(
                            exerciseId: ex.id,
                            gender: TrainerGender.female,
                            cameraView: ex.cameraView,
                            clipTimeSeconds: ex.loopDurationSeconds * 0.45,
                            loopDurationSeconds: ex.loopDurationSeconds,
                            isPlaying: false,
                            stepTexts: ex.phases
                                .map((p) => context.tr(p.textKey))
                                .toList(),
                            accentColor: accent,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(ex.nameKey),
                                style: TextStyle(
                                  fontFamily: 'Baloo 2',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16.5,
                                  color: context.appInk,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_durationLabel(context, ex)} · ${_difficultyLabel(context, ex.difficulty)}',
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
                        Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                          color: context.appSlate,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      ),
    );
  }
}
