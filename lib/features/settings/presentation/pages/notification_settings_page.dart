import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/features/food/presentation/widgets/water_reminder_picker.dart';
import 'package:bloomi/services/notifications/reminder_notification_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  late final ReminderNotificationService _service;
  late ReminderSettings _settings;

  @override
  void initState() {
    super.initState();
    _service = sl<ReminderNotificationService>();
    _settings = _service.loadSettings();
  }

  Future<void> _toggleWater(bool value) async {
    final ok = await _service.setWaterReminder(
      enabled: value,
      intervalMinutes: _settings.waterIntervalMinutes,
    );
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    if (!ok) {
      BloomiToast.show(
        context,
        message: 'Please allow notification permission in Settings.',
      );
    } else {
      final interval = ReminderNotificationService.formatInterval(
        _settings.waterIntervalMinutes,
      );
      BloomiToast.show(
        context,
        message: value
            ? 'Water reminders on (every $interval) 💧'
            : 'Water reminders turned off',
      );
    }
  }

  Future<void> _updateWaterInterval(int minutes) async {
    await _service.setWaterIntervalMinutes(minutes);
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    BloomiToast.show(
      context,
      message:
          'Water reminder set to every ${ReminderNotificationService.formatInterval(minutes)}',
    );
  }

  Future<void> _toggleFood(bool value) async {
    final ok = await _service.setFoodReminder(value);
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    if (!ok) {
      BloomiToast.show(
        context,
        message: 'Please allow notification permission in Settings.',
      );
    } else {
      BloomiToast.show(
        context,
        message: value
            ? 'Food reminders on 🍽️'
            : 'Food reminders turned off',
      );
    }
  }

  Future<void> _toggleWorkout(bool value) async {
    final ok = await _service.setWorkoutReminder(value);
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    if (!ok) {
      BloomiToast.show(
        context,
        message: 'Please allow notification permission in Settings.',
      );
    } else {
      BloomiToast.show(
        context,
        message: value
            ? 'Workout reminders on 🏃'
            : 'Workout reminders turned off',
      );
    }
  }

  Future<void> _pickActiveTime({required bool isStart}) async {
    final currentMinutes = isStart
        ? _settings.activeStartMinutes
        : _settings.activeEndMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinutes ~/ 60,
        minute: currentMinutes % 60,
      ),
      helpText: isStart
          ? 'Start sending reminders from'
          : 'Stop sending reminders at',
    );
    if (picked == null || !mounted) return;
    final pickedMinutes = picked.hour * 60 + picked.minute;
    final newStart = isStart ? pickedMinutes : _settings.activeStartMinutes;
    final newEnd = isStart ? _settings.activeEndMinutes : pickedMinutes;
    if (newEnd - newStart < 60) {
      BloomiToast.show(
        context,
        message: 'End time must be at least 1 hour after start time.',
      );
      return;
    }
    await _service.setActiveHours(startMinutes: newStart, endMinutes: newEnd);
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    BloomiToast.show(
      context,
      message:
          'Active hours: ${ReminderNotificationService.formatTimeOfDay(_settings.activeStartMinutes)} – ${ReminderNotificationService.formatTimeOfDay(_settings.activeEndMinutes)}',
    );
  }

  Future<void> _resetActiveHours() async {
    await _service.resetActiveHoursToCountryDefault();
    if (!mounted) return;
    setState(() => _settings = _service.loadSettings());
    BloomiToast.show(
      context,
      message:
          'Reset to ${_settings.countryName} default (${ReminderNotificationService.formatTimeOfDay(_settings.activeStartMinutes)} – ${ReminderNotificationService.formatTimeOfDay(_settings.activeEndMinutes)})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.arrow_left, color: context.appInk),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: context.appInk,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Choose which gentle reminders Bloomi sends you.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.appSlate,
              ),
            ),
          ),

          // 0. Active Hours / Quiet Night Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark ? const Color(0xFF221B36) : const Color(0xFFF3EEFF),
                  context.appSurface,
                ],
              ),
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(
                color: isDark
                    ? const Color(0xFFA78BFA).withAlpha(65)
                    : AppColors.lilac.withAlpha(150),
              ),
              boxShadow: context.appCardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF322752)
                            : const Color(0xFFE7DEFF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        CupertinoIcons.moon_stars_fill,
                        color: isDark
                            ? const Color(0xFFA78BFA)
                            : const Color(0xFF7C3AED),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Reminder Hours',
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: context.appInk,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            _settings.usingCustomHours
                                ? 'Custom window · Quiet at night'
                                : '${_settings.countryFlag} ${_settings.countryName} default · Quiet at night',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.appSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_settings.usingCustomHours)
                      TextButton(
                        onPressed: _resetActiveHours,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFA78BFA)
                                : const Color(0xFF7C3AED),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TimeWindowPill(
                        label: 'From',
                        timeText: ReminderNotificationService.formatTimeOfDay(
                          _settings.activeStartMinutes,
                        ),
                        onTap: () => _pickActiveTime(isStart: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TimeWindowPill(
                        label: 'Until',
                        timeText: ReminderNotificationService.formatTimeOfDay(
                          _settings.activeEndMinutes,
                        ),
                        onTap: () => _pickActiveTime(isStart: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'No reminders will be sent outside these hours.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.appSlate,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // 1. Water Intake Reminder Card
          _ReminderCard(
            icon: CupertinoIcons.drop_fill,
            iconColor:
                isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
            iconBg:
                isDark ? const Color(0xFF142B3A) : const Color(0xFFE3F3FD),
            title: 'Water Intake Reminders',
            subtitle: _settings.waterEnabled
                ? 'Every ${ReminderNotificationService.formatInterval(_settings.waterIntervalMinutes)} (${ReminderNotificationService.formatTimeOfDay(_settings.activeStartMinutes)}–${ReminderNotificationService.formatTimeOfDay(_settings.activeEndMinutes)})'
                : 'Off · Tap card to open Water Tracker',
            value: _settings.waterEnabled,
            onChanged: _toggleWater,
            onTap: () => context.push('/food/water'),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(height: 20, color: context.appBorderColor),
                Text(
                  'Reminder interval',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.appSlate,
                  ),
                ),
                const SizedBox(height: 8),
                WaterReminderTimingChips(
                  selectedMinutes: _settings.waterIntervalMinutes,
                  enabled: true,
                  onSelected: _updateWaterInterval,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // 2. Food & Meal Reminder Card
          _ReminderCard(
            icon: Icons.restaurant_rounded,
            iconColor:
                isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
            iconBg:
                isDark ? const Color(0xFF153229) : const Color(0xFFE5F8F0),
            title: 'Food & Meal Reminders',
            subtitle: _settings.foodEnabled
                ? 'Breakfast, lunch & dinner · Tap to open Food'
                : 'Off · Tap card to open Food Diary',
            value: _settings.foodEnabled,
            onChanged: _toggleFood,
            onTap: () => context.go('/food'),
          ),

          const SizedBox(height: AppSpacing.sm),

          // 3. Workout Reminder Card
          _ReminderCard(
            icon: Icons.directions_run_rounded,
            iconColor:
                isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
            iconBg:
                isDark ? const Color(0xFF352014) : const Color(0xFFFFEFE3),
            title: 'Workout Reminders',
            subtitle: _settings.workoutEnabled
                ? 'Daily reminder · Tap to open Workouts'
                : 'Off · Tap card to open Workouts',
            value: _settings.workoutEnabled,
            onChanged: _toggleWorkout,
            onTap: () => context.push('/health/workout'),
          ),
        ],
      ),
    );
  }
}

class _TimeWindowPill extends StatelessWidget {
  const _TimeWindowPill({
    required this.label,
    required this.timeText,
    required this.onTap,
  });

  final String label;
  final String timeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
    return Material(
      color: isDark ? const Color(0xFF282040) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withAlpha(isDark ? 90 : 75),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.appSlate,
                      ),
                    ),
                    Text(
                      timeText,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(CupertinoIcons.clock_fill, size: 16, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
    this.footer,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: context.appBorderColor),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: iconColor, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: context.appInk,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: value,
                    activeTrackColor: iconColor,
                    onChanged: onChanged,
                  ),
                ],
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}
