import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_session_store.dart';
import 'package:bloomi/features/exercise/domain/services/session_clock.dart';
import 'package:bloomi/features/exercise/presentation/bloc/workout_session_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeClock implements SessionClock {
  Duration _elapsed = Duration.zero;
  int _epochMs = 1700000000000;

  void advance(Duration d) {
    _elapsed += d;
    _epochMs += d.inMilliseconds;
  }

  @override
  Duration get now => _elapsed;

  @override
  int get epochMs => _epochMs;
}

class _InMemorySessionStore implements ExerciseSessionStore {
  WorkoutSessionSnapshot? saved;
  int saveCount = 0;
  int clearCount = 0;

  @override
  Future<void> clearSnapshot() async {
    clearCount++;
    saved = null;
  }

  @override
  Future<WorkoutSessionSnapshot?> loadSnapshot() async => saved;

  @override
  Future<void> saveSnapshot(WorkoutSessionSnapshot snapshot) async {
    saveCount++;
    saved = snapshot;
  }
}

class _LoggedCall {
  _LoggedCall({
    required this.type,
    required this.durationMinutes,
    required this.calories,
    required this.recordedAt,
    required this.source,
  });

  final String type;
  final int durationMinutes;
  final double calories;
  final DateTime recordedAt;
  final String source;
}

