part of 'workout_session_bloc.dart';

class WorkoutSessionState extends Equatable {
  const WorkoutSessionState({
    this.sessionId = '',
    this.workoutTitle = 'Guided Workout',
    this.exercises = const [],
    this.currentIndex = 0,
    this.phase = WorkoutSessionPhase.idle,
    this.isPaused = false,
    this.phaseElapsedSeconds = 0.0,
    this.phaseDurationSeconds = 0.0,
    this.totalActiveSeconds = 0.0,
    this.weightedMetActiveSum = 0.0,
    this.restDurationSeconds = 20,
    this.completedCount = 0,
    this.weightKg,
    this.soundEnabled = true,
    this.hasLoggedWorkout = false,
    this.lastBeepSecond,
  });

  final String sessionId;
  final String workoutTitle;
  final List<Exercise> exercises;
  final int currentIndex;
  final WorkoutSessionPhase phase;
  final bool isPaused;
  final double phaseElapsedSeconds;
  final double phaseDurationSeconds;
  final double totalActiveSeconds;
  final double weightedMetActiveSum;
  final int restDurationSeconds;
  final int completedCount;
  final double? weightKg;
  final bool soundEnabled;
  final bool hasLoggedWorkout;
  final int? lastBeepSecond;

  Exercise? get currentExercise =>
      (currentIndex >= 0 && currentIndex < exercises.length)
          ? exercises[currentIndex]
          : null;

  Exercise? get nextExercise =>
      (currentIndex + 1 >= 0 && currentIndex + 1 < exercises.length)
          ? exercises[currentIndex + 1]
          : null;

  bool get isLastExercise =>
      exercises.isNotEmpty && currentIndex >= exercises.length - 1;

  bool get isRunning =>
      !isPaused &&
      (phase == WorkoutSessionPhase.getReady ||
          phase == WorkoutSessionPhase.exercising ||
          phase == WorkoutSessionPhase.resting);

  double get remainingSeconds =>
      (phaseDurationSeconds - phaseElapsedSeconds).clamp(0.0, double.infinity);

  double get phaseProgress => phaseDurationSeconds > 0
      ? (phaseElapsedSeconds / phaseDurationSeconds).clamp(0.0, 1.0)
      : 0.0;

  /// Exact trainer animation clip time derived directly from the session clock
  /// so timer, trainer, and step caption can never drift.
  double get clipTimeSeconds {
    final ex = currentExercise;
    if (ex == null) return 0.0;
    if (phase == WorkoutSessionPhase.exercising) {
      return ex.clipTimeForElapsed(phaseElapsedSeconds);
    }
    if (phase == WorkoutSessionPhase.resting) {
      final upcoming = nextExercise;
      if (upcoming != null) {
        // Slow preview (0.5x) of next exercise during rest
        return upcoming.clipTimeForElapsed(phaseElapsedSeconds * 0.5);
      }
    }
    return 0.0;
  }

  int get currentPhaseIndex {
    final ex = currentExercise;
    if (ex == null || phase != WorkoutSessionPhase.exercising) return 0;
    return ex.phaseIndexForElapsed(phaseElapsedSeconds);
  }

  String? get currentPhaseTextKey {
    final ex = currentExercise;
    if (ex == null || ex.phases.isEmpty) return null;
    if (phase == WorkoutSessionPhase.getReady) return 'exercise_get_ready';
    if (phase == WorkoutSessionPhase.resting) return 'exercise_rest';
    return ex.phases[currentPhaseIndex].textKey;
  }

  /// Current 1-based rep number for `reps` mode exercises.
  int get currentRep {
    final ex = currentExercise;
    if (ex == null || ex.mode != ExerciseMode.reps) return 0;
    if (phase != WorkoutSessionPhase.exercising) return 0;
    final repIndex = (phaseElapsedSeconds / ex.loopDurationSeconds).floor() + 1;
    return repIndex.clamp(1, ex.reps > 0 ? ex.reps : 1);
  }

  double get estimatedCalories => CalorieEstimator.estimateCalories(
        weightedMetActiveSeconds: weightedMetActiveSum,
        weightKg: weightKg,
      );

  /// Whether the session meets the minimum active threshold to be logged
  /// (either finished naturally or ended early after ≥ 60 s active time).
  bool get shouldLogWorkout =>
      !hasLoggedWorkout &&
      ((phase == WorkoutSessionPhase.completed && totalActiveSeconds > 0) ||
          totalActiveSeconds >= 60.0);

  WorkoutSessionSnapshot toSnapshot(int epochMs) => WorkoutSessionSnapshot(
        sessionId: sessionId,
        workoutTitle: workoutTitle,
        exerciseIds: exercises.map((e) => e.id).toList(),
        currentIndex: currentIndex,
        phase: phase,
        phaseElapsedSeconds: phaseElapsedSeconds,
        phaseDurationSeconds: phaseDurationSeconds,
        totalActiveSeconds: totalActiveSeconds,
        restDurationSeconds: restDurationSeconds,
        savedAtEpochMs: epochMs,
        weightedMetActiveSum: weightedMetActiveSum,
        completedCount: completedCount,
        hasLoggedWorkout: hasLoggedWorkout,
      );

  WorkoutSessionState copyWith({
    String? sessionId,
    String? workoutTitle,
    List<Exercise>? exercises,
    int? currentIndex,
    WorkoutSessionPhase? phase,
    bool? isPaused,
    double? phaseElapsedSeconds,
    double? phaseDurationSeconds,
    double? totalActiveSeconds,
    double? weightedMetActiveSum,
    int? restDurationSeconds,
    int? completedCount,
    double? weightKg,
    bool clearWeight = false,
    bool? soundEnabled,
    bool? hasLoggedWorkout,
    int? lastBeepSecond,
    bool clearLastBeep = false,
  }) {
    return WorkoutSessionState(
      sessionId: sessionId ?? this.sessionId,
      workoutTitle: workoutTitle ?? this.workoutTitle,
      exercises: exercises ?? this.exercises,
      currentIndex: currentIndex ?? this.currentIndex,
      phase: phase ?? this.phase,
      isPaused: isPaused ?? this.isPaused,
      phaseElapsedSeconds: phaseElapsedSeconds ?? this.phaseElapsedSeconds,
      phaseDurationSeconds: phaseDurationSeconds ?? this.phaseDurationSeconds,
      totalActiveSeconds: totalActiveSeconds ?? this.totalActiveSeconds,
      weightedMetActiveSum: weightedMetActiveSum ?? this.weightedMetActiveSum,
      restDurationSeconds: restDurationSeconds ?? this.restDurationSeconds,
      completedCount: completedCount ?? this.completedCount,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hasLoggedWorkout: hasLoggedWorkout ?? this.hasLoggedWorkout,
      lastBeepSecond:
          clearLastBeep ? null : (lastBeepSecond ?? this.lastBeepSecond),
    );
  }

  @override
  List<Object?> get props => [
        sessionId,
        workoutTitle,
        exercises,
        currentIndex,
        phase,
        isPaused,
        phaseElapsedSeconds,
        phaseDurationSeconds,
        totalActiveSeconds,
        weightedMetActiveSum,
        restDurationSeconds,
        completedCount,
        weightKg,
        soundEnabled,
        hasLoggedWorkout,
        lastBeepSecond,
      ];
}
