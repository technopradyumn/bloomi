import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:equatable/equatable.dart';

enum ExerciseDifficulty { beginner, intermediate, advanced }

enum ExerciseMode { reps, hold }

class ExercisePhase extends Equatable {
  const ExercisePhase({
    required this.textKey,
    required this.seconds,
  });

  final String textKey;
  final double seconds;

  @override
  List<Object?> get props => [textKey, seconds];
}

class ExerciseCategory extends Equatable {
  const ExerciseCategory({
    required this.id,
    required this.nameKey,
    required this.colorToken,
    required this.exerciseIds,
  });

  final String id;
  final String nameKey;
  final String colorToken;
  final List<String> exerciseIds;

  @override
  List<Object?> get props => [id, nameKey, colorToken, exerciseIds];
}

class Exercise extends Equatable {
  const Exercise({
    required this.id,
    required this.categoryId,
    required this.nameKey,
    required this.difficulty,
    required this.mode,
    required this.reps,
    required this.seconds,
    required this.restSec,
    required this.met,
    required this.muscles,
    required this.safetyKey,
    required this.cameraView,
    required this.clipName,
    required this.phases,
  });

  final String id;
  final String categoryId;
  final String nameKey;
  final ExerciseDifficulty difficulty;
  final ExerciseMode mode;
  final int reps;
  final int seconds;
  final int restSec;
  final double met;
  final List<String> muscles;
  final String safetyKey;
  final TrainerCameraView cameraView;
  final String clipName;
  final List<ExercisePhase> phases;

  /// Length of one animation loop in seconds (sum of ordered phase durations).
  double get loopDurationSeconds {
    final total = phases.fold<double>(0.0, (sum, p) => sum + p.seconds);
    return total > 0 ? total : 1.0;
  }

  /// Active exercise duration in seconds.
  /// For `reps` mode: `reps * loopDurationSeconds`.
  /// For `hold` mode: `seconds`.
  double get targetDurationSeconds {
    if (mode == ExerciseMode.hold) {
      return seconds > 0 ? seconds.toDouble() : loopDurationSeconds;
    }
    final effectiveReps = reps > 0 ? reps : 1;
    return effectiveReps * loopDurationSeconds;
  }

  /// Returns the phase index corresponding to a given elapsed active time.
  int phaseIndexForElapsed(double activeElapsedSeconds) {
    if (phases.isEmpty) return 0;
    final loop = loopDurationSeconds;
    final t = (activeElapsedSeconds >= 0 ? activeElapsedSeconds : 0.0) % loop;
    double cursor = 0.0;
    for (int i = 0; i < phases.length; i++) {
      cursor += phases[i].seconds;
      if (t < cursor) return i;
    }
    return phases.length - 1;
  }

  /// Returns the exact clip playback timestamp for `TrainerView`.
  double clipTimeForElapsed(double activeElapsedSeconds) {
    final safe = activeElapsedSeconds >= 0 ? activeElapsedSeconds : 0.0;
    return safe % loopDurationSeconds;
  }

  Exercise copyWith({
    int? reps,
    int? seconds,
    int? restSec,
  }) {
    return Exercise(
      id: id,
      categoryId: categoryId,
      nameKey: nameKey,
      difficulty: difficulty,
      mode: mode,
      reps: reps ?? this.reps,
      seconds: seconds ?? this.seconds,
      restSec: restSec ?? this.restSec,
      met: met,
      muscles: muscles,
      safetyKey: safetyKey,
      cameraView: cameraView,
      clipName: clipName,
      phases: phases,
    );
  }

  @override
  List<Object?> get props => [
        id,
        categoryId,
        nameKey,
        difficulty,
        mode,
        reps,
        seconds,
        restSec,
        met,
        muscles,
        safetyKey,
        cameraView,
        clipName,
        phases,
      ];
}

enum WorkoutSessionPhase {
  idle,
  getReady,
  exercising,
  resting,
  completed,
}

class WorkoutSessionSnapshot extends Equatable {
  const WorkoutSessionSnapshot({
    required this.sessionId,
    required this.workoutTitle,
    required this.exerciseIds,
    required this.currentIndex,
    required this.phase,
    required this.phaseElapsedSeconds,
    required this.phaseDurationSeconds,
    required this.totalActiveSeconds,
    required this.restDurationSeconds,
    required this.savedAtEpochMs,
    this.weightedMetActiveSum = 0.0,
    this.completedCount = 0,
    this.hasLoggedWorkout = false,
  });

  final String sessionId;
  final String workoutTitle;
  final List<String> exerciseIds;
  final int currentIndex;
  final WorkoutSessionPhase phase;
  final double phaseElapsedSeconds;
  final double phaseDurationSeconds;
  final double totalActiveSeconds;
  final int restDurationSeconds;
  final int savedAtEpochMs;
  final double weightedMetActiveSum;
  final int completedCount;
  final bool hasLoggedWorkout;

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'workoutTitle': workoutTitle,
        'exerciseIds': exerciseIds,
        'currentIndex': currentIndex,
        'phase': phase.name,
        'phaseElapsedSeconds': phaseElapsedSeconds,
        'phaseDurationSeconds': phaseDurationSeconds,
        'totalActiveSeconds': totalActiveSeconds,
        'restDurationSeconds': restDurationSeconds,
        'savedAtEpochMs': savedAtEpochMs,
        'weightedMetActiveSum': weightedMetActiveSum,
        'completedCount': completedCount,
        'hasLoggedWorkout': hasLoggedWorkout,
      };

  factory WorkoutSessionSnapshot.fromJson(Map<String, dynamic> json) {
    final phaseName = json['phase'] as String? ?? 'idle';
    final phase = WorkoutSessionPhase.values.firstWhere(
      (e) => e.name == phaseName,
      orElse: () => WorkoutSessionPhase.idle,
    );
    return WorkoutSessionSnapshot(
      sessionId: json['sessionId'] as String? ?? '',
      workoutTitle: json['workoutTitle'] as String? ?? 'Guided Workout',
      exerciseIds: (json['exerciseIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
      phase: phase,
      phaseElapsedSeconds:
          (json['phaseElapsedSeconds'] as num?)?.toDouble() ?? 0.0,
      phaseDurationSeconds:
          (json['phaseDurationSeconds'] as num?)?.toDouble() ?? 0.0,
      totalActiveSeconds:
          (json['totalActiveSeconds'] as num?)?.toDouble() ?? 0.0,
      restDurationSeconds: (json['restDurationSeconds'] as num?)?.toInt() ?? 20,
      savedAtEpochMs: (json['savedAtEpochMs'] as num?)?.toInt() ?? 0,
      weightedMetActiveSum:
          (json['weightedMetActiveSum'] as num?)?.toDouble() ?? 0.0,
      completedCount: (json['completedCount'] as num?)?.toInt() ?? 0,
      hasLoggedWorkout: json['hasLoggedWorkout'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        sessionId,
        workoutTitle,
        exerciseIds,
        currentIndex,
        phase,
        phaseElapsedSeconds,
        phaseDurationSeconds,
        totalActiveSeconds,
        restDurationSeconds,
        savedAtEpochMs,
        weightedMetActiveSum,
        completedCount,
        hasLoggedWorkout,
      ];
}