void main() {
  const squat = Exercise(
    id: 'squat',
    categoryId: 'lower_body',
    nameKey: 'exercise_squat',
    difficulty: ExerciseDifficulty.beginner,
    mode: ExerciseMode.reps,
    reps: 10,
    seconds: 0,
    restSec: 20,
    met: 5.0,
    muscles: ['quads', 'glutes'],
    safetyKey: 'safety_squat',
    cameraView: TrainerCameraView.side,
    clipName: 'squat',
    phases: [
      ExercisePhase(textKey: 'squatLower', seconds: 2.0),
      ExercisePhase(textKey: 'squatHold', seconds: 0.5),
      ExercisePhase(textKey: 'squatRise', seconds: 1.5),
    ],
  );

  const plank = Exercise(
    id: 'plank',
    categoryId: 'core',
    nameKey: 'exercise_plank',
    difficulty: ExerciseDifficulty.beginner,
    mode: ExerciseMode.hold,
    reps: 0,
    seconds: 30,
    restSec: 20,
    met: 4.0,
    muscles: ['core'],
    safetyKey: 'safety_plank',
    cameraView: TrainerCameraView.side,
    clipName: 'plank',
    phases: [
      ExercisePhase(textKey: 'plankHold', seconds: 3.0),
    ],
  );

  Future<void> advanceAndTick(
    WorkoutSessionBloc bloc,
    _FakeClock clock,
    Duration d,
  ) async {
    clock.advance(d);
    bloc.add(const WorkoutSessionTicked());
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('full session flows getReady -> exercising -> resting -> exercising -> completed with no rest after last and logs once', () async {
    final clock = _FakeClock();
    final store = _InMemorySessionStore();
    final logs = <_LoggedCall>[];

    final bloc = WorkoutSessionBloc(
      clock: clock,
      sessionStore: store,
      autoStartTicker: false,
      workoutLogger: ({
        required type,
        required durationMinutes,
        required calories,
        required recordedAt,
        required source,
      }) async {
        logs.add(_LoggedCall(
          type: type,
          durationMinutes: durationMinutes,
          calories: calories,
          recordedAt: recordedAt,
          source: source,
        ));
      },
    );

    bloc.add(const WorkoutSessionStarted(
      exercises: [squat, plank],
      workoutTitle: 'Full Body Pilot',
      restDurationSeconds: 20,
      weightKg: 70,
    ));
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.phase, WorkoutSessionPhase.getReady);
    expect(bloc.state.remainingSeconds, closeTo(5.0, 0.01));

    // Finish 5s getReady -> auto starts squat (40s = 10 reps * 4s)
    await advanceAndTick(bloc, clock, const Duration(seconds: 5));
    expect(bloc.state.phase, WorkoutSessionPhase.exercising);
    expect(bloc.state.currentExercise?.id, 'squat');
    expect(bloc.state.phaseDurationSeconds, closeTo(40.0, 0.01));

    // Advance 2.2s into squat -> phase 1 (squatHold)
    await advanceAndTick(bloc, clock, const Duration(milliseconds: 2200));
    expect(bloc.state.currentPhaseTextKey, 'squatHold');
    expect(bloc.state.clipTimeSeconds, closeTo(2.2, 0.01));
    expect(bloc.state.currentRep, 1);

    // Finish remaining 37.8s of squat -> auto enters resting (20s)
    await advanceAndTick(bloc, clock, const Duration(milliseconds: 37800));
    expect(bloc.state.phase, WorkoutSessionPhase.resting);
    expect(bloc.state.remainingSeconds, closeTo(20.0, 0.01));
    expect(bloc.state.completedCount, 1);
    expect(bloc.state.totalActiveSeconds, closeTo(40.0, 0.01));

    // Advance 18s of rest -> 2s left, triggers beep second 2
    await advanceAndTick(bloc, clock, const Duration(seconds: 18));
    expect(bloc.state.phase, WorkoutSessionPhase.resting);
    expect(bloc.state.lastBeepSecond, 2);
    // Rest time must NOT add to active seconds
    expect(bloc.state.totalActiveSeconds, closeTo(40.0, 0.01));

    // Finish rest -> auto starts plank (30s)
    await advanceAndTick(bloc, clock, const Duration(seconds: 2));
    expect(bloc.state.phase, WorkoutSessionPhase.exercising);
    expect(bloc.state.currentExercise?.id, 'plank');

    // Finish plank -> completed immediately (NO rest after last exercise)
    await advanceAndTick(bloc, clock, const Duration(seconds: 30));
    expect(bloc.state.phase, WorkoutSessionPhase.completed);
    expect(bloc.state.completedCount, 2);
    expect(bloc.state.totalActiveSeconds, closeTo(70.0, 0.01));
    expect(bloc.state.hasLoggedWorkout, isTrue);
    expect(logs.length, 1);
    expect(logs.first.source, 'guided_exercise');
    expect(logs.first.type, 'Full Body Pilot');
    // Expected calories: (5*40 + 4*30) / 3600 * 70 = 320 / 3600 * 70 = 6.222 kcal
    expect(logs.first.calories, closeTo(320 / 3600 * 70, 0.05));
    expect(store.saved, isNull); // cleared on completion

    // Extra ticks / end call must NOT double-log
    await advanceAndTick(bloc, clock, const Duration(seconds: 10));
    bloc.add(const WorkoutSessionEnded());
    await Future<void>.delayed(Duration.zero);
    expect(logs.length, 1);

    await bloc.close();
  });

  test('pause freezes timer, clipTimeSeconds, and caption; backgrounding does not auto-resume', () async {
    final clock = _FakeClock();
    final bloc = WorkoutSessionBloc(clock: clock, autoStartTicker: false);

    bloc.add(const WorkoutSessionStarted(
      exercises: [squat],
      restDurationSeconds: 20,
    ));
    await Future<void>.delayed(Duration.zero);

    await advanceAndTick(bloc, clock, const Duration(seconds: 5));
    await advanceAndTick(bloc, clock, const Duration(milliseconds: 1500));

    final beforePauseRemaining = bloc.state.remainingSeconds;
    final beforePauseClip = bloc.state.clipTimeSeconds;
    final beforePauseCaption = bloc.state.currentPhaseTextKey;

    bloc.add(const WorkoutSessionBackgrounded());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isPaused, isTrue);

    // Time passes while backgrounded/paused -> nothing advances
    await advanceAndTick(bloc, clock, const Duration(seconds: 15));
    expect(bloc.state.isPaused, isTrue);
    expect(bloc.state.remainingSeconds, beforePauseRemaining);
    expect(bloc.state.clipTimeSeconds, beforePauseClip);
    expect(bloc.state.currentPhaseTextKey, beforePauseCaption);

    // Manual resume picks up from the exact point
    bloc.add(const WorkoutSessionResumed());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isPaused, isFalse);

    await advanceAndTick(bloc, clock, const Duration(seconds: 1));
    expect(bloc.state.clipTimeSeconds, closeTo(2.5, 0.01));
    expect(bloc.state.currentPhaseTextKey, 'squatRise');

    await bloc.close();
  });

  test('skip rest and +15s rest work as expected; rest clamps to 10-90s', () async {
    final clock = _FakeClock();
    final bloc = WorkoutSessionBloc(clock: clock, autoStartTicker: false);

    bloc.add(const WorkoutSessionStarted(
      exercises: [squat, plank],
      restDurationSeconds: 5, // clamps to 10
    ));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.restDurationSeconds, 10);

    bloc.add(const WorkoutSessionRestDurationChanged(120)); // clamps to 90
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.restDurationSeconds, 90);

    bloc.add(const WorkoutSessionRestDurationChanged(20));
    await Future<void>.delayed(Duration.zero);

    // Enter resting after squat
    await advanceAndTick(bloc, clock, const Duration(seconds: 5));
    await advanceAndTick(bloc, clock, const Duration(seconds: 40));
    expect(bloc.state.phase, WorkoutSessionPhase.resting);
    expect(bloc.state.remainingSeconds, closeTo(20.0, 0.01));

    // +15s rest
    bloc.add(const WorkoutSessionRestExtended(extraSeconds: 15));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.remainingSeconds, closeTo(35.0, 0.01));

    // Skip rest jumps straight to plank
    bloc.add(const WorkoutSessionRestSkipped());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.phase, WorkoutSessionPhase.exercising);
    expect(bloc.state.currentExercise?.id, 'plank');

    await bloc.close();
  });

  test('early end logs only when active time >= 60s, and logs exactly once', () async {
    final clock1 = _FakeClock();
    final logs1 = <_LoggedCall>[];
    final blocShort = WorkoutSessionBloc(
      clock: clock1,
      autoStartTicker: false,
      workoutLogger: ({
        required type,
        required durationMinutes,
        required calories,
        required recordedAt,
        required source,
      }) async {
        logs1.add(_LoggedCall(
          type: type,
          durationMinutes: durationMinutes,
          calories: calories,
          recordedAt: recordedAt,
          source: source,
        ));
      },
    );

    blocShort.add(const WorkoutSessionStarted(exercises: [squat, plank], weightKg: 70));
    await Future<void>.delayed(Duration.zero);
    await advanceAndTick(blocShort, clock1, const Duration(seconds: 5));
    await advanceAndTick(blocShort, clock1, const Duration(seconds: 30));
    blocShort.add(const WorkoutSessionEnded());
    await Future<void>.delayed(Duration.zero);
    expect(blocShort.state.phase, WorkoutSessionPhase.completed);
    expect(logs1, isEmpty); // < 60s active time
    await blocShort.close();

    final clock2 = _FakeClock();
    final logs2 = <_LoggedCall>[];
    final blocLong = WorkoutSessionBloc(
      clock: clock2,
      autoStartTicker: false,
      workoutLogger: ({
        required type,
        required durationMinutes,
        required calories,
        required recordedAt,
        required source,
      }) async {
        logs2.add(_LoggedCall(
          type: type,
          durationMinutes: durationMinutes,
          calories: calories,
          recordedAt: recordedAt,
          source: source,
        ));
      },
    );

    blocLong.add(const WorkoutSessionStarted(
      exercises: [squat, plank],
      weightKg: 70,
      restDurationSeconds: 10,
    ));
    await Future<void>.delayed(Duration.zero);
    await advanceAndTick(blocLong, clock2, const Duration(seconds: 5));
    await advanceAndTick(blocLong, clock2, const Duration(seconds: 40)); // squat done (40s active)
    await advanceAndTick(blocLong, clock2, const Duration(seconds: 10)); // rest done
    await advanceAndTick(blocLong, clock2, const Duration(seconds: 22)); // 62s active
    blocLong.add(const WorkoutSessionEnded());
    await Future<void>.delayed(Duration.zero);
    expect(logs2.length, 1);
    expect(logs2.first.source, 'guided_exercise');
    await blocLong.close();
  });

  test('snapshot save and resume restores exact exercise and elapsed time in paused state', () async {
    final clock = _FakeClock();
    final store = _InMemorySessionStore();
    final bloc = WorkoutSessionBloc(
      clock: clock,
      sessionStore: store,
      autoStartTicker: false,
    );

    bloc.add(const WorkoutSessionStarted(
      exercises: [squat, plank],
      workoutTitle: 'Saved Session',
      restDurationSeconds: 25,
    ));
    await Future<void>.delayed(Duration.zero);
    await advanceAndTick(bloc, clock, const Duration(seconds: 5));
    await advanceAndTick(bloc, clock, const Duration(seconds: 12));
    bloc.add(const WorkoutSessionPaused());
    await Future<void>.delayed(Duration.zero);

    final snap = await store.loadSnapshot();
    expect(snap, isNotNull);
    expect(snap!.phase, WorkoutSessionPhase.exercising);
    expect(snap.phaseElapsedSeconds, closeTo(12.0, 0.01));
    await bloc.close();

    // Simulate fresh app restart restoring snapshot
    final bloc2 = WorkoutSessionBloc(
      clock: clock,
      sessionStore: store,
      autoStartTicker: false,
    );
    bloc2.add(WorkoutSessionResumedFromSnapshot(
      snapshot: snap,
      catalogById: const {'squat': squat, 'plank': plank},
    ));
    await Future<void>.delayed(Duration.zero);

    expect(bloc2.state.isPaused, isTrue);
    expect(bloc2.state.currentExercise?.id, 'squat');
    expect(bloc2.state.phaseElapsedSeconds, closeTo(12.0, 0.01));
    expect(bloc2.state.restDurationSeconds, 25);
    await bloc2.close();
  });
}
