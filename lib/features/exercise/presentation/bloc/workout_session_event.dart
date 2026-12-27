part of 'workout_session_bloc.dart';

sealed class WorkoutSessionEvent extends Equatable {
  const WorkoutSessionEvent();

  @override
  List<Object?> get props => [];
}

class WorkoutSessionStarted extends WorkoutSessionEvent {
  const WorkoutSessionStarted({
    required this.exercises,
    this.workoutTitle = 'Guided Workout',
    this.restDurationSeconds = 20,
    this.weightKg,
    this.sessionId,
  });

  final List<Exercise> exercises;
  final String workoutTitle;
  final int restDurationSeconds;
  final double? weightKg;
  final String? sessionId;

  @override
  List<Object?> get props => [
        exercises,
        workoutTitle,
        restDurationSeconds,
        weightKg,
        sessionId,
      ];
}

class WorkoutSessionResumedFromSnapshot extends WorkoutSessionEvent {
  const WorkoutSessionResumedFromSnapshot({
    required this.snapshot,
    required this.catalogById,
    this.weightKg,
  });

  final WorkoutSessionSnapshot snapshot;
  final Map<String, Exercise> catalogById;
  final double? weightKg;

  @override
  List<Object?> get props => [snapshot, catalogById, weightKg];
}

class WorkoutSessionTicked extends WorkoutSessionEvent {
  const WorkoutSessionTicked();
}

class WorkoutSessionPauseToggled extends WorkoutSessionEvent {
  const WorkoutSessionPauseToggled();
}

class WorkoutSessionPaused extends WorkoutSessionEvent {
  const WorkoutSessionPaused();
}

class WorkoutSessionResumed extends WorkoutSessionEvent {
  const WorkoutSessionResumed();
}

class WorkoutSessionBackgrounded extends WorkoutSessionEvent {
  const WorkoutSessionBackgrounded();
}

class WorkoutSessionNextPressed extends WorkoutSessionEvent {
  const WorkoutSessionNextPressed();
}

class WorkoutSessionPreviousPressed extends WorkoutSessionEvent {
  const WorkoutSessionPreviousPressed();
}

class WorkoutSessionRestarted extends WorkoutSessionEvent {
  const WorkoutSessionRestarted();
}

class WorkoutSessionRestSkipped extends WorkoutSessionEvent {
  const WorkoutSessionRestSkipped();
}

class WorkoutSessionRestExtended extends WorkoutSessionEvent {
  const WorkoutSessionRestExtended({this.extraSeconds = 15});

  final int extraSeconds;

  @override
  List<Object?> get props => [extraSeconds];
}

class WorkoutSessionRestDurationChanged extends WorkoutSessionEvent {
  const WorkoutSessionRestDurationChanged(this.seconds);

  final int seconds;

  @override
  List<Object?> get props => [seconds];
}

class WorkoutSessionWeightUpdated extends WorkoutSessionEvent {
  const WorkoutSessionWeightUpdated(this.weightKg);

  final double? weightKg;

  @override
  List<Object?> get props => [weightKg];
}

class WorkoutSessionSoundToggled extends WorkoutSessionEvent {
  const WorkoutSessionSoundToggled();
}

class WorkoutSessionEnded extends WorkoutSessionEvent {
  const WorkoutSessionEnded();
}

class WorkoutSessionClosed extends WorkoutSessionEvent {
  const WorkoutSessionClosed();
}
