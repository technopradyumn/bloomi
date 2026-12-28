import 'dart:math' as math;

import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/features/home/presentation/widgets/home_redesign_widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Full-card animated & illustrated streak banner shown at the bottom of Home.
class HomeStreakCard extends StatefulWidget {
  const HomeStreakCard({
    required this.streakDays,
    required this.onTap,
    super.key,
  });

  final int streakDays;
  final VoidCallback onTap;

  @override
  State<HomeStreakCard> createState() => _HomeStreakCardState();
}

class _HomeStreakCardState extends State<HomeStreakCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _subtitleForStreak(int days) {
    if (days <= 0) {
      return 'Log a healthy action today to spark your streak!';
    } else if (days == 1) {
      return 'First spark lit! Keep going tomorrow to build momentum.';
    } else if (days < 7) {
      return '${7 - days} more days to unlock your full week bloom!';
    } else if (days < 30) {
      return 'You are on fire! Your daily rhythm is blooming strong.';
    }
    return 'Unstoppable consistency! Every day counts.';
  }

  String _tierLabel(int days) {
    if (days <= 0) return 'START TODAY';
    if (days < 7) return 'RISING SPARK';
    if (days < 30) return 'ON FIRE';
    return 'BLOOM LEGEND';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final days = widget.streakDays < 0 ? 0 : widget.streakDays;
    final activeDots = days >= 7 ? 7 : days;
    final titleColor = isDark ? const Color(0xFFFFF7ED) : const Color(0xFF431407);
    final subColor = isDark
        ? const Color(0xFFFED7AA).withAlpha(225)
        : const Color(0xFF7C2D12).withAlpha(215);
    final badgeBg = isDark
        ? const Color(0xFFFB923C).withAlpha(55)
        : const Color(0xFFFFFFFF).withAlpha(195);
    final badgeBorder = isDark
        ? const Color(0xFFFDBA74).withAlpha(120)
        : const Color(0xFFEA580C).withAlpha(80);
    final badgeText = isDark ? const Color(0xFFFED7AA) : const Color(0xFFC2410C);
    final cardBorder = isDark
        ? const Color(0xFFFB923C).withAlpha(90)
        : const Color(0xFFFDBA74).withAlpha(185);

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutQuad,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(HomeLayout.cardRadius + 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(HomeLayout.cardRadius + 4),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 196),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(HomeLayout.cardRadius + 4),
              border: Border.all(color: cardBorder, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: (isDark
                          ? const Color(0xFFEA580C)
                          : const Color(0xFFF97316))
                      .withAlpha(isDark ? 55 : 40),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // Full-card animated illustration background
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _StreakScenePainter(
                          progress: _controller.value,
                          isDark: isDark,
                          streakDays: days,
                        ),
                      );
                    },
                  ),
                ),
                // Foreground content layered cleanly over illustration
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top row: tier badge + chevron pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: badgeBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 13,
                                  color: badgeText,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _tierLabel(days),
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                    color: badgeText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withAlpha(24)
                                  : Colors.white.withAlpha(185),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              CupertinoIcons.chevron_forward,
                              size: 15,
                              color: badgeText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Middle row: big streak counter + animated flame emblem
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '$days',
                                      style: TextStyle(
                                        fontFamily: 'Baloo 2',
                                        fontSize: 44,
                                        fontWeight: FontWeight.w800,
                                        height: 0.95,
                                        color: titleColor,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      days == 1 ? 'Day Streak' : 'Days Streak',
                                      style: TextStyle(
                                        fontFamily: 'Baloo 2',
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        height: 1.0,
                                        color: titleColor.withAlpha(225),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _subtitleForStreak(days),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.3,
                                    color: subColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Animated glowing flame emblem
                          AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              final t = _controller.value * 2 * math.pi;
                              final scale = 1.0 + 0.055 * math.sin(t * 2);
                              final tilt = 0.04 * math.sin(t);
                              return Transform.rotate(
                                angle: tilt,
                                child: Transform.scale(
                                  scale: scale,
                                  child: SizedBox(
                                    width: 72,
                                    height: 72,
                                    child: CustomPaint(
                                      painter: _FlameEmblemPainter(
                                        progress: _controller.value,
                                        isActive: days > 0,
                                        isDark: isDark,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Bottom 7-day flame progress dots strip
                      Row(
                        children: List<Widget>.generate(7, (index) {
                          final lit = index < activeDots;
                          return Expanded(
                            child: Container(
                              margin: EdgeInsets.only(right: index == 6 ? 0 : 6),
                              height: 28,
                              decoration: BoxDecoration(
                                color: lit
                                    ? (isDark
                                        ? const Color(0xFFFB923C).withAlpha(225)
                                        : const Color(0xFFEA580C))
                                    : (isDark
                                        ? Colors.white.withAlpha(28)
                                        : Colors.white.withAlpha(155)),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: lit
                                      ? Colors.white.withAlpha(isDark ? 90 : 120)
                                      : (isDark
                                          ? Colors.white.withAlpha(35)
                                          : const Color(0xFFEA580C)
                                              .withAlpha(45)),
                                ),
                              ),
                              child: Icon(
                                Icons.local_fire_department_rounded,
                                size: 15,
                                color: lit
                                    ? Colors.white
                                    : (isDark
                                        ? const Color(0xFFFED7AA).withAlpha(90)
                                        : const Color(0xFF9A3412).withAlpha(95)),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakScenePainter extends CustomPainter {
  const _StreakScenePainter({
    required this.progress,
    required this.isDark,
    required this.streakDays,
  });

  final double progress;
  final bool isDark;
  final int streakDays;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = progress * 2 * math.pi;

    // 1. Full-card atmospheric sky gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [
                Color(0xFF2B1422),
                Color(0xFF3E1C1A),
                Color(0xFF1F1624),
              ]
            : const [
                Color(0xFFFFF3E0),
                Color(0xFFFFDFC2),
                Color(0xFFFFF7ED),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // 2. Breathing radial sun / ember aura behind the flame side
    final glowCenter = Offset(w * 0.82, h * 0.44);
    final pulseRadius = h * (0.62 + 0.08 * math.sin(t * 2));
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: isDark
            ? [
                const Color(0xFFFB923C).withAlpha(110),
                const Color(0xFFF43F5E).withAlpha(45),
                Colors.transparent,
              ]
            : [
                const Color(0xFFFBBF24).withAlpha(140),
                const Color(0xFFFB923C).withAlpha(60),
                Colors.transparent,
              ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: pulseRadius));
    canvas.drawCircle(glowCenter, pulseRadius, glowPaint);

    // 3. Soft decorative rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = (isDark ? const Color(0xFFFDBA74) : const Color(0xFFEA580C))
          .withAlpha(isDark ? 36 : 26);
    canvas.drawCircle(glowCenter, 54 + 4 * math.sin(t), ringPaint);
    canvas.drawCircle(glowCenter, 84 + 6 * math.cos(t), ringPaint);

    // 4. Layered organic landscape hills across bottom
    final backHill = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.25, h * 0.58, w * 0.52, h * 0.72)
      ..quadraticBezierTo(w * 0.78, h * 0.84, w, h * 0.64)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      backHill,
      Paint()
        ..color = isDark
            ? const Color(0xFF4B2118).withAlpha(145)
            : const Color(0xFFFDBA74).withAlpha(95),
    );

    final frontHill = Path()
      ..moveTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.32, h * 0.70, w * 0.64, h * 0.86)
      ..quadraticBezierTo(w * 0.84, h * 0.96, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      frontHill,
      Paint()
        ..color = isDark
            ? const Color(0xFF331510).withAlpha(200)
            : const Color(0xFFFB923C).withAlpha(58),
    );

    // 5. Subtle swaying botanical leaves on left & right edges
    _drawSwayingLeaf(
      canvas,
      Offset(w * 0.08, h * 0.98),
      -0.35 + 0.08 * math.sin(t),
      26,
      isDark ? const Color(0xFF2DD4BF).withAlpha(75) : const Color(0xFF0D9488).withAlpha(42),
    );
    _drawSwayingLeaf(
      canvas,
      Offset(w * 0.13, h * 1.0),
      0.22 + 0.07 * math.cos(t),
      20,
      isDark ? const Color(0xFFFDBA74).withAlpha(75) : const Color(0xFFEA580C).withAlpha(42),
    );
    _drawSwayingLeaf(
      canvas,
      Offset(w * 0.93, h * 0.99),
      -0.42 + 0.09 * math.cos(t),
      24,
      isDark ? const Color(0xFFFDBA74).withAlpha(80) : const Color(0xFFF59E0B).withAlpha(52),
    );

    // 6. Floating animated embers & golden sparkles across entire card
    const particles = [
      (0.12, 0.22, 2.4, 0.0),
      (0.24, 0.65, 1.8, 0.18),
      (0.36, 0.30, 2.8, 0.33),
      (0.49, 0.52, 2.0, 0.47),
      (0.58, 0.18, 2.5, 0.61),
      (0.69, 0.72, 1.9, 0.74),
      (0.76, 0.28, 3.0, 0.85),
      (0.88, 0.62, 2.2, 0.12),
      (0.92, 0.24, 2.6, 0.42),
      (0.44, 0.80, 1.7, 0.55),
    ];

    for (final p in particles) {
      final phase = (progress + p.$4) % 1.0;
      final px = w * p.$1 + math.sin(phase * 2 * math.pi) * 8;
      final py = h * p.$2 - phase * 26 + 13;
      final opacity = math.sin(phase * math.pi).clamp(0.15, 0.95);
      final color = isDark
          ? const Color(0xFFFDE68A).withAlpha((opacity * 195).round())
          : const Color(0xFFEA580C).withAlpha((opacity * 125).round());
      canvas.drawCircle(Offset(px, py), p.$3, Paint()..color = color);
    }

    // 7. Tiny twilight stars in dark mode
    if (isDark) {
      final starPaint = Paint()..color = Colors.white.withAlpha(110);
      for (final s in const [(0.16, 0.14), (0.31, 0.10), (0.52, 0.12), (0.66, 0.20)]) {
        final twinkle = 0.55 + 0.45 * math.sin(t * 2 + s.$1 * 10);
        starPaint.color = const Color(0xFFFFF7ED).withAlpha((twinkle * 145).round());
        canvas.drawCircle(Offset(w * s.$1, h * s.$2), 1.4, starPaint);
      }
    }
  }

  void _drawSwayingLeaf(
    Canvas canvas,
    Offset base,
    double angle,
    double length,
    Color color,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-length * 0.45, -length * 0.55, 0, -length)
      ..quadraticBezierTo(length * 0.45, -length * 0.55, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StreakScenePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.streakDays != streakDays;
}

class _FlameEmblemPainter extends CustomPainter {
  const _FlameEmblemPainter({
    required this.progress,
    required this.isActive,
    required this.isDark,
  });

  final double progress;
  final bool isActive;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final t = progress * 2 * math.pi;

    // Soft glass halo medallion
    final discPaint = Paint()
      ..color = isDark
          ? const Color(0xFFFB923C).withAlpha(45)
          : Colors.white.withAlpha(185);
    canvas.drawCircle(Offset(cx, cy), w * 0.46, discPaint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = isActive
          ? (isDark ? const Color(0xFFFDBA74) : const Color(0xFFEA580C))
              .withAlpha(isDark ? 140 : 95)
          : Colors.grey.withAlpha(90);
    canvas.drawCircle(Offset(cx, cy), w * 0.46, ringPaint);

    // Outer flickering flame
    final tipShift = math.sin(t * 2) * 2.5;
    final outerFlame = Path()
      ..moveTo(cx, cy + h * 0.28)
      ..cubicTo(
        cx - w * 0.27,
        cy + h * 0.20,
        cx - w * 0.25,
        cy - h * 0.08,
        cx + tipShift,
        cy - h * 0.30,
      )
      ..cubicTo(
        cx + w * 0.14,
        cy - h * 0.14,
        cx + w * 0.27,
        cy - h * 0.02,
        cx + w * 0.24,
        cy + h * 0.14,
      )
      ..quadraticBezierTo(cx + w * 0.16, cy + h * 0.28, cx, cy + h * 0.28)
      ..close();

    final outerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: isActive
            ? const [Color(0xFFEA580C), Color(0xFFF97316), Color(0xFFFBBF24)]
            : [
                AppColors.slate.withAlpha(160),
                AppColors.slate.withAlpha(110),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(outerFlame, outerPaint);

    // Inner glowing core flame
    final innerShift = -math.sin(t * 3) * 1.4;
    final innerFlame = Path()
      ..moveTo(cx, cy + h * 0.24)
      ..cubicTo(
        cx - w * 0.13,
        cy + h * 0.18,
        cx - w * 0.11,
        cy + h * 0.0,
        cx + innerShift,
        cy - h * 0.10,
      )
      ..cubicTo(
        cx + w * 0.11,
        cy + h * 0.0,
        cx + w * 0.13,
        cy + h * 0.18,
        cx,
        cy + h * 0.24,
      )
      ..close();

    canvas.drawPath(
      innerFlame,
      Paint()
        ..color = isActive
            ? const Color(0xFFFEF08A)
            : Colors.white.withAlpha(140),
    );
  }

  @override
  bool shouldRepaint(covariant _FlameEmblemPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isActive != isActive ||
      oldDelegate.isDark != isDark;
}
