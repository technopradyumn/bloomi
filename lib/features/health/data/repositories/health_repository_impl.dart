import 'dart:async';
import 'dart:math' as math;
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/features/health/data/local/health_local_data_source.dart';
import 'package:bloomi/features/health/data/network/health_remote_data_source.dart';
import 'package:bloomi/features/health/domain/entities/health_overview_entity.dart';
import 'package:bloomi/features/health/domain/repositories/health_repository.dart';
import 'package:bloomi/services/health/health_service.dart';
import 'package:health/health.dart';
import 'package:intl/intl.dart';

class HealthRepositoryImpl implements HealthRepository {
  final HealthLocalDataSource _localDataSource;
  final HealthRemoteDataSource _remoteDataSource;
  final String Function()? _userIdProvider;

  HealthDataBundleEntity? _cachedBundle;
  String? _cachedUserId;
  String? _cachedPreferredSource;
  DateTime? _lastFetchTime;
  final StreamController<HealthDataBundleEntity> _bundleController =
      StreamController<HealthDataBundleEntity>.broadcast();

  HealthRepositoryImpl({
    required this._localDataSource,
    required this._remoteDataSource,
    this._userIdProvider,
  });

  @override
  Future<HealthConnectAvailabilityStatus> getAvailability() =>
      _remoteDataSource.checkAvailability();

  @override
  Future<bool> hasPermissions() => _remoteDataSource.hasPermissions();

  @override
  Future<bool> requestPermissions() => _remoteDataSource.requestPermissions();

  @override
  Future<bool> installHealthConnect() => _remoteDataSource.installHealthConnect();

  @override
  Future<bool> openHealthConnectSettings() => _remoteDataSource.openHealthConnectSettings();

  @override
  Future<String> getPreferredHealthSource() => _localDataSource.getPreferredHealthSource();

  @override
  Future<void> setPreferredHealthSource(String source) async {
    await _localDataSource.setPreferredHealthSource(source);
    // Invalidate cache immediately on source switch
    _cachedBundle = null;
    _lastFetchTime = null;
    _cachedPreferredSource = source;
  }

