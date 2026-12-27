import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/presentation/widgets/trainer_view.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

/// Shared Home-vibe entry card for Guided Workouts with a live, moving 3D
/// human-body exercise preview. Used identically on the Home page and on the
/// Workout Log screen.
class GuidedWorkoutsHeroCard extends StatefulWidget {
  const GuidedWorkoutsHeroCard({
    super.key,
    required this.onTap,
    this.showProBadge = false,
  });

  final VoidCallback onTap;
  final bool showProBadge;

  @override
  State<GuidedWorkoutsHeroCard> createState() => _GuidedWorkoutsHeroCardState();
}

class _GuidedWorkoutsHeroCardState extends State<GuidedWorkoutsHeroCard>
    with SingleTickerProviderStateMixin {
  static const List<({String id, TrainerCameraView view})> _showcaseIds = [
    (id: 'jumping_jack', view: TrainerCameraView.front),
    (id: 'squat', view: TrainerCameraView.side),
    (id: 'high_knees', view: TrainerCameraView.side),
    (id: 'push_up', view: TrainerCameraView.side),
    (id: 'warrior_one', view: TrainerCameraView.side),
  ];

  late final AnimationController _controller;
  TrainerGender _gender = TrainerGender.female;
  int _exerciseIdx = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _exerciseIdx = (_exerciseIdx + 1) % _showcaseIds.length;
          });
          _controller.forward(from: 0.0);
        }
      })
      ..forward();
    _loadGender();
  }

  Future<void> _loadGender() async {
    try {
      if (!sl.isRegistered<ExerciseRepository>()) return;
      final saved = await sl<ExerciseRepository>().getTrainerGender();
      if (saved != null && mounted) {
        setState(() => _gender = saved);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
    final topTint = isDark ? const Color(0xFF332116) : const Color(0xFFFFF3E6);
    final bottomTint = isDark ? const Color(0xFF1E242B) : const Color(0xFFFFFFFF);
    final active = _showcaseIds[_exerciseIdx];

    return Semantics(
      button: true,
      label: context.tr('ex_guided_title'),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topTint, bottomTint],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: accent.withAlpha(isDark ? 70 : 85),
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => LottieTrainerView(
                    exerciseId: active.id,
                    gender: _gender,
                    cameraView: active.view,
                    clipTimeSeconds: _controller.value * 2.4,
                    loopDurationSeconds: 2.4,
                    isPlaying: true,
                    stepTexts: const [],
                    accentColor: accent,
                    compact: true,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withAlpha(isDark ? 45 : 28),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            context.tr('ex_guided_badge'),
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                        if (widget.showProBadge) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFFFFFFF),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      context.tr('ex_guided_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        height: 1.1,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('ex_guided_subtitle'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withAlpha(isDark ? 42 : 24),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.play_fill,
                  size: 15,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
