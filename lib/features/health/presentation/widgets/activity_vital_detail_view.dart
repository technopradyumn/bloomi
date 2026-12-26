import 'dart:math' as math;
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

enum VitalTimeRange {
  day('Day', 'vs yesterday'),
  week('Week', 'vs last 7 days'),
  month('Month', 'vs last 30 days'),
  year('Year', 'vs last year');

  const VitalTimeRange(this.label, this.comparisonText);
  final String label;
  final String comparisonText;
}

class VitalStatTileData {
  const VitalStatTileData({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}

class ActivityVitalDetailView extends StatefulWidget {
  const ActivityVitalDetailView({
    super.key,
    required this.heroValue,
    required this.unit,
    required this.deltaPercentText,
    required this.isPositiveDelta,
    required this.series,
    required this.axisLabels,
    required this.stats,
    required this.insightTitle,
    required this.insightSubtitle,
    required this.selectedRange,
    required this.onRangeChanged,
    this.comparisonSuffixOverride,
    this.isLoading = false,
    this.metricIcon,
    this.formatTooltipValue,
    this.onInsightTap,
    this.headerExtra,
    this.footerWidgets = const [],
  });

  final String heroValue;
  final String unit;
  final String deltaPercentText;
  final bool isPositiveDelta;
  final List<double> series;
  final List<String> axisLabels;
  final List<VitalStatTileData> stats;
  final String insightTitle;
  final String insightSubtitle;
  final VitalTimeRange selectedRange;
  final ValueChanged<VitalTimeRange> onRangeChanged;
  final String? comparisonSuffixOverride;
  final bool isLoading;
  final IconData? metricIcon;
  final String Function(double value)? formatTooltipValue;
  final VoidCallback? onInsightTap;
  final Widget? headerExtra;
  final List<Widget> footerWidgets;

  @override
  State<ActivityVitalDetailView> createState() =>
      _ActivityVitalDetailViewState();
}

class _ActivityVitalDetailViewState extends State<ActivityVitalDetailView> {
  int? _selectedBarIndex;

  @override
  void didUpdateWidget(covariant ActivityVitalDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRange != widget.selectedRange ||
        oldWidget.series.length != widget.series.length) {
      _selectedBarIndex = null;
    }
  }

  String _formatBarValue(double v) {
    if (widget.formatTooltipValue != null) {
      return widget.formatTooltipValue!(v);
    }
    if (v == 0) return '0';
    if (v >= 100 || v % 1 == 0) {
      return v.round().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );
    }
    return v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final series = widget.series.isEmpty
        ? List<double>.filled(7, 0.0)
        : widget.series;
    final axisLabels = widget.axisLabels.isEmpty
        ? const ['']
        : widget.axisLabels;
    final maxVal = series.fold<double>(0.0, math.max);

    int peakIndex = 0;
    for (int i = 1; i < series.length; i++) {
      if (series[i] > series[peakIndex]) {
        peakIndex = i;
      }
    }
    final activeIndex =
        (_selectedBarIndex != null && _selectedBarIndex! < series.length)
        ? _selectedBarIndex!
        : peakIndex;

    final cardTint = context.appPrimaryContainerTint;
    final primaryRaw = context.appPrimary;
    final primaryStrong = context.appPrimaryStrong;
    final onPrimaryStrong = context.appOnPrimaryStrong;
    final barSoft = Color.lerp(primaryStrong, primaryRaw, 0.60)!;
    final trendBadgeBg = Color.alphaBlend(
      primaryStrong.withAlpha(isDark ? 55 : 34),
      context.appSurface,
    );
    final trendColor = primaryStrong;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        // Day / Week / Month / Year Pill Selector
        Row(
          children: VitalTimeRange.values.map((range) {
            final isSelected = widget.selectedRange == range;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: range == VitalTimeRange.year ? 0 : 8,
                ),
                child: Material(
                  color: isSelected ? primaryStrong : cardTint,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => widget.onRangeChanged(range),
                    child: Container(
                      height: 36,
                      alignment: Alignment.center,
                      child: Text(
                        range.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: isSelected ? onPrimaryStrong : context.appInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (widget.isLoading)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              minHeight: 2.5,
              color: primaryStrong,
              backgroundColor: Colors.transparent,
            ),
          ),
        const SizedBox(height: 18),

        if (widget.headerExtra != null) ...[
          widget.headerExtra!,
          const SizedBox(height: 14),
        ],

        // Large Hero Value + Unit + Feature Icon
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.metricIcon != null) ...[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cardTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  widget.metricIcon,
                  size: 22,
                  color: primaryStrong,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      widget.heroValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w800,
                        fontSize: 40,
                        height: 1.0,
                        color: context.appInk,
                      ),
                    ),
                  ),
                  if (widget.unit.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      widget.unit,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Delta vs Previous Period Row
        Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: trendBadgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.isPositiveDelta
                    ? CupertinoIcons.arrow_up
                    : CupertinoIcons.arrow_down,
                size: 11,
                color: trendColor,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              widget.deltaPercentText,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: trendColor,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              widget.comparisonSuffixOverride ??
                  widget.selectedRange.comparisonText,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: context.appSlate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Gradient Bar Chart with Floating Peak Tooltip Pill
        LayoutBuilder(
          builder: (context, constraints) {
            final chartWidth = constraints.maxWidth;
            const chartHeight = 165.0;
            const tooltipZone = 38.0;
            final count = series.length;
            final slotWidth = chartWidth / count;
            final barWidth = (slotWidth * 0.56).clamp(4.0, 18.0);
            final tooltipText = _formatBarValue(series[activeIndex]);
            final tooltipWidth = math.max(58.0, tooltipText.length * 9.5 + 22);
            final targetCenterX = (activeIndex + 0.5) * slotWidth;
            final leftPos = (targetCenterX - tooltipWidth / 2)
                .clamp(0.0, math.max<double>(0.0, chartWidth - tooltipWidth))
                .toDouble();
            final activeFraction = maxVal > 0 && series[activeIndex] > 0
                ? (series[activeIndex] / maxVal).clamp(0.08, 1.0)
                : 0.05;
            const barAreaHeight = chartHeight - tooltipZone;
            final barTopY =
                tooltipZone + barAreaHeight * (1.0 - activeFraction);
            final pillTop = math.max(0.0, barTopY - 34);

            return Column(
              children: [
                SizedBox(
                  height: chartHeight,
                  width: chartWidth,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Vertical Rounded Gradient Bars
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: barAreaHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List<Widget>.generate(count, (index) {
                            final value = series[index];
                            final hasBarVal = maxVal > 0 && value > 0;
                            final barH = hasBarVal
                                ? math.max<double>(
                                    10.0,
                                    barAreaHeight *
                                        (value / maxVal).clamp(0.08, 1.0),
                                  )
                                : 6.0;
                            final isHighlighted = index == activeIndex;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  setState(() => _selectedBarIndex = index);
                                },
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: barWidth,
                                    height: barH,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        barWidth / 2,
                                      ),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: !hasBarVal
                                              ? [
                                                  primaryStrong.withAlpha(45),
                                                  primaryStrong.withAlpha(25),
                                                ]
                                              : isHighlighted
                                              ? [
                                                  primaryStrong,
                                                  barSoft,
                                                ]
                                              : [
                                                  primaryStrong.withAlpha(215),
                                                  barSoft.withAlpha(205),
                                                ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        // Floating Peak Tooltip Pill
                        Positioned(
                          left: leftPos,
                          top: pillTop,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: tooltipWidth,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryStrong,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primaryStrong.withAlpha(60),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  tooltipText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: onPrimaryStrong,
                                  ),
                                ),
                              ),
                              CustomPaint(
                                size: const Size(10, 5),
                                painter: _TooltipArrowPainter(
                                  color: primaryStrong,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: axisLabels
                      .map(
                        (label) => Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.appSlate,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 22),

        // 3 Soft Pale-Mint Stat Tiles
        Row(
          children: List<Widget>.generate(widget.stats.length, (index) {
            final item = widget.stats[index];
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(
                  right: index == widget.stats.length - 1 ? 0 : 10,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: cardTint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 22, color: primaryStrong),
                    const SizedBox(height: 8),
                    Text(
                      item.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Baloo 2',
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        height: 1.1,
                        color: context.appInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                        color: context.appSlate,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 14),

        // Bottom Trophy / Insight Banner Card
        Material(
          color: cardTint,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: widget.onInsightTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withAlpha(
                        isDark ? 45 : 32,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFF59E0B),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.insightTitle,
                          style: TextStyle(
                            fontFamily: 'Baloo 2',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            height: 1.15,
                            color: context.appInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.insightSubtitle,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            height: 1.3,
                            color: context.appSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    CupertinoIcons.arrow_right,
                    size: 18,
                    color: trendColor,
                  ),
                ],
              ),
            ),
          ),
        ),

        if (widget.footerWidgets.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ...widget.footerWidgets,
        ],
      ],
    );
  }
}

class _TooltipArrowPainter extends CustomPainter {
  const _TooltipArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TooltipArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}