  @override
  Future<HealthDataBundleEntity> getLatestBundle({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final currentUid = _userIdProvider?.call() ?? 'default_user';
    final preferredSource = await _localDataSource.getPreferredHealthSource();

    // Invalidate cache if user or preferred source switched
    if (_cachedUserId != currentUid || _cachedPreferredSource != preferredSource) {
      _cachedBundle = null;
      _lastFetchTime = null;
      _cachedUserId = currentUid;
      _cachedPreferredSource = preferredSource;
    }

    // Cache for 15 seconds to prevent redundant spikes while allowing real-time steps
    final cacheValiditySeconds = (preferredSource.toLowerCase() == 'phone') ? 5 : 15;
    if (!forceRefresh &&
        _cachedBundle != null &&
        _lastFetchTime != null &&
        now.difference(_lastFetchTime!).inSeconds < cacheValiditySeconds) {
      return _cachedBundle!;
    }

    final result = await _remoteDataSource.fetchTodayBundle(
      useFallbackOnEmpty: false,
      preferredSource: preferredSource,
      userId: currentUid,
    );

    _cachedBundle = result.bundle;
    _cachedUserId = currentUid;
    _cachedPreferredSource = preferredSource;
    _lastFetchTime = now;
    if (!_bundleController.isClosed) {
      _bundleController.add(result.bundle);
    }

    // Persist imported records idempotently
    await _localDataSource.saveImportedRecords(result.importedRecords);

    return result.bundle;
  }

  @override
  Stream<List<BodyEntry>> watchBodyEntries({String? type, int? limit}) =>
      _localDataSource.watchBodyEntries(type: type, limit: limit);

  @override
  Future<List<BodyEntry>> getRecentBodyEntries({String? type, int limit = 20}) =>
      _localDataSource.getRecentBodyEntries(type: type, limit: limit);

  @override
  Stream<BodyEntry?> watchLatestBodyEntry(String type) =>
      _localDataSource.watchLatestBodyEntry(type);

  @override
  Future<BodyEntry?> getLatestBodyEntry(String type) =>
      _localDataSource.getLatestBodyEntry(type);

  @override
  Future<void> logBodyEntry({
    required String type,
    required double value,
    required String unit,
    DateTime? measuredAt,
    String? source,
  }) =>
      _localDataSource.insertBodyEntry(
        type: type,
        value: value,
        unit: unit,
        measuredAt: measuredAt,
        source: source,
      );

  @override
  Future<void> updateBodyEntry({
    required String id,
    required double value,
    required String unit,
    DateTime? measuredAt,
  }) =>
      _localDataSource.updateBodyEntry(
        id: id,
        value: value,
        unit: unit,
        measuredAt: measuredAt,
      );

  @override
  Future<void> softDeleteBodyEntry(String id) =>
      _localDataSource.softDeleteBodyEntry(id);

  @override
  Stream<List<WorkoutLog>> watchWorkoutLogs({DateTime? date}) =>
      _localDataSource.watchWorkoutLogs(date: date);

  @override
  Future<List<WorkoutLog>> getWorkoutLogsForDate(DateTime date) =>
      _localDataSource.getWorkoutLogsForDate(date);

  @override
  Future<void> logWorkout({
    required String type,
    required int durationMinutes,
    required double calories,
    DateTime? recordedAt,
    String? source,
  }) =>
      _localDataSource.insertWorkoutLog(
        type: type,
        durationMinutes: durationMinutes,
        calories: calories,
        recordedAt: recordedAt,
        source: source,
      );

  @override
  Future<void> softDeleteWorkoutLog(String id) =>
      _localDataSource.softDeleteWorkoutLog(id);

  @override
  Future<void> updateWorkoutLog({
    required String id,
    required String type,
    required int durationMinutes,
    required double calories,
    DateTime? recordedAt,
  }) =>
      _localDataSource.updateWorkoutLog(
        id: id,
        type: type,
        durationMinutes: durationMinutes,
        calories: calories,
        recordedAt: recordedAt,
      );

  @override
  Future<int> getStepTarget() => _localDataSource.getStepTarget();

  @override
  Future<void> updateStepTarget(int newStepTarget) =>
      _localDataSource.updateStepTarget(newStepTarget);

  @override
  Stream<int> watchStepTarget() =>
      _localDataSource.watchTargets().map((t) => t?.steps ?? 10000);

  @override
  Future<MetricRangeData> getMetricRangeData({
    required String metricType,
    required HealthMetricTimeRange range,
  }) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayBundle = await getLatestBundle();
    final metric = metricType.toLowerCase();

    late final List<(DateTime start, DateTime end)> slots;
    late final List<String> axisLabels;
    late final DateTime prevStart;
    late final DateTime prevEnd;

    switch (range) {
      case HealthMetricTimeRange.day:
        slots = List.generate(24, (i) {
          final s = todayStart.add(Duration(hours: i));
          return (s, s.add(const Duration(hours: 1)));
        });
        axisLabels = const ['12AM', '6AM', '12PM', '6PM', '12AM'];
        prevStart = todayStart.subtract(const Duration(days: 1));
        prevEnd = todayStart;
        break;
      case HealthMetricTimeRange.week:
        final weekStart = todayStart.subtract(const Duration(days: 6));
        slots = List.generate(7, (i) {
          final s = weekStart.add(Duration(days: i));
          return (s, s.add(const Duration(days: 1)));
        });
        axisLabels = List.generate(7, (i) {
          if (i == 6) return 'Today';
          return DateFormat('E').format(slots[i].$1);
        });
        prevStart = weekStart.subtract(const Duration(days: 7));
        prevEnd = weekStart;
        break;
      case HealthMetricTimeRange.month:
        final monthStart = todayStart.subtract(const Duration(days: 29));
        slots = List.generate(30, (i) {
          final s = monthStart.add(Duration(days: i));
          return (s, s.add(const Duration(days: 1)));
        });
        axisLabels = [
          DateFormat('d MMM').format(slots[0].$1),
          DateFormat('d MMM').format(slots[9].$1),
          DateFormat('d MMM').format(slots[19].$1),
          'Today',
        ];
        prevStart = monthStart.subtract(const Duration(days: 30));
        prevEnd = monthStart;
        break;
      case HealthMetricTimeRange.year:
        slots = List.generate(12, (i) {
          final s = DateTime(now.year, now.month - 11 + i, 1);
          final e = DateTime(now.year, now.month - 10 + i, 1);
          return (s, e);
        });
        axisLabels = [
          DateFormat('MMM').format(slots[0].$1),
          DateFormat('MMM').format(slots[3].$1),
          DateFormat('MMM').format(slots[6].$1),
          DateFormat('MMM').format(slots[9].$1),
          DateFormat('MMM').format(slots[11].$1),
        ];
        prevStart = DateTime(now.year - 1, now.month - 11, 1);
        prevEnd = slots.first.$1;
        break;
    }

    final rangeStart = slots.first.$1;
    final rangeEnd = now.isAfter(slots.last.$2) ? now : slots.last.$2;

    int bucketForTime(DateTime t) {
      for (int i = 0; i < slots.length; i++) {
        if (!t.isBefore(slots[i].$1) && t.isBefore(slots[i].$2)) {
          return i;
        }
      }
      return -1;
    }

    double numericVal(HealthDataPoint p) {
      if (p.value is NumericHealthValue) {
        return (p.value as NumericHealthValue).numericValue.toDouble();
      }
      return 0.0;
    }

    final workouts = await _localDataSource.getWorkoutLogsInRange(
      rangeStart,
      rangeEnd,
    );
    final manualWorkoutKcal = workouts
        .where((w) => !w.source.toLowerCase().contains('health connect'))
        .fold<double>(0.0, (sum, w) => sum + w.calories);
    final totalWorkoutMins = workouts.fold<int>(
      0,
      (sum, w) => sum + w.durationMinutes,
    );

    if (metric == 'steps' || metric == 'distance') {
      final preferredSource = await _localDataSource.getPreferredHealthSource();
      final buckets = List<double>.filled(slots.length, 0.0);
      double prevSteps = 0.0;

      if (range == HealthMetricTimeRange.day) {
        final rawStepPoints = await _remoteDataSource.fetchHistory(
          HealthDataType.STEPS,
          todayStart,
          now,
        );
        final dedupSteps = HealthService.deduplicateCumulativeRecords(
          rawStepPoints,
          preferredSource: preferredSource,
          metricName: 'Steps',
        );
        for (final p in dedupSteps.selectedPoints) {
          final idx = bucketForTime(p.dateFrom);
          if (idx >= 0) {
            buckets[idx] += numericVal(p);
          }
        }
        final sumPoints = buckets.fold<double>(0.0, (a, b) => a + b);
        final authoritativeSteps = todayBundle.steps.toDouble();
        if (authoritativeSteps > 0) {
          if (sumPoints == 0) {
            buckets[now.hour.clamp(0, 23)] = authoritativeSteps;
          } else if (authoritativeSteps > sumPoints) {
            buckets[now.hour.clamp(0, 23)] += authoritativeSteps - sumPoints;
          } else if (sumPoints > authoritativeSteps) {
            // Scale hourly bars so their sum matches the authoritative today count
            final scale = authoritativeSteps / sumPoints;
            for (int i = 0; i < buckets.length; i++) {
              buckets[i] *= scale;
            }
          }
        } else if (sumPoints > 0) {
          // Bundle is 0 (e.g. sensor not ready); clear stale bars so day total matches Home
          for (int i = 0; i < buckets.length; i++) {
            buckets[i] = 0.0;
          }
        }
        prevSteps = (await _remoteDataSource.getTotalStepsInInterval(
          prevStart,
          prevEnd,
        )).toDouble();
      } else {
        final counts = await Future.wait(
          slots.map(
            (s) => _remoteDataSource.getTotalStepsInInterval(
              s.$1,
              s.$2.isAfter(now) ? now : s.$2,
            ),
          ),
        );
        for (int i = 0; i < counts.length; i++) {
          buckets[i] = counts[i].toDouble();
        }
        if (buckets.isNotEmpty && todayBundle.steps > 0) {
          buckets[buckets.length - 1] = todayBundle.steps.toDouble();
        }
        prevSteps = (await _remoteDataSource.getTotalStepsInInterval(
          prevStart,
          prevEnd,
        )).toDouble();
      }

      // Distance buckets & totals
      double totalDistMeters = 0.0;
      final prevDistMeters = prevSteps * 0.762;
      final distBuckets = List<double>.filled(slots.length, 0.0);
      if (range != HealthMetricTimeRange.year) {
        final distPoints = await _remoteDataSource.fetchHistory(
          HealthDataType.DISTANCE_DELTA,
          rangeStart,
          now,
        );
        for (final p in distPoints) {
          final idx = bucketForTime(p.dateFrom);
          if (idx >= 0) {
            distBuckets[idx] += numericVal(p);
          }
        }
      }
      for (int i = 0; i < slots.length; i++) {
        if (distBuckets[i] <= 0 && buckets[i] > 0) {
          distBuckets[i] = (i == slots.length - 1 &&
                  range != HealthMetricTimeRange.day &&
                  todayBundle.distanceMeters > 0)
              ? todayBundle.distanceMeters
              : buckets[i] * 0.762;
        }
        totalDistMeters += distBuckets[i];
      }
      if (range == HealthMetricTimeRange.day && todayBundle.distanceMeters > totalDistMeters) {
        totalDistMeters = todayBundle.distanceMeters;
      }

      // Active calories across range
      double activeCalSum = 0.0;
      if (range == HealthMetricTimeRange.day) {
        activeCalSum = todayBundle.activeCalories;
      } else if (range != HealthMetricTimeRange.year) {
        final calPoints = await _remoteDataSource.fetchHistory(
          HealthDataType.ACTIVE_ENERGY_BURNED,
          rangeStart,
          now,
        );
        activeCalSum = calPoints.fold<double>(0.0, (a, p) => a + numericVal(p));
      }
      final totalSteps = range == HealthMetricTimeRange.day
          ? todayBundle.steps.toDouble()
          : buckets.fold<double>(0.0, (a, b) => a + b);
      final totalCaloriesBurned = (activeCalSum > 0 ? activeCalSum : totalSteps * 0.04) +
          manualWorkoutKcal;
      final activeMins = totalWorkoutMins > 0
          ? totalWorkoutMins
          : (totalSteps / 115).round();
      final activeDays = range == HealthMetricTimeRange.day
          ? (totalSteps > 0 ? 1 : 0)
          : buckets.where((v) => v > 0).length;

      final chartBuckets = metric == 'distance'
          ? distBuckets.map((m) => m / 1000.0).toList()
          : buckets;
      final primary = metric == 'distance' ? totalDistMeters : totalSteps;
      final prevPrimary = metric == 'distance' ? prevDistMeters : prevSteps;
      final nonZero = chartBuckets.where((v) => v > 0).toList();

      return MetricRangeData(
        range: range,
        buckets: chartBuckets,
        axisLabels: axisLabels,
        primaryValue: primary,
        previousPrimaryValue: prevPrimary,
        minValue: nonZero.isEmpty ? 0.0 : nonZero.reduce(math.min),
        avgValue: nonZero.isEmpty
            ? 0.0
            : (nonZero.reduce((a, b) => a + b) / nonZero.length),
        maxValue: nonZero.isEmpty ? 0.0 : nonZero.reduce(math.max),
        totalValue: primary,
        distanceMeters: totalDistMeters,
        caloriesBurned: totalCaloriesBurned,
        workoutCalories: manualWorkoutKcal,
        activeMinutes: activeMins,
        activeDays: activeDays,
      );
    }

    if (metric == 'calories') {
      final buckets = List<double>.filled(slots.length, 0.0);
      double activeSum = 0.0;
      if (range != HealthMetricTimeRange.year) {
        final calPoints = await _remoteDataSource.fetchHistory(
          HealthDataType.ACTIVE_ENERGY_BURNED,
          rangeStart,
          now,
        );
        for (final p in calPoints) {
          final idx = bucketForTime(p.dateFrom);
          final val = numericVal(p);
          if (idx >= 0) {
            buckets[idx] += val;
            activeSum += val;
          }
        }
      } else {
        final imported = await _localDataSource.getImportedRecords(
          dataType: 'active_energy_burned',
          start: rangeStart,
          end: rangeEnd,
        );
        for (final rec in imported) {
          final idx = bucketForTime(rec.startTime);
          if (idx >= 0) {
            buckets[idx] += rec.value;
            activeSum += rec.value;
          }
        }
      }
      if (range == HealthMetricTimeRange.day && todayBundle.activeCalories > activeSum) {
        buckets[now.hour.clamp(0, 23)] += todayBundle.activeCalories - activeSum;
        activeSum = todayBundle.activeCalories;
      }
      for (final w in workouts) {
        if (!w.source.toLowerCase().contains('health connect')) {
          final idx = bucketForTime(w.recordedAt);
          if (idx >= 0) {
            buckets[idx] += w.calories;
          }
        }
      }
      final prevWorkouts = await _localDataSource.getWorkoutLogsInRange(
        prevStart,
        prevEnd,
      );
      double prevCalories = prevWorkouts
          .where((w) => !w.source.toLowerCase().contains('health connect'))
          .fold<double>(0.0, (a, w) => a + w.calories);
      if (range == HealthMetricTimeRange.day || range == HealthMetricTimeRange.week) {
        final prevCalPoints = await _remoteDataSource.fetchHistory(
          HealthDataType.ACTIVE_ENERGY_BURNED,
          prevStart,
          prevEnd,
        );
        prevCalories += prevCalPoints.fold<double>(0.0, (a, p) => a + numericVal(p));
      }

      final totalBurned = activeSum + manualWorkoutKcal;
      final nonZero = buckets.where((v) => v > 0).toList();
      return MetricRangeData(
        range: range,
        buckets: buckets,
        axisLabels: axisLabels,
        primaryValue: totalBurned,
        previousPrimaryValue: prevCalories,
        minValue: nonZero.isEmpty ? 0.0 : nonZero.reduce(math.min),
        avgValue: nonZero.isEmpty
            ? 0.0
            : (nonZero.reduce((a, b) => a + b) / nonZero.length),
        maxValue: nonZero.isEmpty ? 0.0 : nonZero.reduce(math.max),
        totalValue: totalBurned,
        distanceMeters: 0,
        caloriesBurned: activeSum,
        workoutCalories: manualWorkoutKcal,
        activeMinutes: totalWorkoutMins,
        activeDays: buckets.where((v) => v > 0).length,
      );
    }

    if (metric == 'heart_rate' || metric == 'spo2') {
      final hType = metric == 'heart_rate'
          ? HealthDataType.HEART_RATE
          : HealthDataType.BLOOD_OXYGEN;
      final sums = List<double>.filled(slots.length, 0.0);
      final counts = List<int>.filled(slots.length, 0);
      final allValues = <double>[];

      final points = range == HealthMetricTimeRange.year
          ? const <HealthDataPoint>[]
          : await _remoteDataSource.fetchHistory(hType, rangeStart, now);
      for (final p in points) {
        final v = numericVal(p);
        if (v > 0) {
          allValues.add(v);
          final idx = bucketForTime(p.dateFrom);
          if (idx >= 0) {
            sums[idx] += v;
            counts[idx] += 1;
          }
        }
      }
      if (allValues.isEmpty) {
        final imported = await _localDataSource.getImportedRecords(
          dataType: hType.name.toLowerCase(),
          start: rangeStart,
          end: rangeEnd,
        );
        for (final r in imported) {
          if (r.value > 0) {
            allValues.add(r.value);
            final idx = bucketForTime(r.startTime);
            if (idx >= 0) {
              sums[idx] += r.value;
              counts[idx] += 1;
            }
          }
        }
      }
      if (range == HealthMetricTimeRange.day && allValues.isEmpty) {
        final fallback = metric == 'heart_rate'
            ? todayBundle.heartRate
            : todayBundle.spo2Percentage;
        if (fallback > 0) {
          allValues.add(fallback);
          sums[now.hour.clamp(0, 23)] = fallback;
          counts[now.hour.clamp(0, 23)] = 1;
        }
      }

      final buckets = List<double>.generate(
        slots.length,
        (i) => counts[i] > 0 ? sums[i] / counts[i] : 0.0,
      );
      final avg = allValues.isEmpty
          ? 0.0
          : allValues.reduce((a, b) => a + b) / allValues.length;
      final minVal = allValues.isEmpty ? 0.0 : allValues.reduce(math.min);
      final maxVal = allValues.isEmpty ? 0.0 : allValues.reduce(math.max);

      return MetricRangeData(
        range: range,
        buckets: buckets,
        axisLabels: axisLabels,
        primaryValue: avg,
        previousPrimaryValue: 0.0,
        minValue: minVal,
        avgValue: avg,
        maxValue: maxVal,
        totalValue: allValues.length.toDouble(),
        distanceMeters: 0,
        caloriesBurned: 0,
        workoutCalories: 0,
        activeMinutes: 0,
        activeDays: counts.where((c) => c > 0).length,
      );
    }

    if (metric == 'sleep') {
      final minsPerBucket = List<double>.filled(slots.length, 0.0);
      final points = range == HealthMetricTimeRange.year
          ? const <HealthDataPoint>[]
          : await _remoteDataSource.fetchHistory(
              HealthDataType.SLEEP_ASLEEP,
              rangeStart,
              now,
            );
      for (final p in points) {
        final mins = p.dateTo.difference(p.dateFrom).inMinutes.toDouble();
        if (mins > 0) {
          final idx = bucketForTime(p.dateTo);
          if (idx >= 0) minsPerBucket[idx] += mins;
        }
      }
      final totalMins = minsPerBucket.fold<double>(0.0, (a, b) => a + b);
      if (totalMins == 0 && todayBundle.sleepDuration.inMinutes > 0) {
        final idx = range == HealthMetricTimeRange.day
            ? now.hour.clamp(0, 23)
            : slots.length - 1;
        minsPerBucket[idx] = todayBundle.sleepDuration.inMinutes.toDouble();
      }
      final hoursBuckets = minsPerBucket.map((m) => m / 60.0).toList();
      final trackedBuckets = hoursBuckets.where((h) => h > 0).toList();
      final totalHours = hoursBuckets.fold<double>(0.0, (a, b) => a + b);
      final avgHours = trackedBuckets.isEmpty
          ? 0.0
          : totalHours / trackedBuckets.length;

      return MetricRangeData(
        range: range,
        buckets: hoursBuckets,
        axisLabels: axisLabels,
        primaryValue: range == HealthMetricTimeRange.day ? totalHours : avgHours,
        previousPrimaryValue: 0.0,
        minValue: trackedBuckets.isEmpty ? 0.0 : trackedBuckets.reduce(math.min),
        avgValue: avgHours,
        maxValue: trackedBuckets.isEmpty ? 0.0 : trackedBuckets.reduce(math.max),
        totalValue: totalHours,
        distanceMeters: 0,
        caloriesBurned: 0,
        workoutCalories: 0,
        activeMinutes: 0,
        activeDays: trackedBuckets.length,
      );
    }

    if (metric == 'weight' || metric == 'blood_pressure') {
      final dbType = metric == 'weight' ? 'weight' : 'systolic_bp';
      final entries = await _localDataSource.getBodyEntriesInRange(
        dbType,
        rangeStart,
        rangeEnd,
      );
      final diaEntries = metric == 'blood_pressure'
          ? await _localDataSource.getBodyEntriesInRange(
              'diastolic_bp',
              rangeStart,
              rangeEnd,
            )
          : const <BodyEntry>[];

      final sums = List<double>.filled(slots.length, 0.0);
      final counts = List<int>.filled(slots.length, 0);
      final values = <double>[];
      for (final e in entries) {
        values.add(e.value);
        final idx = bucketForTime(e.measuredAt);
        if (idx >= 0) {
          sums[idx] += e.value;
          counts[idx] += 1;
        }
      }
      if (values.isEmpty && metric == 'weight' && todayBundle.weightKg != null) {
        values.add(todayBundle.weightKg!);
        sums[slots.length - 1] = todayBundle.weightKg!;
        counts[slots.length - 1] = 1;
      } else if (values.isEmpty &&
          metric == 'blood_pressure' &&
          todayBundle.systolicBp != null) {
        values.add(todayBundle.systolicBp!);
        sums[slots.length - 1] = todayBundle.systolicBp!;
        counts[slots.length - 1] = 1;
      }

      final buckets = List<double>.generate(
        slots.length,
        (i) => counts[i] > 0 ? sums[i] / counts[i] : 0.0,
      );
      final avg = values.isEmpty
          ? 0.0
          : values.reduce((a, b) => a + b) / values.length;
      final latestVal = values.isEmpty ? 0.0 : values.last;
      final firstVal = values.isEmpty ? 0.0 : values.first;
      final diaLatest = diaEntries.isNotEmpty
          ? diaEntries.last.value
          : (todayBundle.diastolicBp ?? 0.0);

      return MetricRangeData(
        range: range,
        buckets: buckets,
        axisLabels: axisLabels,
        primaryValue: range == HealthMetricTimeRange.day ? latestVal : avg,
        previousPrimaryValue: values.length >= 2 ? firstVal : 0.0,
        minValue: values.isEmpty ? 0.0 : values.reduce(math.min),
        avgValue: avg,
        maxValue: values.isEmpty ? 0.0 : values.reduce(math.max),
        totalValue: values.length.toDouble(),
        distanceMeters: 0,
        caloriesBurned: 0,
        workoutCalories: 0,
        activeMinutes: 0,
        activeDays: values.length,
        secondaryValue: diaLatest,
      );
    }

    return MetricRangeData(
      range: range,
      buckets: List<double>.filled(slots.length, 0.0),
      axisLabels: axisLabels,
      primaryValue: 0,
      previousPrimaryValue: 0,
      minValue: 0,
      avgValue: 0,
      maxValue: 0,
      totalValue: 0,
      distanceMeters: 0,
      caloriesBurned: 0,
      workoutCalories: 0,
      activeMinutes: 0,
      activeDays: 0,
    );
  }

