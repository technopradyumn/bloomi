import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/presentation/widgets/exercise_palette.dart';
import 'package:bloomi/features/exercise/presentation/widgets/trainer_view.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class ExerciseDetailPage extends StatefulWidget {
  const ExerciseDetailPage({
    super.key,
    required this.exerciseId,
  });

  final String exerciseId;

  @override
  State<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends State<ExerciseDetailPage>
    with SingleTickerProviderStateMixin {
  Exercise? _exercise;
  int _reps = 10;
  int _holdSeconds = 30;
  int _restSeconds = 20;
  TrainerCameraView _cameraView = TrainerCameraView.front;
  TrainerGender _gender = TrainerGender.female;
  late final AnimationController _previewController;

  @override
  void initState() {
    super.initState();
    _previewController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
    _load();
  }

  @override
  void dispose() {
    _previewController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = sl<ExerciseRepository>();
    final catalog = await repo.loadCatalog();
    final defaultRest = await repo.getDefaultRestSeconds();
    final gender = await repo.getTrainerGender() ?? TrainerGender.female;
    final ex = catalog.findExercise(widget.exerciseId);
    if (mounted && ex != null) {
      _previewController.duration = Duration(
        milliseconds: (ex.loopDurationSeconds * 1000).round().clamp(1000, 8000),
      );
      _previewController.repeat();
      setState(() {
        _exercise = ex;
        _reps = ex.reps > 0 ? ex.reps : 10;
        _holdSeconds = ex.seconds > 0 ? ex.seconds : 30;
        _restSeconds = ex.restSec > 0 ? ex.restSec : defaultRest;
        _cameraView = ex.cameraView;
        _gender = gender;
      });
    }
  }

  Future<void> _pickInt({
    required String title,
    required int min,
    required int max,
    required int step,
    required int current,
    required String suffix,
    required ValueChanged<int> onSelected,
  }) async {
    final values = <int>[
      for (int v = min; v <= max; v += step) v,
    ];
    final initialIdx = values.indexOf(current).clamp(0, values.length - 1);
    var selectedIdx = initialIdx;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        height: 280,
        color: context.appSurface,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(context.tr('cancel')),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: context.appInk,
                  ),
                ),
                CupertinoButton(
                  onPressed: () {
                    onSelected(values[selectedIdx]);
                    Navigator.of(ctx).pop();
                  },
                  child: Text(context.tr('done')),
                ),
              ],
            ),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 38,
                scrollController: FixedExtentScrollController(
                  initialItem: initialIdx,
                ),
                onSelectedItemChanged: (idx) => selectedIdx = idx,
                children: values
                    .map(
                      (v) => Center(
                        child: Text(
                          '$v $suffix',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            color: context.appInk,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = _exercise;
    if (ex == null) {
      return Material(
        color: context.appBackground,
        child: CupertinoPageScaffold(
          backgroundColor: context.appBackground,
          navigationBar: const CupertinoNavigationBar(border: null),
          child: const Center(child: CupertinoActivityIndicator(radius: 14)),
        ),
      );
    }

    final style = styleForCategory(ex.categoryId, 'mint');
    final accent = style.accent(context);

    return Material(
      color: context.appBackground,
      child: CupertinoPageScaffold(
        backgroundColor: context.appBackground,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: context.appBackground,
          border: null,
          middle: Text(
            context.tr(ex.nameKey),
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              fontSize: 20,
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
              SizedBox(
                height: 240,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _previewController,
                        builder: (context, _) => LottieTrainerView(
                          exerciseId: ex.id,
                          gender: _gender,
                          cameraView: _cameraView,
                          clipTimeSeconds:
                              _previewController.value * ex.loopDurationSeconds,
                          loopDurationSeconds: ex.loopDurationSeconds,
                          isPlaying: true,
                          stepTexts: ex.phases
                              .map((p) => context.tr(p.textKey))
                              .toList(),
                          accentColor: accent,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Semantics(
                        button: true,
                        label: _cameraView == TrainerCameraView.front
                            ? 'Switch to side view'
                            : 'Switch to front view',
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _cameraView =
                                  _cameraView == TrainerCameraView.front
                                      ? TrainerCameraView.side
                                      : TrainerCameraView.front;
                            });
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: context.appSurface.withAlpha(235),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withAlpha(80),
                              ),
                              boxShadow: context.appCardShadow,
                            ),
                            child: Icon(
                              CupertinoIcons.rotate_right_fill,
                              size: 18,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),

            // Settings Row: Reps/Hold + Rest
            Row(
              children: [
                Expanded(
                  child: _SettingPillButton(
                    label: ex.mode == ExerciseMode.hold
                        ? context.tr('ex_hold_seconds_label')
                        : context.tr('ex_reps_label'),
                    value: ex.mode == ExerciseMode.hold
                        ? '${_holdSeconds}s'
                        : '$_reps',
                    accent: accent,
                    onTap: () {
                      if (ex.mode == ExerciseMode.hold) {
                        _pickInt(
                          title: context.tr('ex_hold_seconds_label'),
                          min: 15,
                          max: 120,
                          step: 5,
                          current: _holdSeconds,
                          suffix: 's',
                          onSelected: (v) => setState(() => _holdSeconds = v),
                        );
                      } else {
                        _pickInt(
                          title: context.tr('ex_reps_label'),
                          min: 4,
                          max: 30,
                          step: 1,
                          current: _reps,
                          suffix: context.tr('ex_reps_label').toLowerCase(),
                          onSelected: (v) => setState(() => _reps = v),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SettingPillButton(
                    label: context.tr('ex_rest_seconds_label'),
                    value: '${_restSeconds}s',
                    accent: accent,
                    onTap: () {
                      _pickInt(
                        title: context.tr('ex_rest_seconds_label'),
                        min: 10,
                        max: 90,
                        step: 5,
                        current: _restSeconds,
                        suffix: 's',
                        onSelected: (v) async {
                          setState(() => _restSeconds = v);
                          await sl<ExerciseRepository>()
                              .setDefaultRestSeconds(v);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Start Pill Button
            PillButton(
              label: context.tr('ex_start_exercise'),
              icon: CupertinoIcons.play_fill,
              onPressed: () {
                final configured = ex.copyWith(
                  reps: _reps,
                  seconds: _holdSeconds,
                  restSec: _restSeconds,
                );
                context.push('/exercise/player', extra: {
                  'exercises': [configured],
                  'workoutTitle': context.tr(ex.nameKey),
                  'restDurationSeconds': _restSeconds,
                });
              },
            ),
            const SizedBox(height: AppSpacing.lg),

            // Steps
            BloomiSectionHeader(
              title: context.tr('ex_steps'),
              icon: CupertinoIcons.list_number,
              accentLight: style.accentLight,
              accentDark: style.accentDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            BloomiGroupedCard(
              children: List.generate(ex.phases.length, (i) {
                final p = ex.phases[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent.withAlpha(32),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.tr(p.textKey),
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.appInk,
                          ),
                        ),
                      ),
                      Text(
                        '${p.seconds}s',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.appSlate,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Muscles
            BloomiSectionHeader(
              title: context.tr('ex_muscles'),
              icon: CupertinoIcons.heart_fill,
              accentLight: style.accentLight,
              accentDark: style.accentDark,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ex.muscles
                  .map(
                    (m) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: style.bg(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withAlpha(55),
                        ),
                      ),
                      child: Text(
                        m,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: context.appInk,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Safety note (gentle amber, never harsh red)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.isDarkMode
                    ? const Color(0xFF332614)
                    : const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.softOrange.withAlpha(110),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    CupertinoIcons.info_circle_fill,
                    color: AppColors.softOrange,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('ex_safety_note'),
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: context.appInk,
                          ),
                        ),
                        Text(
                          context.tr(ex.safetyKey),
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _SettingPillButton extends StatelessWidget {
  const _SettingPillButton({
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.appBorderColor),
          boxShadow: context.appCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.appSlate,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Baloo 2',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    height: 1.05,
                  ),
                ),
                const Spacer(),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: 14,
                  color: context.appSlate,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
