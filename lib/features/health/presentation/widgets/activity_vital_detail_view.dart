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
  int? _selectedPointIndex;

  @override
  void didUpdateWidget(covariant ActivityVitalDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRange != widget.selectedRange ||
        oldWidget.series.length != widget.series.length) {
      _selectedPointIndex = null;
    }
  }

  String _formatPointValue(double v) {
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
        (_selectedPointIndex != null && _selectedPointIndex! < series.length)
        ? _selectedPointIndex!
        : peakIndex;

    final cardTint = context.appPrimaryContainerTint;
    final primaryRaw = context.appPrimary;
    final primaryStrong = context.appPrimaryStrong;
    final onPrimaryStrong = context.appOnPrimaryStrong;
    final lineAccent = Color.lerp(primaryStrong, primaryRaw, 0.28)!;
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

        // Smooth Area Line Graph Chart with Floating Active Tooltip Pill
        LayoutBuilder(
          builder: (context, constraints) {
            final chartWidth = constraints.maxWidth;
            const chartHeight = 186.0;
            const tooltipZone = 42.0;
            const sidePadding = 12.0;
            const bottomPadding = 10.0;
            const graphHeight = chartHeight - tooltipZone - bottomPadding;
            final usableWidth = math.max(1.0, chartWidth - sidePadding * 2);
            final count = series.length;

            double xForIndex(int index) {
              if (count <= 1) return chartWidth / 2;
              return sidePadding + (index / (count - 1)) * usableWidth;
            }

            double yForValue(double v) {
              if (maxVal <= 0) {
                return tooltipZone + graphHeight * 0.88;
              }
              final frac = (v / maxVal).clamp(0.0, 1.0);
              return tooltipZone + graphHeight * (1.0 - frac * 0.86) - graphHeight * 0.04;
            }

            void updateSelectedFromDx(double localX) {
              if (count <= 1) {
                setState(() => _selectedPointIndex = 0);
                return;
              }
              final normalized =
                  ((localX - sidePadding) / usableWidth).clamp(0.0, 1.0);
              final idx = (normalized * (count - 1)).round().clamp(0, count - 1);
              if (_selectedPointIndex != idx) {
                setState(() => _selectedPointIndex = idx);
              }
            }

            final activeX = xForIndex(activeIndex);
            final activeY = yForValue(series[activeIndex]);
            final tooltipText = _formatPointValue(series[activeIndex]);
            final tooltipWidth = math.max(58.0, tooltipText.length * 9.5 + 22);
            final leftPos = (activeX - tooltipWidth / 2)
                .clamp(0.0, math.max<double>(0.0, chartWidth - tooltipWidth))
                .toDouble();
            final pillTop = math.max(0.0, activeY - 40);

            return Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => updateSelectedFromDx(d.localPosition.dx),
                  onHorizontalDragStart: (d) =>
                      updateSelectedFromDx(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) =>
                      updateSelectedFromDx(d.localPosition.dx),
                  child: SizedBox(
                    height: chartHeight,
                    width: chartWidth,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _SmoothLineGraphPainter(
                              series: series,
                              maxVal: maxVal,
                              activeIndex: activeIndex,
                              lineColor: primaryStrong,
                              lineSecondaryColor: lineAccent,
                              gridColor: context.appSlate.withAlpha(isDark ? 42 : 30),
                              dotBorderColor: context.appSurface,
                              topPadding: tooltipZone,
                              bottomPadding: bottomPadding,
                              sidePadding: sidePadding,
                              isDark: isDark,
                            ),
                          ),
                        ),
                        // Floating Active Tooltip Pill
                        Positioned(
                          left: leftPos,
                          top: pillTop,
                          child: IgnorePointer(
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
                                        color: primaryStrong.withAlpha(65),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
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
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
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

class _SmoothLineGraphPainter extends CustomPainter {
  const _SmoothLineGraphPainter({
    required this.series,
    required this.maxVal,
    required this.activeIndex,
    required this.lineColor,
    required this.lineSecondaryColor,
    required this.gridColor,
    required this.dotBorderColor,
    required this.topPadding,
    required this.bottomPadding,
    required this.sidePadding,
    required this.isDark,
  });

  final List<double> series;
  final double maxVal;
  final int activeIndex;
  final Color lineColor;
  final Color lineSecondaryColor;
  final Color gridColor;
  final Color dotBorderColor;
  final double topPadding;
  final double bottomPadding;
  final double sidePadding;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final graphHeight = math.max(1.0, size.height - topPadding - bottomPadding);
    final usableWidth = math.max(1.0, size.width - sidePadding * 2);
    final baselineY = topPadding + graphHeight;

    // 1. Subtle dashed horizontal gridlines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    for (int g = 0; g < 4; g++) {
      final y = topPadding + graphHeight * (g / 3.0);
      _drawDashedLine(
        canvas,
        Offset(sidePadding, y),
        Offset(size.width - sidePadding, y),
        gridPaint,
        dash: 4,
        gap: 4,
      );
    }

    if (series.isEmpty) return;

    final points = <Offset>[];
    final count = series.length;
    for (int i = 0; i < count; i++) {
      final x = count <= 1
          ? size.width / 2
          : sidePadding + (i / (count - 1)) * usableWidth;
      final y = maxVal <= 0
          ? topPadding + graphHeight * 0.88
          : topPadding +
                graphHeight * (1.0 - (series[i] / maxVal).clamp(0.0, 1.0) * 0.86) -
                graphHeight * 0.04;
      points.add(Offset(x, y));
    }

    // 2. Smooth cubic Bezier path
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length == 1) {
      linePath.lineTo(points.first.dx + 1, points.first.dy);
    } else {
      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }
    }

    // 3. Gradient area fill underneath the curve
    if (points.length >= 2) {
      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, baselineY)
        ..lineTo(points.first.dx, baselineY)
        ..close();

      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withAlpha(isDark ? 95 : 70),
            lineSecondaryColor.withAlpha(isDark ? 24 : 18),
            lineColor.withAlpha(0),
          ],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(Rect.fromLTWH(0, topPadding, size.width, graphHeight));
      canvas.drawPath(areaPath, areaPaint);
    }

    // 4. Vertical dashed guide line at active point
    final clampedActive = activeIndex.clamp(0, points.length - 1);
    final activePt = points[clampedActive];
    final guidePaint = Paint()
      ..color = lineColor.withAlpha(isDark ? 120 : 90)
      ..strokeWidth = 1.4;
    _drawDashedLine(
      canvas,
      Offset(activePt.dx, activePt.dy),
      Offset(activePt.dx, baselineY),
      guidePaint,
      dash: 4,
      gap: 4,
    );

    // 5. Crisp gradient stroke curve
    final strokePaint = Paint()
      ..shader = LinearGradient(
        colors: [lineSecondaryColor, lineColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    // 6. Subtle data point dots (skip clutter on dense series like 24h/30d)
    final showAllDots = points.length <= 14;
    if (showAllDots) {
      for (int i = 0; i < points.length; i++) {
        if (i == clampedActive) continue;
        final pt = points[i];
        canvas.drawCircle(
          pt,
          3.4,
          Paint()..color = dotBorderColor,
        );
        canvas.drawCircle(
          pt,
          2.2,
          Paint()..color = lineColor.withAlpha(200),
        );
      }
    }

    // 7. Highlighted active point halo + ringed dot
    canvas.drawCircle(
      activePt,
      11.5,
      Paint()..color = lineColor.withAlpha(isDark ? 65 : 40),
    );
    canvas.drawCircle(
      activePt,
      6.8,
      Paint()..color = dotBorderColor,
    );
    canvas.drawCircle(
      activePt,
      4.5,
      Paint()..color = lineColor,
    );
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= 0) return;
    final ux = dx / dist;
    final uy = dy / dist;
    double d = 0;
    while (d < dist) {
      final segEnd = math.min(d + dash, dist);
      canvas.drawLine(
        Offset(start.dx + ux * d, start.dy + uy * d),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothLineGraphPainter oldDelegate) {
    return oldDelegate.activeIndex != activeIndex ||
        oldDelegate.maxVal != maxVal ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.isDark != isDark ||
        oldDelegate.series != series;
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
