import 'package:bloomi/features/exercise/domain/services/calorie_estimator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CalorieEstimator', () {
    test('computes MET * weightKg * activeHours accurately', () {
      // 5.0 MET * 70 kg * 0.5 hr (1800 s) = 175 kcal
      final kcal = CalorieEstimator.estimateSingle(
        met: 5.0,
        activeSeconds: 1800,
        weightKg: 70,
      );
      expect(kcal, closeTo(175.0, 0.001));
    });

    test('computes weighted multi-exercise calories excluding rest', () {
      // Exercise 1: 4 MET for 60s = 240 MET-s
      // Exercise 2: 8 MET for 30s = 240 MET-s
      // Total: 480 / 3600 * 60 kg = 8.0 kcal
      final kcal = CalorieEstimator.estimateCalories(
        weightedMetActiveSeconds: 480,
        weightKg: 60,
      );
      expect(kcal, closeTo(8.0, 0.001));
    });

    test('returns 0 when weight is null, zero, or negative', () {
      expect(
        CalorieEstimator.estimateCalories(
          weightedMetActiveSeconds: 1800,
          weightKg: null,
        ),
        0.0,
      );
      expect(
        CalorieEstimator.estimateCalories(
          weightedMetActiveSeconds: 1800,
          weightKg: 0,
        ),
        0.0,
      );
      expect(
        CalorieEstimator.estimateSingle(
          met: 6.0,
          activeSeconds: 300,
          weightKg: -5,
        ),
        0.0,
      );
    });
  });
}
