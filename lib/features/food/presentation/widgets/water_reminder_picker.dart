import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/services/notifications/reminder_notification_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Preset water reminder intervals in minutes.
const List<int> kWaterReminderPresetMinutes = [30, 45, 60, 90, 120, 180, 240];

/// Reusable chip selector for water reminder timing (presets + custom h/m).
class WaterReminderTimingChips extends StatelessWidget {
  const WaterReminderTimingChips({
    required this.selectedMinutes,
    required this.onSelected,
    this.enabled = true,
    super.key,
  });

  final int selectedMinutes;
  final ValueChanged<int> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final softBg = isDark ? const Color(0xFF142B3A) : const Color(0xFFE3F3FD);
    final isCustom = !kWaterReminderPresetMinutes.contains(selectedMinutes);

    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final minutes in kWaterReminderPresetMinutes)
            _IntervalChip(
              label: ReminderNotificationService.formatInterval(minutes),
              selected: selectedMinutes == minutes,
              accent: accent,
              softBg: softBg,
              onTap: enabled ? () => onSelected(minutes) : null,
            ),
          _IntervalChip(
            label: isCustom
                ? 'Custom (${ReminderNotificationService.formatInterval(selectedMinutes)})'
                : 'Custom...',
            icon: CupertinoIcons.slider_horizontal_3,
            selected: isCustom,
            accent: accent,
            softBg: softBg,
            onTap: enabled
                ? () async {
                    final picked = await showCustomWaterIntervalDialog(
                      context,
                      initialMinutes: selectedMinutes,
                    );
                    if (picked != null) {
                      onSelected(picked);
                    }
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _IntervalChip extends StatelessWidget {
  const _IntervalChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.softBg,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final Color softBg;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent : softBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : accent.withAlpha(60),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: selected ? Colors.white : accent,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : context.appInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog allowing the user to pick a custom water reminder interval in hours and minutes.
Future<int?> showCustomWaterIntervalDialog(
  BuildContext context, {
  required int initialMinutes,
}) async {
  final safeInitial = initialMinutes < 1 ? 60 : initialMinutes;
  final hoursCtrl = TextEditingController(text: '${safeInitial ~/ 60}');
  final minutesCtrl = TextEditingController(text: '${safeInitial % 60}');
  String? errorText;

  return showDialog<int>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final isDark = ctx.isDarkMode;
        final accent =
            isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
        return AlertDialog(
          backgroundColor: ctx.appSurface,
          title: Text(
            'Custom Water Reminder',
            style: TextStyle(
              fontFamily: 'Baloo 2',
              fontWeight: FontWeight.w700,
              color: ctx.appInk,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose how often you want to be reminded in hours and minutes.',
                style: TextStyle(fontSize: 12.5, color: ctx.appSlate),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hoursCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: ctx.appInk),
                      decoration: const InputDecoration(
                        labelText: 'Hours',
                        suffixText: 'hr',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: minutesCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: ctx.appInk),
                      decoration: const InputDecoration(
                        labelText: 'Minutes',
                        suffixText: 'min',
                      ),
                    ),
                  ),
                ],
              ),
              if (errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.softOrange,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final h = int.tryParse(hoursCtrl.text.trim()) ?? 0;
                final m = int.tryParse(minutesCtrl.text.trim()) ?? 0;
                if (h < 0 || m < 0) {
                  setDialogState(() {
                    errorText = 'Please enter non-negative numbers.';
                  });
                  return;
                }
                final total = h * 60 + m;
                if (total < 1) {
                  setDialogState(() {
                    errorText = 'Please set at least 1 minute.';
                  });
                  return;
                }
                if (total > 24 * 60) {
                  setDialogState(() {
                    errorText = 'Maximum interval is 24 hours.';
                  });
                  return;
                }
                Navigator.pop(ctx, total);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}
