import 'package:bloomi/features/exercise/data/models/exercise_models.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_session_store.dart';

abstract class ExerciseRepository implements ExerciseSessionStore {
  Future<ExerciseCatalog> loadCatalog();
  Future<int> getDefaultRestSeconds();
  Future<void> setDefaultRestSeconds(int seconds);
  Future<bool> getSoundEnabled();
  Future<void> setSoundEnabled(bool enabled);
  Future<TrainerGender?> getTrainerGender();
  Future<void> setTrainerGender(TrainerGender gender);
  Future<bool> hasSeenSafetyDisclaimer();
  Future<void> markSafetyDisclaimerSeen();
}
