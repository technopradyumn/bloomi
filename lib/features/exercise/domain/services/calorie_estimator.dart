/// Estimates guided exercise calories using the Compendium formula:
/// `Calories = MET × weightKg × activeHours` (rest time excluded).
abstract final class CalorieEstimator {
  /// Exact calculation: `(Σ met_i * activeSeconds_i) / 3600 * weightKg`.
  static double estimateCalories({
    required double weightedMetActiveSeconds,
    required double? weightKg,
  }) {
    if (weightKg == null || weightKg <= 0 || weightedMetActiveSeconds <= 0) {
      return 0.0;
    }
    return (weightedMetActiveSeconds / 3600.0) * weightKg;
  }

  /// Convenience helper for a single exercise.
  static double estimateSingle({
    required double met,
    required double activeSeconds,
    required double? weightKg,
  }) {
    if (met <= 0 || activeSeconds <= 0 || weightKg == null || weightKg <= 0) {
      return 0.0;
    }
    return met * weightKg * (activeSeconds / 3600.0);
  }
}
