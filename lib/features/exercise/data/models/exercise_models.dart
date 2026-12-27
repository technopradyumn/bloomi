import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';

class ExerciseCatalog {
  const ExerciseCatalog({
    required this.categories,
    required this.exercises,
  });

  final List<ExerciseCategory> categories;
  final List<Exercise> exercises;

  Map<String, Exercise> get exercisesById => {
        for (final e in exercises) e.id: e,
      };

  List<Exercise> exercisesForCategory(String categoryId) =>
      exercises.where((e) => e.categoryId == categoryId).toList();

  Exercise? findExercise(String id) {
    for (final e in exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  ExerciseCategory? findCategory(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  factory ExerciseCatalog.fromJson(Map<String, dynamic> json) {
    final rawCats = json['categories'] as List<dynamic>? ?? const [];
    final rawEx = json['exercises'] as List<dynamic>? ?? const [];

    final categories = rawCats.map((item) {
      final map = item as Map<String, dynamic>;
      return ExerciseCategory(
        id: map['id'] as String? ?? '',
        nameKey: map['nameKey'] as String? ?? '',
        colorToken: map['colorToken'] as String? ?? 'mint',
        exerciseIds: (map['exerciseIds'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
    }).toList();

    final exercises = rawEx.map((item) {
      final map = item as Map<String, dynamic>;
      final diffStr = (map['difficulty'] as String? ?? 'beginner').toLowerCase();
      final difficulty = ExerciseDifficulty.values.firstWhere(
        (d) => d.name == diffStr,
        orElse: () => ExerciseDifficulty.beginner,
      );
      final modeStr = (map['mode'] as String? ?? 'reps').toLowerCase();
      final mode = modeStr == 'hold' ? ExerciseMode.hold : ExerciseMode.reps;
      final camStr = (map['camera'] as String? ?? 'front').toLowerCase();
      final camera =
          camStr == 'side' ? TrainerCameraView.side : TrainerCameraView.front;
      final rawPhases = map['phases'] as List<dynamic>? ?? const [];
      final phases = rawPhases.map((p) {
        final pm = p as Map<String, dynamic>;
        return ExercisePhase(
          textKey: pm['textKey'] as String? ?? '',
          seconds: (pm['seconds'] as num?)?.toDouble() ?? 1.0,
        );
      }).toList();

      return Exercise(
        id: map['id'] as String? ?? '',
        categoryId: map['categoryId'] as String? ?? '',
        nameKey: map['nameKey'] as String? ?? '',
        difficulty: difficulty,
        mode: mode,
        reps: (map['reps'] as num?)?.toInt() ?? 0,
        seconds: (map['seconds'] as num?)?.toInt() ?? 0,
        restSec: (map['restSec'] as num?)?.toInt() ?? 20,
        met: (map['met'] as num?)?.toDouble() ?? 3.5,
        muscles: (map['muscles'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        safetyKey: map['safetyKey'] as String? ?? 'ex_safety_general',
        cameraView: camera,
        clipName: map['clip'] as String? ?? '',
        phases: phases,
      );
    }).toList();

    return ExerciseCatalog(categories: categories, exercises: exercises);
  }
}
