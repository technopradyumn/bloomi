import 'package:bloomi/core/services/country_detection_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:timezone/data/latest_all.dart' as tz_data;
// ignore: depend_on_referenced_packages
import 'package:timezone/timezone.dart' as tz;

class ReminderSettings {
  const ReminderSettings({
    required this.waterEnabled,
    required this.waterIntervalMinutes,
    required this.foodEnabled,
    required this.workoutEnabled,
    required this.activeStartMinutes,
    required this.activeEndMinutes,
    required this.usingCustomHours,
    required this.countryCode,
    required this.countryName,
    required this.countryFlag,
  });

  final bool waterEnabled;
  final int waterIntervalMinutes;
  final bool foodEnabled;
  final bool workoutEnabled;
  final int activeStartMinutes;
  final int activeEndMinutes;
  final bool usingCustomHours;
  final String countryCode;
  final String countryName;
  final String countryFlag;

  ReminderSettings copyWith({
    bool? waterEnabled,
    int? waterIntervalMinutes,
    bool? foodEnabled,
    bool? workoutEnabled,
    int? activeStartMinutes,
    int? activeEndMinutes,
    bool? usingCustomHours,
  }) {
    return ReminderSettings(
      waterEnabled: waterEnabled ?? this.waterEnabled,
      waterIntervalMinutes: waterIntervalMinutes ?? this.waterIntervalMinutes,
      foodEnabled: foodEnabled ?? this.foodEnabled,
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
      activeStartMinutes: activeStartMinutes ?? this.activeStartMinutes,
      activeEndMinutes: activeEndMinutes ?? this.activeEndMinutes,
      usingCustomHours: usingCustomHours ?? this.usingCustomHours,
      countryCode: countryCode,
      countryName: countryName,
      countryFlag: countryFlag,
    );
  }
}

/// Manages local reminder notifications for Water Intake, Food, and Workouts,
/// strictly restricted to the user's active daytime hours (defaulted from their
/// detected country, customizable in Notification Settings).
class ReminderNotificationService {
  ReminderNotificationService(this._prefs);

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _tzInitialized = false;

  /// Callback invoked when the user taps a local reminder notification.
  static void Function(String route)? onNotificationTap;

  /// Route captured from a notification tap during cold launch before UI is ready.
  static String? pendingRoute;

  static const String keyWaterEnabled = 'notif_water_enabled';
  static const String keyWaterIntervalMinutes = 'notif_water_interval_minutes';
  static const String keyFoodEnabled = 'notif_food_enabled';
  static const String keyWorkoutEnabled = 'notif_workout_enabled';
  static const String keyActiveStartMinutes = 'notif_active_start_minutes';
  static const String keyActiveEndMinutes = 'notif_active_end_minutes';

  // Legacy single-ID reminders to cancel cleanly on upgrade
  static const int _legacyWaterId = 1001;
  static const int _legacyFoodId = 1002;
  static const int _legacyWorkoutId = 1003;

  // Dedicated slot ranges so reminders fire strictly within active hours
  static const int _waterSlotBaseId = 2000;
  static const int _maxWaterSlots = 24;
  static const int _foodSlotBaseId = 2100;
  static const int _foodSlotCount = 3;
  static const int _workoutSlotId = 2200;

  static const String waterChannelId = 'bloomi_water_reminders';
  static const String foodChannelId = 'bloomi_food_reminders';
  static const String workoutChannelId = 'bloomi_workout_reminders';

  static const int defaultWaterIntervalMinutes = 60;