  @override
  Stream<HealthOverviewEntity> watchHealthOverview() {
    late StreamController<HealthOverviewEntity> controller;

    Future<HealthOverviewEntity> buildFromLocal({HealthDataBundleEntity? overrideBundle}) async {
      final bundle = overrideBundle ?? _cachedBundle ?? HealthDataBundleEntity.empty();
      final now = DateTime.now();
      final recentEntries = await _localDataSource.getRecentBodyEntries(limit: 20);
      final todayWorkouts = await _localDataSource.getWorkoutLogsForDate(now);
      final weightEntry = await _localDataSource.getLatestWeight();
      final bp = await _localDataSource.getLatestBloodPressure();
      final target = await _localDataSource.getLatestTargets();

      return HealthOverviewEntity(
        bundle: bundle,
        recentBodyEntries: recentEntries,
        todayWorkouts: todayWorkouts,
        latestWeightKg: weightEntry ?? bundle.weightKg ?? 0.0,
        latestSystolicBp: bp?['sys'] ?? bundle.systolicBp,
        latestDiastolicBp: bp?['dia'] ?? bundle.diastolicBp,
        stepGoal: target?.steps ?? 10000,
      );
    }

    void refreshFromLocal() async {
      if (controller.isClosed) return;
      try {
        final entity = await buildFromLocal();
        if (!controller.isClosed) {
          controller.add(entity);
        }
      } catch (_) {}
    }

    void syncInBackground() async {
      try {
        final freshBundle = await getLatestBundle();
        if (!controller.isClosed) {
          final updated = await buildFromLocal(overrideBundle: freshBundle);
          if (!controller.isClosed) {
            controller.add(updated);
          }
        }
      } catch (_) {}
    }

    controller = StreamController<HealthOverviewEntity>.broadcast(
      onListen: () {
        // 1. Emit local cached data immediately (zero delay)
        refreshFromLocal();
        // 2. Fetch fresh Health Connect data in background
        syncInBackground();
      },
    );

    final subBody = _localDataSource.watchBodyEntries(limit: 20).listen((_) => refreshFromLocal());
    final subTargets = _localDataSource.watchTargets().listen((_) => refreshFromLocal());
    final subWorkouts = _localDataSource.watchWorkoutLogs().listen((_) => refreshFromLocal());
    final subBundle = _bundleController.stream.listen((_) => refreshFromLocal());

    controller.onCancel = () {
      subBody.cancel();
      subTargets.cancel();
      subWorkouts.cancel();
      subBundle.cancel();
    };

    return controller.stream;
  }
}

