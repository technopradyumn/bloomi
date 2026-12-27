import 'dart:async';
import 'dart:math' as math;

import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/core/widgets/mascot/mascot_widget.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';
import 'package:bloomi/features/exercise/domain/services/calorie_estimator.dart';
import 'package:bloomi/features/exercise/domain/services/exercise_voice_service.dart';
import 'package:bloomi/features/exercise/presentation/bloc/workout_session_bloc.dart';
import 'package:bloomi/features/exercise/presentation/widgets/exercise_palette.dart';
import 'package:bloomi/features/exercise/presentation/widgets/trainer_view.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutPlayerPage extends StatefulWidget {
  const WorkoutPlayerPage({
    super.key,
    this.exercises,
    this.snapshot,
    this.workoutTitle = 'Guided Workout',
    this.restDurationSeconds = 20,
  });

  final List<Exercise>? exercises;
  final WorkoutSessionSnapshot? snapshot;
  final String workoutTitle;
  final int restDurationSeconds;

  @override
  State<WorkoutPlayerPage> createState() => _WorkoutPlayerPageState();
}

class _WorkoutPlayerPageState extends State<WorkoutPlayerPage>
    with WidgetsBindingObserver {
  static const MethodChannel _windowChannel =
      MethodChannel('com.bloomi.app/settings');

  late final WorkoutSessionBloc _bloc;
  late final ExerciseVoiceService _voice;
  TrainerCameraView _cameraView = TrainerCameraView.front;
  TrainerGender _trainerGender = TrainerGender.female;
  bool _keepScreenOn = false;

  WorkoutSessionPhase? _lastSpokenPhase;
  int? _lastSpokenIndex;
  bool? _lastSpokenPaused;
  int? _lastSpokenCountdown;
  int? _lastPhaseIndex;
  String? _lastExerciseId;

  bool _weightPromptDismissed = false;
  final TextEditingController _weightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voice = sl.isRegistered<ExerciseVoiceService>()
        ? sl<ExerciseVoiceService>()
        : ExerciseVoiceService();
    _bloc = WorkoutSessionBloc(
      sessionStore: sl<ExerciseRepository>(),
      workoutLogger: ({
        required type,
        required durationMinutes,
        required calories,
        required recordedAt,
        required source,
      }) =>
          sl<HealthRepository>().logWorkout(
        type: type,
        durationMinutes: durationMinutes,
        calories: calories,
        recordedAt: recordedAt,
        source: source,
      ),
    );
    _bootstrap();
  }

  Future<void> _setKeepScreenOn(bool enabled) async {
    if (_keepScreenOn == enabled) return;
    _keepScreenOn = enabled;
    try {
      await _windowChannel.invokeMethod<bool>(
        'setKeepScreenOn',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  Future<void> _speak(WorkoutSessionState state, String text) async {
    if (!state.soundEnabled) return;
    await _voice.speak(text);
  }

  void _handleVoiceCues(WorkoutSessionState state) {
    if (!state.soundEnabled) {
      unawaited(_voice.stop());
      return;
    }

    // Pause / Resume natural coaching cues
    if (_lastSpokenPaused != null && _lastSpokenPaused != state.isPaused) {
      if (state.phase != WorkoutSessionPhase.completed &&
          state.phase != WorkoutSessionPhase.idle) {
        unawaited(_speak(state, state.isPaused ? 'Paused.' : 'Let\'s keep going.'));
      }
    }
    _lastSpokenPaused = state.isPaused;

    if (state.isPaused) return;

    // Phase transitions with natural phrasing and breathing pauses
    final ex = state.currentExercise;
    final phaseChanged = _lastSpokenPhase != state.phase ||
        _lastSpokenIndex != state.currentIndex;

    if (phaseChanged) {
      _lastSpokenPhase = state.phase;
      _lastSpokenIndex = state.currentIndex;
      _lastSpokenCountdown = null;

      if (state.phase == WorkoutSessionPhase.getReady && ex != null) {
        unawaited(_speak(state, 'Get ready. ${context.tr(ex.nameKey)}.'));
      } else if (state.phase == WorkoutSessionPhase.exercising && ex != null) {
        unawaited(_speak(state, 'Begin ${context.tr(ex.nameKey)}.'));
      } else if (state.phase == WorkoutSessionPhase.resting) {
        final nextName = state.nextExercise != null
            ? context.tr(state.nextExercise!.nameKey)
            : '';
        final restSecs = state.phaseDurationSeconds.round();
        final msg = nextName.isNotEmpty
            ? 'Take a breather. $restSecs seconds rest. Next up, $nextName.'
            : 'Take a breather. $restSecs seconds rest.';
        unawaited(_speak(state, msg));
      } else if (state.phase == WorkoutSessionPhase.completed) {
        unawaited(_speak(state, 'Awesome work! You finished your workout.'));
      }
      return;
    }

    // Last 3 seconds spoken countdown (skip while previewing a newly chosen voice)
    if (_voice.isPreviewing) return;
    final remWhole = state.remainingSeconds.ceil();
    if ((state.phase == WorkoutSessionPhase.resting ||
            state.phase == WorkoutSessionPhase.exercising ||
            state.phase == WorkoutSessionPhase.getReady) &&
        remWhole >= 1 &&
        remWhole <= 3 &&
        remWhole != _lastSpokenCountdown) {
      _lastSpokenCountdown = remWhole;
      final word = switch (remWhole) {
        3 => 'Three',
        2 => 'Two',
        1 => 'One',
        _ => '$remWhole',
      };
      unawaited(_speak(state, word));
    }
  }

  /// Dynamic timer circle color shifting smoothly as time runs down.
  Color _timerColorForState(BuildContext context, WorkoutSessionState state) {
    final isDark = context.isDarkMode;
    if (state.phase == WorkoutSessionPhase.getReady) {
      return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    }
    if (state.phase == WorkoutSessionPhase.resting) {
      if (state.remainingSeconds <= 3.0) {
        return isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
      }
      return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    }
    final remainingRatio = state.phaseDurationSeconds > 0
        ? (state.remainingSeconds / state.phaseDurationSeconds).clamp(0.0, 1.0)
        : 1.0;
    if (remainingRatio <= 0.2 || state.remainingSeconds <= 5.0) {
      return isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    }
    if (remainingRatio <= 0.5) {
      return isDark ? const Color(0xFFFFA94D) : const Color(0xFFEA580C);
    }
    return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
  }

  Future<void> _showVoiceTypeSheet() async {
    await _voice.ensureLoaded();
    await _voice.stop();
    final engineInfo = await _voice.getEngineInfo();
    final deviceVoices = await _voice.getInstalledVoices();
    if (!mounted) return;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Coach Voice'),
        message: Text(
          engineInfo.hasHdVoice
              ? 'Natural HD voices ready. Tap any voice to hear a preview.'
              : 'For the most realistic human voice, tap "Download HD Voices" below to install Google Speech voice packs.',
        ),
        actions: [
          ...CoachVoicePreset.values.map((preset) {
            final selected =
                preset == _voice.preset && _voice.selectedVoiceName == null;
            return CupertinoActionSheetAction(
              isDefaultAction: selected,
              onPressed: () async {
                Navigator.of(ctx).pop();
                _voice.markPreviewing();
                await _voice.setSelection(
                  preset: preset,
                  clearVoiceName: true,
                );
                await _voice.speak('Hi! I am your workout coach. Ready to begin?');
              },
              child: Text(selected ? '${preset.label} ✓' : preset.label),
            );
          }),
          ...deviceVoices.take(8).map((v) {
            final selected = v.name == _voice.selectedVoiceName;
            return CupertinoActionSheetAction(
              isDefaultAction: selected,
              onPressed: () async {
                Navigator.of(ctx).pop();
                _voice.markPreviewing();
                final ok = await _voice.setSelection(voiceName: v.name);
                if (ok) {
                  await _voice.speak('Hi! I am your workout coach. Let\'s move together.');
                } else {
                  await _voice.speak('Using your best natural voice.');
                }
              },
              child: Text(selected ? '${v.label} ✓' : v.label),
            );
          }),
          CupertinoActionSheetAction(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _voice.openTtsSettings();
            },
            child: const Text('Download HD Voices (Device Settings)'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              _voice.markPreviewing();
              await _voice.clearVoice();
              await _voice.speak('Voice reset to your best natural default.');
            },
            child: const Text('Reset / Clear Voice'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
  }

  Future<void> _showTrainerGenderSheet() async {
    final chosen = await showCupertinoModalPopup<TrainerGender>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(context.tr('ex_trainer_gender_title')),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(TrainerGender.female),
            child: Text(context.tr('ex_trainer_female')),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(TrainerGender.male),
            child: Text(context.tr('ex_trainer_male')),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(context.tr('cancel')),
        ),
      ),
    );
    if (chosen == null || chosen == _trainerGender) return;
    await sl<ExerciseRepository>().setTrainerGender(chosen);
    if (mounted) {
      setState(() => _trainerGender = chosen);
    }
  }

  Future<void> _bootstrap() async {
    await _voice.ensureLoaded();
    final repo = sl<ExerciseRepository>();
    try {
      final gender = await repo.getTrainerGender() ?? TrainerGender.female;
      if (mounted) setState(() => _trainerGender = gender);
    } catch (_) {}

    double? weightKg;
    try {
      final entry = await sl<HealthRepository>().getLatestBodyEntry('weight');
      weightKg = entry?.value;
    } catch (_) {}

    if (widget.snapshot != null) {
      final catalog = await repo.loadCatalog();
      if (!mounted) return;
      _bloc.add(WorkoutSessionResumedFromSnapshot(
        snapshot: widget.snapshot!,
        catalogById: catalog.exercisesById,
        weightKg: weightKg,
      ));
    } else if (widget.exercises != null && widget.exercises!.isNotEmpty) {
      final firstCam = widget.exercises!.first.cameraView;
      if (mounted) setState(() => _cameraView = firstCam);
      _bloc.add(WorkoutSessionStarted(
        exercises: widget.exercises!,
        workoutTitle: widget.workoutTitle,
        restDurationSeconds: widget.restDurationSeconds,
        weightKg: weightKg,
      ));
    }

    final seen = await repo.hasSeenSafetyDisclaimer();
    if (!seen && mounted) {
      _bloc.add(const WorkoutSessionPaused());
      await showCupertinoDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(context.tr('ex_safety_disclaimer_title')),
          content: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(context.tr('ex_safety_disclaimer_body')),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.tr('ex_safety_acknowledge')),
            ),
          ],
        ),
      );
      await repo.markSafetyDisclaimerSeen();
      if (mounted) _bloc.add(const WorkoutSessionResumed());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _bloc.add(const WorkoutSessionBackgrounded());
    }
  }

  Future<void> _confirmExit() async {
    final s = _bloc.state;
    if (s.phase == WorkoutSessionPhase.idle ||
        s.phase == WorkoutSessionPhase.completed) {
      if (mounted) context.pop();
      return;
    }

    _bloc.add(const WorkoutSessionPaused());
    final end = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(context.tr('ex_end_confirm_title')),
        content: Text(context.tr('ex_end_confirm_body')),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('cancel')),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('ex_end_confirm_yes')),
          ),
        ],
      ),
    );
    if (end == true) {
      // Early close via X: log if >= 60s active, then exit directly WITHOUT
      // showing the Workout Complete summary screen.
      unawaited(_voice.stop());
      _bloc.add(const WorkoutSessionClosed());
      if (mounted) context.pop();
    }
  }

  String _formatClock(double seconds) {
    final s = seconds.ceil().clamp(0, 35999);
    final mins = s ~/ 60;
    final rem = s % 60;
    if (mins > 0) {
      return '$mins:${rem.toString().padLeft(2, '0')}';
    }
    return '$rem';
  }

  String _formatActiveTime(double seconds) {
    final s = seconds.round().clamp(0, 35999);
    final mins = s ~/ 60;
    final rem = s % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    unawaited(_setKeepScreenOn(false));
    unawaited(_voice.stop());
    WidgetsBinding.instance.removeObserver(this);
    _weightController.dispose();
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appBackground,
      child: BlocProvider<WorkoutSessionBloc>.value(
        value: _bloc,
        child: BlocConsumer<WorkoutSessionBloc, WorkoutSessionState>(
          listener: (context, state) {
            unawaited(_setKeepScreenOn(state.isRunning));
            final ex = state.currentExercise;
            if (ex != null && ex.id != _lastExerciseId) {
              _lastExerciseId = ex.id;
              _lastPhaseIndex = state.currentPhaseIndex;
              setState(() => _cameraView = ex.cameraView);
            } else if (state.phase == WorkoutSessionPhase.exercising &&
                state.currentPhaseIndex != _lastPhaseIndex) {
              _lastPhaseIndex = state.currentPhaseIndex;
              HapticFeedback.lightImpact();
            }
            _handleVoiceCues(state);
          },
          builder: (context, state) {
            if (state.phase == WorkoutSessionPhase.completed) {
              return _buildSummary(context, state);
            }
            return _buildActivePlayer(context, state);
          },
        ),
      ),
    );
  }

  Widget _buildActivePlayer(BuildContext context, WorkoutSessionState state) {
    final ex = state.currentExercise;
    final total = state.exercises.length;
    final style = styleForCategory(ex?.categoryId ?? 'lower_body', 'mint');
    final accent = style.accent(context);
    final timerColor = _timerColorForState(context, state);
    final isRest = state.phase == WorkoutSessionPhase.resting;
    final isGetReady = state.phase == WorkoutSessionPhase.getReady;
    final previewEx = isRest ? state.nextExercise : ex;

    return CupertinoPageScaffold(
      backgroundColor: context.appBackground,
      child: SafeArea(
        child: Column(
          children: [
            // 1. Top Header + Gender + Sound + Segmented Progress Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: context.tr('close'),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                      onPressed: _confirmExit,
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 28,
                        color: context.appSlate,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      total > 0
                          ? context.tr('ex_exercise_of', {
                              'current': state.currentIndex + 1,
                              'total': total,
                            })
                          : state.workoutTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Choose voice type',
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(44, 48),
                      onPressed: _showVoiceTypeSheet,
                      child: Icon(
                        CupertinoIcons.mic_fill,
                        size: 20,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: context.tr('ex_trainer_gender_title'),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                      onPressed: _showTrainerGenderSheet,
                      child: Icon(
                        CupertinoIcons.person_crop_circle,
                        size: 22,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: state.soundEnabled ? 'Mute voice' : 'Unmute voice',
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                      onPressed: () =>
                          _bloc.add(const WorkoutSessionSoundToggled()),
                      child: Icon(
                        state.soundEnabled
                            ? CupertinoIcons.speaker_2_fill
                            : CupertinoIcons.speaker_slash_fill,
                        size: 22,
                        color: state.soundEnabled ? accent : context.appSlate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (total > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenSide,
                ),
                child: Row(
                  children: List.generate(total, (i) {
                    final filled = i < state.currentIndex ||
                        (i == state.currentIndex &&
                            state.phase == WorkoutSessionPhase.resting);
                    final active = i == state.currentIndex && !filled;
                    return Expanded(
                      child: Container(
                        height: 6,
                        margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
                        decoration: BoxDecoration(
                          color: filled
                              ? timerColor
                              : active
                                  ? timerColor.withAlpha(110)
                                  : context.appBorderColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            const SizedBox(height: 12),

            // 2. Animated Moving Exercise Illustration Stage (~48% height)
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenSide,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LottieTrainerView(
                        exerciseId: previewEx?.id ?? '',
                        gender: _trainerGender,
                        cameraView: _cameraView,
                        clipTimeSeconds: state.clipTimeSeconds,
                        loopDurationSeconds:
                            previewEx?.loopDurationSeconds ?? 4.0,
                        isPlaying: state.isRunning,
                        stepTexts: (previewEx?.phases ?? const [])
                            .map((p) => context.tr(p.textKey))
                            .toList(),
                        accentColor: timerColor,
                      ),
                    ),
                    if (isRest && state.nextExercise != null)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.appSurface.withAlpha(235),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            context.tr('ex_rest_next', {
                              'name': context.tr(state.nextExercise!.nameKey),
                            }),
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: timerColor,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 12,
                      bottom: 12,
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
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: context.appSurface.withAlpha(235),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: timerColor.withAlpha(80),
                              ),
                              boxShadow: context.appCardShadow,
                            ),
                            child: Icon(
                              CupertinoIcons.rotate_right_fill,
                              size: 19,
                              color: timerColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. All Instructions + Real-time Circular Percent Timer + Controls
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenSide,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Show ALL ordered instructions cleanly above the timer
                    if (isGetReady)
                      Text(
                        context.tr('ex_get_ready'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Baloo 2',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: timerColor,
                        ),
                      )
                    else if (isRest)
                      Text(
                        context.tr('ex_rest'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Baloo 2',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: timerColor,
                        ),
                      )
                    else if (ex != null && ex.phases.isNotEmpty)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(ex.phases.length, (i) {
                          final active = i == state.currentPhaseIndex;
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? timerColor.withAlpha(32)
                                  : context.appSurface.withAlpha(180),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active
                                    ? timerColor.withAlpha(140)
                                    : context.appBorderColor,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 18,
                                  height: 18,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? timerColor
                                        : context.appBorderColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: active
                                          ? const Color(0xFFFFFFFF)
                                          : context.appSlate,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    context.tr(ex.phases[i].textKey),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      fontSize: 12.5,
                                      color: active
                                          ? context.appInk
                                          : context.appSlate,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),

                    // Zero-lag real-time circular percent fill ring
                    _LiveCountdownRing(
                      progress: state.phaseProgress,
                      ringColor: timerColor,
                      trackColor: timerColor.withAlpha(38),
                      size: 152,
                      strokeWidth: 13,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatClock(state.remainingSeconds),
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontWeight: FontWeight.w700,
                              fontSize: 52,
                              height: 1.0,
                              color: timerColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (!isRest &&
                              !isGetReady &&
                              ex?.mode == ExerciseMode.reps)
                            Text(
                              context.tr('ex_rep_of', {
                                'current': state.currentRep,
                                'total': ex!.reps,
                              }),
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: context.appSlate,
                              ),
                            )
                          else
                            Text(
                              '${(state.phaseProgress * 100).round()}%',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: context.appSlate,
                              ),
                            ),
                        ],
                      ),
                    ),

                    if (isRest)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PillButton(
                            label: context.tr('ex_plus_15s'),
                            variant: PillButtonVariant.secondary,
                            onPressed: () => _bloc.add(
                              const WorkoutSessionRestExtended(
                                extraSeconds: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          PillButton(
                            label: context.tr('ex_skip_rest'),
                            onPressed: () => _bloc.add(
                              const WorkoutSessionRestSkipped(),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _CircleControlButton(
                            icon: CupertinoIcons.backward_end_fill,
                            label: context.tr('back'),
                            size: 54,
                            color: context.appSurface,
                            iconColor: context.appInk,
                            onTap: () => _bloc.add(
                              const WorkoutSessionPreviousPressed(),
                            ),
                          ),
                          const SizedBox(width: 24),
                          _CircleControlButton(
                            icon: state.isPaused
                                ? CupertinoIcons.play_fill
                                : CupertinoIcons.pause_fill,
                            label: state.isPaused ? 'Play' : 'Pause',
                            size: 72,
                            color: timerColor,
                            iconColor: const Color(0xFFFFFFFF),
                            onTap: () => _bloc.add(
                              const WorkoutSessionPauseToggled(),
                            ),
                          ),
                          const SizedBox(width: 24),
                          _CircleControlButton(
                            icon: CupertinoIcons.forward_end_fill,
                            label: context.tr('next'),
                            size: 54,
                            color: context.appSurface,
                            iconColor: context.appInk,
                            onTap: () => _bloc.add(
                              const WorkoutSessionNextPressed(),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, WorkoutSessionState state) {
    final hasWeight = state.weightKg != null && state.weightKg! > 0;
    final kcalText =
        hasWeight ? '${state.estimatedCalories.round()} kcal' : '—';
    final completedExercises =
        state.exercises.take(state.completedCount).toList();

    return CupertinoPageScaffold(
      backgroundColor: context.appBackground,
      child: SafeArea(
        child: Column(
          children: [
            // Top-left Close / Back button on Workout Complete screen
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: context.tr('close'),
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                      onPressed: () {
                        _bloc.add(const WorkoutSessionClosed());
                        context.pop();
                      },
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 28,
                        color: context.appSlate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenSide,
                  0,
                  AppSpacing.screenSide,
                  28,
                ),
                children: [
                  const Center(
                    child: MascotWidget(
                      state: MascotState.cheer,
                      size: 112,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('ex_summary_title'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Baloo 2',
                      fontWeight: FontWeight.w700,
                      fontSize: 28,
                      color: context.appInk,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _SummaryStatTile(
                        label: context.tr('ex_summary_active_time'),
                        value: _formatActiveTime(state.totalActiveSeconds),
                      ),
                      const SizedBox(width: 10),
                      _SummaryStatTile(
                        label: context.tr('ex_summary_exercises_done'),
                        value:
                            '${state.completedCount}/${state.exercises.length}',
                      ),
                      const SizedBox(width: 10),
                      _SummaryStatTile(
                        label: context.tr('ex_summary_calories'),
                        value: kcalText,
                      ),
                    ],
                  ),
                  if (completedExercises.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Completed Exercises',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...completedExercises.map((ex) {
                      final exKcal = CalorieEstimator.estimateSingle(
                        met: ex.met,
                        activeSeconds: ex.targetDurationSeconds,
                        weightKg: state.weightKg,
                      );
                      final detailText = ex.mode == ExerciseMode.hold
                          ? '${ex.seconds}s hold'
                          : '${ex.reps} reps';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: context.appSurface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: context.appBorderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              color: context.isDarkMode
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF059669),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(ex.nameKey),
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                      color: context.appInk,
                                    ),
                                  ),
                                  Text(
                                    detailText,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: context.appSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              hasWeight ? '${exKcal.round()} kcal' : '—',
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: context.appInk,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (!hasWeight && !_weightPromptDismissed) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.appSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: context.appBorderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('ex_summary_weight_prompt'),
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: context.appInk,
                            ),
                          ),
                          const SizedBox(height: 10),
                          CupertinoTextField(
                            controller: _weightController,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            placeholder: 'kg',
                            padding: const EdgeInsets.all(12),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              CupertinoButton(
                                onPressed: () => setState(
                                  () => _weightPromptDismissed = true,
                                ),
                                child: Text(
                                  context.tr('ex_summary_weight_skip'),
                                ),
                              ),
                              CupertinoButton.filled(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                onPressed: () {
                                  final parsed = double.tryParse(
                                    _weightController.text.trim(),
                                  );
                                  if (parsed != null && parsed > 0) {
                                    _bloc.add(
                                      WorkoutSessionWeightUpdated(parsed),
                                    );
                                  }
                                  setState(
                                    () => _weightPromptDismissed = true,
                                  );
                                },
                                child: Text(
                                  context.tr('ex_summary_weight_save'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  PillButton(
                    label: context.tr('done'),
                    onPressed: () {
                      _bloc.add(const WorkoutSessionClosed());
                      context.pop();
                    },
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

class _LiveCountdownRing extends StatelessWidget {
  const _LiveCountdownRing({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
    required this.size,
    required this.strokeWidth,
    required this.child,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;
  final double size;
  final double strokeWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _LiveCountdownRingPainter(
              progress: progress.clamp(0.0, 1.0),
              ringColor: ringColor,
              trackColor: trackColor,
              strokeWidth: strokeWidth,
            ),
          ),
          Center(child: child),
        ],
      ),
    );
  }
}

class _LiveCountdownRingPainter extends CustomPainter {
  const _LiveCountdownRingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiveCountdownRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _CircleControlButton extends StatelessWidget {
  const _CircleControlButton({
    required this.icon,
    required this.label,
    required this.size,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final double size;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: context.appCardShadow,
          ),
          child: Icon(icon, size: size * 0.42, color: iconColor),
        ),
      ),
    );
  }
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.appBorderColor),
          boxShadow: context.appCardShadow,
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Baloo 2',
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: context.appInk,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
                color: context.appSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