  /// Returns default daytime active hours `(startMinutes, endMinutes)` for a country
  /// so users never receive reminders during typical night/sleep hours.
  static ({int startMinutes, int endMinutes}) defaultHoursForCountry(
    String countryCode,
  ) {
    final code = countryCode.toUpperCase();
    // India & South Asia: 8:00 AM - 10:00 PM
    if (const {'IN', 'PK', 'BD', 'NP', 'LK'}.contains(code)) {
      return (startMinutes: 8 * 60, endMinutes: 22 * 60);
    }
    // North America (incl. Mountain Time, Pacific, Central, Eastern): 8:00 AM - 9:00 PM
    if (const {'US', 'CA', 'MX'}.contains(code)) {
      return (startMinutes: 8 * 60, endMinutes: 21 * 60);
    }
    // Late-evening cultures: 9:00 AM - 10:30 PM
    if (const {'ES', 'IT', 'PT', 'AR', 'BR'}.contains(code)) {
      return (startMinutes: 9 * 60, endMinutes: 22 * 60 + 30);
    }
    // Middle East: 9:00 AM - 11:00 PM
    if (const {'AE', 'SA', 'QA', 'KW', 'OM', 'EG'}.contains(code)) {
      return (startMinutes: 9 * 60, endMinutes: 23 * 60);
    }
    // East/SE Asia & Oceania: 7:30 AM - 9:30 PM
    if (const {
      'JP',
      'KR',
      'CN',
      'SG',
      'MY',
      'TH',
      'VN',
      'PH',
      'ID',
      'AU',
      'NZ',
    }.contains(code)) {
      return (startMinutes: 7 * 60 + 30, endMinutes: 21 * 60 + 30);
    }
    // UK / Europe / Global safe default: 8:00 AM - 9:30 PM
    return (startMinutes: 8 * 60, endMinutes: 21 * 60 + 30);
  }

