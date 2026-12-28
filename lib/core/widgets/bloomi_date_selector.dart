import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

enum BloomiDateViewMode { sevenDays, calendar }

/// Shared date selector supporting both a compact 7-day strip (default) and
/// an expandable full-month calendar view. Used across Food Log, Workout Log,
/// and Water Intake.
class BloomiDateSelector extends StatefulWidget {
  const BloomiDateSelector({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.accentLight = const Color(0xFF059669),
    this.accentDark = const Color(0xFF34D399),
    this.initialMode = BloomiDateViewMode.sevenDays,
    this.activeDates = const <DateTime>{},
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      6,
      AppSpacing.md,
      4,
    ),
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final Color accentLight;
  final Color accentDark;
  final BloomiDateViewMode initialMode;

  /// Optional set of dates (year/month/day) that have logged entries.
  final Set<DateTime> activeDates;
  final EdgeInsetsGeometry padding;

  @override
  State<BloomiDateSelector> createState() => _BloomiDateSelectorState();
}

class _BloomiDateSelectorState extends State<BloomiDateSelector> {
  late BloomiDateViewMode _mode;
  late DateTime _visibleMonth;
  late DateTime _weekStart;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    final d = _dateOnly(widget.selectedDate);
    _visibleMonth = DateTime(d.year, d.month, 1);
    _weekStart = _startOfWeek(d);
  }

  @override
  void didUpdateWidget(covariant BloomiDateSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newD = _dateOnly(widget.selectedDate);
    final oldD = _dateOnly(oldWidget.selectedDate);
    if (newD != oldD) {
      _visibleMonth = DateTime(newD.year, newD.month, 1);
      final weekEnd = _weekStart.add(const Duration(days: 6));
      if (newD.isBefore(_weekStart) || newD.isAfter(weekEnd)) {
        _weekStart = _startOfWeek(newD);
      }
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _startOfWeek(DateTime d) {
    // Monday-based week
    final diff = d.weekday - DateTime.monday;
    return DateTime(d.year, d.month, d.day - diff);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _hasActivity(DateTime d) => widget.activeDates.any((a) => _isSameDay(a, d));

  void _shiftWeek(int deltaWeeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * deltaWeeks));
    });
  }

  void _shiftMonth(int deltaMonths) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + deltaMonths, 1);
    });
  }

  void _jumpToToday() {
    final today = _dateOnly(DateTime.now());
    setState(() {
      _visibleMonth = DateTime(today.year, today.month, 1);
      _weekStart = _startOfWeek(today);
    });
    widget.onDateSelected(today);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = isDark ? widget.accentDark : widget.accentLight;
    final selected = _dateOnly(widget.selectedDate);
    final today = _dateOnly(DateTime.now());
    final isTodaySelected = _isSameDay(selected, today);

    final headerLabel = _mode == BloomiDateViewMode.sevenDays
        ? (isTodaySelected
            ? 'Today · ${DateFormat('MMM yyyy').format(selected)}'
            : DateFormat('d MMM yyyy').format(selected))
        : DateFormat('MMMM yyyy').format(_visibleMonth);

    return Padding(
      padding: widget.padding,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: BoxDecoration(
          color: context.appSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: accent.withAlpha(isDark ? 55 : 65),
          ),
          boxShadow: context.appCardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top bar: Navigation arrows + label + Today + Mode Toggle
            Row(
              children: [
                _MiniNavButton(
                  icon: CupertinoIcons.chevron_left,
                  onTap: () => _mode == BloomiDateViewMode.sevenDays
                      ? _shiftWeek(-1)
                      : _shiftMonth(-1),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      headerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: context.appInk,
                      ),
                    ),
                  ),
                ),
                _MiniNavButton(
                  icon: CupertinoIcons.chevron_right,
                  onTap: () => _mode == BloomiDateViewMode.sevenDays
                      ? _shiftWeek(1)
                      : _shiftMonth(1),
                ),
                if (!isTodaySelected) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: _jumpToToday,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: accent.withAlpha(isDark ? 36 : 22),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Today',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                // 7 Days / Calendar segmented pill
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: context.appBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.appBorderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModePill(
                        label: '7d',
                        icon: CupertinoIcons.bars,
                        selected: _mode == BloomiDateViewMode.sevenDays,
                        accent: accent,
                        onTap: () => setState(() => _mode = BloomiDateViewMode.sevenDays),
                      ),
                      _ModePill(
                        label: 'Cal',
                        icon: CupertinoIcons.calendar,
                        selected: _mode == BloomiDateViewMode.calendar,
                        accent: accent,
                        onTap: () => setState(() => _mode = BloomiDateViewMode.calendar),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Animated switch between 7-Day Strip and Month Calendar
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: _mode == BloomiDateViewMode.sevenDays
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: _buildSevenDayStrip(context, selected, today, accent),
              secondChild: _buildMonthCalendar(context, selected, today, accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSevenDayStrip(
    BuildContext context,
    DateTime selected,
    DateTime today,
    Color accent,
  ) {
    final isDark = context.isDarkMode;
    final days = List.generate(7, (i) => _weekStart.add(Duration(days: i)));

    return Row(
      children: days.map((day) {
        final isSelected = _isSameDay(day, selected);
        final isToday = _isSameDay(day, today);
        final hasDot = _hasActivity(day);
        final dayLabel = DateFormat('E').format(day).substring(0, 1);

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              onTap: () => widget.onDateSelected(day),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? accent
                      : (isToday
                          ? accent.withAlpha(isDark ? 36 : 24)
                          : Colors.transparent),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? accent
                        : (isToday ? accent.withAlpha(110) : Colors.transparent),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dayLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white.withAlpha(220)
                            : context.appSlate,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                        color: isSelected ? Colors.white : context.appInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hasDot
                            ? (isSelected ? Colors.white : accent)
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMonthCalendar(
    BuildContext context,
    DateTime selected,
    DateTime today,
    Color accent,
  ) {
    final isDark = context.isDarkMode;
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final leadingEmpty = firstDay.weekday - DateTime.monday;
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final cells = <DateTime?>[
      ...List<DateTime?>.filled(leadingEmpty, null),
      ...List.generate(
        daysInMonth,
        (i) => DateTime(_visibleMonth.year, _visibleMonth.month, i + 1),
      ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: weekdays
              .map(
                (w) => Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.appSlate,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cells.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            final day = cells[index];
            if (day == null) return const SizedBox.shrink();

            final isSelected = _isSameDay(day, selected);
            final isToday = _isSameDay(day, today);
            final hasDot = _hasActivity(day);

            return InkWell(
              onTap: () => widget.onDateSelected(day),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? accent
                      : hasDot
                          ? accent.withAlpha(isDark ? 42 : 28)
                          : (isToday
                              ? accent.withAlpha(isDark ? 28 : 16)
                              : Colors.transparent),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? accent
                        : (isToday
                            ? accent.withAlpha(140)
                            : (hasDot
                                ? accent.withAlpha(isDark ? 80 : 65)
                                : Colors.transparent)),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: isSelected ? Colors.white : context.appInk,
                      ),
                    ),
                    if (hasDot)
                      Container(
                        margin: const EdgeInsets.only(top: 1),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? Colors.white : accent,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MiniNavButton extends StatelessWidget {
  const _MiniNavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(icon, size: 16, color: context.appInk),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 12,
              color: selected ? Colors.white : context.appSlate,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : context.appSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
