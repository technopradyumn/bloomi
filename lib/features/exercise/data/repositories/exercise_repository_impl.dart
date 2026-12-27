import 'package:bloomi/features/exercise/data/datasources/exercise_local_data_source.dart';
import 'package:bloomi/features/exercise/data/models/exercise_models.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_repository.dart';

class ExerciseRepositoryImpl implements ExerciseRepository {
  ExerciseRepositoryImpl(this._localDataSource);

  final ExerciseLocalDataSource _localDataSource;

  @override
  Future<ExerciseCatalog> loadCatalog() => _localDataSource.loadCatalog();

  @override
  Future<void> saveSnapshot(WorkoutSessionSnapshot snapshot) =>
      _localDataSource.saveSnapshot(snapshot);

  @override
  Future<WorkoutSessionSnapshot?> loadSnapshot() =>
      _localDataSource.loadSnapshot();

  @override
  Future<void> clearSnapshot() => _localDataSource.clearSnapshot();

  @override
  Future<int> getDefaultRestSeconds() async =>
      _localDataSource.getDefaultRestSeconds();

  @override
  Future<void> setDefaultRestSeconds(int seconds) =>
      _localDataSource.setDefaultRestSeconds(seconds);

  @override
  Future<bool> getSoundEnabled() async => _localDataSource.getSoundEnabled();

  @override
  Future<void> setSoundEnabled(bool enabled) =>
      _localDataSource.setSoundEnabled(enabled);

  @override
  Future<TrainerGender?> getTrainerGender() async =>
      _localDataSource.getTrainerGender();

  @override
  Future<void> setTrainerGender(TrainerGender gender) =>
      _localDataSource.setTrainerGender(gender);

  @override
  Future<bool> hasSeenSafetyDisclaimer() async =>
      _localDataSource.hasSeenSafetyDisclaimer();

  @override
  Future<void> markSafetyDisclaimerSeen() =>
      _localDataSource.markSafetyDisclaimerSeen();
}