  /// Human-readable label for a reminder interval in minutes.
  static String formatInterval(int totalMinutes) {
    final safe = totalMinutes < 1 ? 1 : totalMinutes;
    final hours = safe ~/ 60;
    final mins = safe % 60;
    if (hours > 0 && mins > 0) {
      return '${hours}h ${mins}m';
    }
    if (hours > 0) {
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    return '$mins min';
  }

  /// Human-readable 12-hour clock time for minutes since midnight.
  static String formatTimeOfDay(int minutesSinceMidnight) {
    final safe = minutesSinceMidnight.clamp(0, 24 * 60 - 1);
    final h24 = safe ~/ 60;
    final m = safe % 60;
    final period = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final mStr = m.toString().padLeft(2, '0');
    return '$h12:$mStr $period';
  }

  ReminderSettings loadSettings() {
    final country = CountryDetectionService.getCachedOrInitialCountry();
    final defaults = defaultHoursForCountry(country.code);
    final savedStart = _prefs.getInt(keyActiveStartMinutes);
    final savedEnd = _prefs.getInt(keyActiveEndMinutes);

    final startMinutes = (savedStart ?? defaults.startMinutes).clamp(
      0,
      24 * 60 - 60,
    );
    final endMinutes = (savedEnd ?? defaults.endMinutes).clamp(
      startMinutes + 60,
      24 * 60 - 1,
    );

    return ReminderSettings(
      waterEnabled: _prefs.getBool(keyWaterEnabled) ?? false,
      waterIntervalMinutes:
          (_prefs.getInt(keyWaterIntervalMinutes) ??
                  defaultWaterIntervalMinutes)
              .clamp(1, 24 * 60),
      foodEnabled: _prefs.getBool(keyFoodEnabled) ?? false,
      workoutEnabled: _prefs.getBool(keyWorkoutEnabled) ?? false,
      activeStartMinutes: startMinutes,
      activeEndMinutes: endMinutes,
      usingCustomHours: savedStart != null && savedEnd != null,
      countryCode: country.code,
      countryName: country.name,
      countryFlag: country.flag,
    );
  }

  void _ensureTimeZoneInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    tz.Location? matched;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == offset) {
        matched = loc;
        break;
      }
    }
    if (matched != null) {
      tz.setLocalLocation(matched);
    } else {
      tz.setLocalLocation(tz.UTC);
    }
    _tzInitialized = true;
  }

  tz.TZDateTime _nextDailyOccurrence(int minutesSinceMidnight) {
    _ensureTimeZoneInitialized();
    final now = tz.TZDateTime.now(tz.local);
    final hour = (minutesSinceMidnight ~/ 60).clamp(0, 23);
    final minute = (minutesSinceMidnight % 60).clamp(0, 59);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> _ensureInitialized() async {
    if (_initialized || kIsWeb) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload?.trim();
        if (payload == null || payload.isEmpty) return;
        if (onNotificationTap != null) {
          onNotificationTap!(payload);
        } else {
          pendingRoute = payload;
        }
      },
    );
    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload?.trim();
        if (payload != null && payload.isNotEmpty) {
          if (onNotificationTap != null) {
            onNotificationTap!(payload);
          } else {
            pendingRoute = payload;
          }
        }
      }
    } catch (_) {}
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    try {
      await _ensureInitialized();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? true;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
      return false;
    }
  }

  /// Updates the daily active notification window and immediately reschedules
  /// all active reminders so none fire outside `[startMinutes, endMinutes]`.
  Future<void> setActiveHours({
    required int startMinutes,
    required int endMinutes,
  }) async {
    final safeStart = startMinutes.clamp(0, 24 * 60 - 60);
    final safeEnd = endMinutes.clamp(safeStart + 60, 24 * 60 - 1);
    await _prefs.setInt(keyActiveStartMinutes, safeStart);
    await _prefs.setInt(keyActiveEndMinutes, safeEnd);
    await syncAllSchedules();
  }

  /// Resets the active window back to the detected country's default hours.
  Future<void> resetActiveHoursToCountryDefault() async {
    await _prefs.remove(keyActiveStartMinutes);
    await _prefs.remove(keyActiveEndMinutes);
    await syncAllSchedules();
  }

  Future<bool> setWaterReminder({
    required bool enabled,
    int? intervalMinutes,
  }) async {
    final minutes = (intervalMinutes ?? loadSettings().waterIntervalMinutes)
        .clamp(1, 24 * 60);
    await _prefs.setInt(keyWaterIntervalMinutes, minutes);
    await _prefs.setBool(keyWaterEnabled, enabled);

    if (!enabled) {
      await _cancelWaterSlots();
      return true;
    }

    final granted = await requestPermissions();
    if (!granted) {
      await _prefs.setBool(keyWaterEnabled, false);
      return false;
    }

    await _scheduleWater(minutes);
    return true;
  }

  Future<void> setWaterIntervalMinutes(int minutes) async {
    final safe = minutes.clamp(1, 24 * 60);
    await _prefs.setInt(keyWaterIntervalMinutes, safe);
    if (loadSettings().waterEnabled) {
      await _scheduleWater(safe);
    }
  }

  Future<bool> setFoodReminder(bool enabled) async {
    await _prefs.setBool(keyFoodEnabled, enabled);
    if (!enabled) {
      await _cancelFoodSlots();
      return true;
    }
    final granted = await requestPermissions();
    if (!granted) {
      await _prefs.setBool(keyFoodEnabled, false);
      return false;
    }
    await _scheduleFood();
    return true;
  }

  Future<bool> setWorkoutReminder(bool enabled) async {
    await _prefs.setBool(keyWorkoutEnabled, enabled);
    if (!enabled) {
      await _cancelWorkoutSlots();
      return true;
    }
    final granted = await requestPermissions();
    if (!granted) {
      await _prefs.setBool(keyWorkoutEnabled, false);
      return false;
    }
    await _scheduleWorkout();
    return true;
  }

  /// Re-applies saved schedules on app startup without prompting for permission.
  Future<void> syncAllSchedules() async {
    if (kIsWeb) return;
    final s = loadSettings();
    try {
      await _ensureInitialized();
      if (s.waterEnabled) {
        await _scheduleWater(s.waterIntervalMinutes);
      } else {
        await _cancelWaterSlots();
      }
      if (s.foodEnabled) {
        await _scheduleFood();
      } else {
        await _cancelFoodSlots();
      }
      if (s.workoutEnabled) {
        await _scheduleWorkout();
      } else {
        await _cancelWorkoutSlots();
      }
    } catch (e) {
      debugPrint('Failed to sync reminder notifications: $e');
    }
  }

  Future<void> _scheduleWater(int intervalMinutes) async {
    await _ensureInitialized();
    await _cancelWaterSlots();
    final s = loadSettings();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        waterChannelId,
        'Water Intake Reminders',
        channelDescription:
            'Friendly reminders to drink water during your active hours',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final start = s.activeStartMinutes;
    final end = s.activeEndMinutes;
    final span = (end - start).clamp(1, 24 * 60);
    // Spread up to _maxWaterSlots evenly if the user picks a very short interval
    final step = (span / _maxWaterSlots).ceil() > intervalMinutes
        ? (span / _maxWaterSlots).ceil()
        : intervalMinutes;

    int slot = 0;
    for (int t = start; t <= end && slot < _maxWaterSlots; t += step) {
      final scheduledDate = _nextDailyOccurrence(t);
      await _plugin.zonedSchedule(
        id: _waterSlotBaseId + slot,
        title: 'Time to hydrate 💧',
        body: 'Take a refreshing sip of water and keep your streak glowing!',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: '/food/water',
      );
      slot++;
    }
  }

  Future<void> _scheduleFood() async {
    await _ensureInitialized();
    await _cancelFoodSlots();
    final s = loadSettings();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        foodChannelId,
        'Food & Meal Reminders',
        channelDescription: 'Gentle reminders to log your meals',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final start = s.activeStartMinutes;
    final end = s.activeEndMinutes;
    final breakfast = (start + 30).clamp(start, end);
    final lunch = ((start + end) ~/ 2).clamp(start, end);
    final dinner = (end - 90).clamp(start, end);

    final mealSlots = <(int, String, String)>[
      (
        breakfast,
        'Good morning! Log breakfast 🥣',
        'Start your day mindfully by tracking your first meal.',
      ),
      (
        lunch,
        'Time to log lunch 🥗',
        'Keep your daily nutrition on track with a quick meal log.',
      ),
      (
        dinner,
        'Log your dinner 🍽️',
        'Finish strong by recording your evening meal in Bloomi.',
      ),
    ];

    for (int i = 0; i < mealSlots.length; i++) {
      final (minutes, title, body) = mealSlots[i];
      await _plugin.zonedSchedule(
        id: _foodSlotBaseId + i,
        title: title,
        body: body,
        scheduledDate: _nextDailyOccurrence(minutes),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: '/food',
      );
    }
  }

  Future<void> _scheduleWorkout() async {
    await _ensureInitialized();
    await _cancelWorkoutSlots();
    final s = loadSettings();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        workoutChannelId,
        'Workout Reminders',
        channelDescription: 'Daily nudges to move your body and log workouts',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final workoutMinutes = (s.activeEndMinutes - 180).clamp(
      s.activeStartMinutes,
      s.activeEndMinutes,
    );
    await _plugin.zonedSchedule(
      id: _workoutSlotId,
      title: 'Time to move! 🏃',
      body: 'Even a quick walk counts. Log your workout in Bloomi today.',
      scheduledDate: _nextDailyOccurrence(workoutMinutes),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '/health/workout',
    );
  }

  Future<void> _cancelWaterSlots() async {
    await _cancelSafe(_legacyWaterId);
    for (int i = 0; i < _maxWaterSlots; i++) {
      await _cancelSafe(_waterSlotBaseId + i);
    }
  }

  Future<void> _cancelFoodSlots() async {
    await _cancelSafe(_legacyFoodId);
    for (int i = 0; i < _foodSlotCount; i++) {
      await _cancelSafe(_foodSlotBaseId + i);
    }
  }

  Future<void> _cancelWorkoutSlots() async {
    await _cancelSafe(_legacyWorkoutId);
    await _cancelSafe(_workoutSlotId);
  }

  Future<void> _cancelSafe(int id) async {
    if (kIsWeb) return;
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Failed to cancel notification $id: $e');
    }
  }
}
