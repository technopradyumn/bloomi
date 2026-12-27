import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';

/// Persistence contract for saving/restoring a small session snapshot so a
/// killed app can offer to resume.
abstract class ExerciseSessionStore {
  Future<void> saveSnapshot(WorkoutSessionSnapshot snapshot);
  Future<WorkoutSessionSnapshot?> loadSnapshot();
  Future<void> clearSnapshot();
}

/// Callback invoked at most once per session to record the workout into
/// `HealthRepository.logWorkout` with `source: 'guided_exercise'`.
typedef GuidedWorkoutLogger = Future<void> Function({
  required String type,
  required int durationMinutes,
  required double calories,
  required DateTime recordedAt,
  required String source,
});
