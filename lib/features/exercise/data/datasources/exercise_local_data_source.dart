import 'dart:convert';

import 'package:bloomi/features/exercise/data/models/exercise_models.dart';
import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExerciseLocalDataSource {
  ExerciseLocalDataSource(this._prefs);

  static const String catalogAssetPath = 'assets/data/exercises.json';
  static const String _keySnapshot = 'guided_exercise_session_snapshot_v1';
  static const String _keyDefaultRest = 'guided_exercise_default_rest_sec';
  static const String _keySoundEnabled = 'guided_exercise_sound_enabled';
  static const String _keyTrainerGender = 'guided_exercise_trainer_gender';
  static const String _keySafetySeen = 'guided_exercise_safety_seen';

  final SharedPreferences _prefs;
  ExerciseCatalog? _cachedCatalog;

  Future<ExerciseCatalog> loadCatalog() async {
    if (_cachedCatalog != null) return _cachedCatalog!;
    final raw = await rootBundle.loadString(catalogAssetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final catalog = ExerciseCatalog.fromJson(decoded);
    _cachedCatalog = catalog;
    return catalog;
  }

  Future<void> saveSnapshot(WorkoutSessionSnapshot snapshot) async {
    await _prefs.setString(_keySnapshot, jsonEncode(snapshot.toJson()));
  }

  Future<WorkoutSessionSnapshot?> loadSnapshot() async {
    final raw = _prefs.getString(_keySnapshot);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final snap = WorkoutSessionSnapshot.fromJson(map);
      if (snap.exerciseIds.isEmpty ||
          snap.phase == WorkoutSessionPhase.idle ||
          snap.phase == WorkoutSessionPhase.completed) {
        return null;
      }
      return snap;
    } catch (_) {
      await _prefs.remove(_keySnapshot);
      return null;
    }
  }

  Future<void> clearSnapshot() async {
    await _prefs.remove(_keySnapshot);
  }

  int getDefaultRestSeconds() =>
      (_prefs.getInt(_keyDefaultRest) ?? 20).clamp(10, 90);

  Future<void> setDefaultRestSeconds(int seconds) =>
      _prefs.setInt(_keyDefaultRest, seconds.clamp(10, 90));

  bool getSoundEnabled() => _prefs.getBool(_keySoundEnabled) ?? true;

  Future<void> setSoundEnabled(bool enabled) =>
      _prefs.setBool(_keySoundEnabled, enabled);

  TrainerGender? getTrainerGender() {
    final raw = _prefs.getString(_keyTrainerGender);
    if (raw == 'female') return TrainerGender.female;
    if (raw == 'male') return TrainerGender.male;
    return null;
  }

  Future<void> setTrainerGender(TrainerGender gender) =>
      _prefs.setString(_keyTrainerGender, gender.name);

  bool hasSeenSafetyDisclaimer() => _prefs.getBool(_keySafetySeen) ?? false;

  Future<void> markSafetyDisclaimerSeen() =>
      _prefs.setBool(_keySafetySeen, true);
}
