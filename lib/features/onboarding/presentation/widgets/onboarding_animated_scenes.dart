import 'dart:math' as math;
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:material_ui/material_ui.dart';

enum OnboardingSceneType { meals, active, thrive }

/// Full-bleed looping flat-vector cartoon illustration with moving people,
/// swaying plants, clouds, and floating wellness icons — designed to feel like
/// a smooth animated video inside the onboarding intro slides.
class OnboardingAnimatedScene extends StatefulWidget {
  const OnboardingAnimatedScene({
    super.key,
    required this.sceneType,
  });

  final OnboardingSceneType sceneType;

  @override
  State<OnboardingAnimatedScene> createState() =>
      _OnboardingAnimatedSceneState();
}

class _OnboardingAnimatedSceneState extends State<OnboardingAnimatedScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final disableAnim = MediaQuery.of(context).disableAnimations;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = disableAnim ? 0.25 : _controller.value;
        return ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: CustomPaint(
            painter: _OnboardingScenePainter(
              sceneType: widget.sceneType,
              t: t,
              isDark: isDark,
              primary: context.appPrimary,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _OnboardingScenePainter extends CustomPainter {
  const _OnboardingScenePainter({
    required this.sceneType,
    required this.t,
    required this.isDark,
    required this.primary,
  });

  final OnboardingSceneType sceneType;
  final double t;
  final bool isDark;
  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = t * 2 * math.pi;

    // 1. Sky / backdrop gradient per scene
    final (topLight, botLight, topDark, botDark, accent) = switch (sceneType) {
      OnboardingSceneType.meals => (
          const Color(0xFFE7F9F1),
          const Color(0xFFCFF4E6),
          const Color(0xFF102A24),
          const Color(0xFF183B32),
          const Color(0xFF10B981),
        ),
      OnboardingSceneType.active => (
          const Color(0xFFE4F4FD),
          const Color(0xFFC8E9FA),
          const Color(0xFF102333),
          const Color(0xFF163349),
          const Color(0xFF0284C7),
        ),
      OnboardingSceneType.thrive => (
          const Color(0xFFFFF8E1),
          const Color(0xFFFFECB3),
          const Color(0xFF2E2614),
          const Color(0xFF3E3219),
          const Color(0xFFF59E0B),
        ),
    };

    final rect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark ? [topDark, botDark] : [topLight, botLight],
        ).createShader(rect),
    );

    // 2. Glowing sun / moon orb with gentle pulse
    final sunCenter = Offset(w * 0.80, h * 0.18);
    final sunPulse = 1.0 + math.sin(phase) * 0.06;
    canvas.drawCircle(
      sunCenter,
      w * 0.16 * sunPulse,
      Paint()
        ..color = (isDark ? accent : const Color(0xFFFDE68A)).withAlpha(isDark ? 45 : 105),
    );
    canvas.drawCircle(
      sunCenter,
      w * 0.085,
      Paint()..color = isDark ? const Color(0xFFE2E8F0) : const Color(0xFFFCD34D),
    );

    // 3. Drifting fluffy clouds
    final cloudPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.white).withAlpha(isDark ? 35 : 185);
    final c1x = ((w * 0.20 + t * w * 0.14) % (w + 60)) - 30;
    final c2x = ((w * 0.60 - t * w * 0.10) % (w + 60)) - 30;
    _drawCloud(canvas, Offset(c1x, h * 0.16), 24, cloudPaint);
    _drawCloud(canvas, Offset(c2x, h * 0.28), 18, cloudPaint);

    // 4. Layered rolling hills
    final farHill = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.3, h * 0.56, w * 0.6, h * 0.66)
      ..quadraticBezierTo(w * 0.85, h * 0.72, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      farHill,
      Paint()..color = accent.withAlpha(isDark ? 65 : 55),
    );

    final nearHill = Path()
      ..moveTo(0, h * 0.77)
      ..quadraticBezierTo(w * 0.35, h * 0.69, w * 0.7, h * 0.76)
      ..quadraticBezierTo(w * 0.9, h * 0.80, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      nearHill,
      Paint()..color = accent.withAlpha(isDark ? 105 : 85),
    );

    // 5. Swaying background leaves/plants
    final sway = math.sin(phase) * 0.14;
    _drawLeaf(canvas, Offset(w * 0.08, h * 0.78), -0.35 + sway, 46, accent.withAlpha(155));
    _drawLeaf(canvas, Offset(w * 0.13, h * 0.82), 0.2 + sway * 0.8, 36, accent.withAlpha(110));
    _drawLeaf(canvas, Offset(w * 0.92, h * 0.78), 0.3 - sway, 48, accent.withAlpha(155));
    _drawLeaf(canvas, Offset(w * 0.86, h * 0.82), -0.25 - sway * 0.8, 34, accent.withAlpha(110));

    // 6. Scene-specific animated cartoon characters
    switch (sceneType) {
      case OnboardingSceneType.meals:
        _drawMealsScene(canvas, size, phase);
      case OnboardingSceneType.active:
        _drawActiveScene(canvas, size, phase, t);
      case OnboardingSceneType.thrive:
        _drawThriveScene(canvas, size, phase);
    }

    // 7. Gentle floating sparkles/particles
    for (int i = 0; i < 6; i++) {
      final px = w * (0.14 + i * 0.14) + math.sin(phase + i * 1.1) * 10;
      final py = h * (0.28 + (i % 3) * 0.10) + math.cos(phase + i * 1.4) * 12;
      final r = 3.5 + (i % 2) * 1.8;
      canvas.drawCircle(
        Offset(px, py),
        r,
        Paint()..color = (i.isEven ? Colors.white : const Color(0xFFFDE68A)).withAlpha(180),
      );
    }
  }

  void _drawMealsScene(Canvas canvas, Size size, double phase) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.82;

    // Picnic mat
    final matRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.5, groundY), width: w * 0.62, height: 22),
      const Radius.circular(11),
    );
    canvas.drawRRect(matRect, Paint()..color = const Color(0xFFFEF3C7));

    // Left cheerful person holding an apple
    _drawCartoonPerson(
      canvas,
      centerBottom: Offset(w * 0.30, groundY - 6 + math.sin(phase) * 3),
      scale: h / 310,
      shirtColor: const Color(0xFF059669),
      skinColor: const Color(0xFFF5CBA7),
      hairColor: const Color(0xFF3E2723),
      leftArmAngle: -0.9 + math.sin(phase) * 0.18,
      rightArmAngle: 0.7 + math.cos(phase) * 0.12,
      legSwing: 0.05,
    );

    // Right cheerful person waving
    _drawCartoonPerson(
      canvas,
      centerBottom: Offset(w * 0.70, groundY - 6 + math.cos(phase) * 3),
      scale: h / 315,
      shirtColor: const Color(0xFF0284C7),
      skinColor: const Color(0xFFD99B6C),
      hairColor: const Color(0xFF1F2937),
      leftArmAngle: -0.7,
      rightArmAngle: 1.9 + math.sin(phase * 2) * 0.32,
      legSwing: -0.05,
    );

    // Central healthy food bowl with rising steam
    final bowlCenter = Offset(w * 0.50, groundY - 12);
    canvas.drawArc(
      Rect.fromCenter(center: bowlCenter, width: 64, height: 42),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFFF97316),
    );
    // Green salad/veggie mounds inside bowl
    canvas.drawCircle(Offset(bowlCenter.dx - 14, bowlCenter.dy - 2), 11, Paint()..color = const Color(0xFF22C55E));
    canvas.drawCircle(Offset(bowlCenter.dx + 12, bowlCenter.dy - 2), 10, Paint()..color = const Color(0xFF4ADE80));
    canvas.drawCircle(Offset(bowlCenter.dx, bowlCenter.dy - 6), 12, Paint()..color = const Color(0xFFFACC15));
    // Rising animated steam lines
    final steamPaint = Paint()
      ..color = Colors.white.withAlpha(170)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (int i = -1; i <= 1; i++) {
      final sx = bowlCenter.dx + i * 14;
      final syOffset = ((t + (i + 1) * 0.25) % 1.0) * 28;
      final steamPath = Path()
        ..moveTo(sx, bowlCenter.dy - 20 - syOffset)
        ..quadraticBezierTo(sx + 5, bowlCenter.dy - 28 - syOffset, sx - 2, bowlCenter.dy - 36 - syOffset);
      canvas.drawPath(steamPath, steamPaint);
    }

    // Floating heart above center
    _drawHeart(
      canvas,
      Offset(w * 0.50, h * 0.34 + math.sin(phase) * 8),
      15,
      const Color(0xFFF43F5E),
    );
  }

  void _drawActiveScene(Canvas canvas, Size size, double phase, double t) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.81;

    // Animated dashed track line
    final dashPaint = Paint()
      ..color = Colors.white.withAlpha(175)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final shift = (t * 48) % 24;
    for (double x = -shift; x < w + 24; x += 24) {
      canvas.drawLine(Offset(x, groundY + 6), Offset(x + 12, groundY + 6), dashPaint);
    }

    // Walking/jogging person 1 (left-center)
    final walkBob1 = (math.sin(phase * 2)).abs() * 8;
    _drawCartoonPerson(
      canvas,
      centerBottom: Offset(w * 0.35, groundY - walkBob1),
      scale: h / 285,
      shirtColor: const Color(0xFF0284C7),
      skinColor: const Color(0xFFF5CBA7),
      hairColor: const Color(0xFF1E293B),
      leftArmAngle: math.sin(phase * 2) * 0.85,
      rightArmAngle: -math.sin(phase * 2) * 0.85,
      legSwing: math.sin(phase * 2) * 0.55,
    );

    // Walking/jogging person 2 (right-center)
    final walkBob2 = (math.cos(phase * 2)).abs() * 7;
    _drawCartoonPerson(
      canvas,
      centerBottom: Offset(w * 0.64, groundY - walkBob2),
      scale: h / 305,
      shirtColor: const Color(0xFF10B981),
      skinColor: const Color(0xFFC68642),
      hairColor: const Color(0xFF3E2723),
      leftArmAngle: -math.sin(phase * 2) * 0.80,
      rightArmAngle: math.sin(phase * 2) * 0.80,
      legSwing: -math.sin(phase * 2) * 0.52,
    );

    // Floating pulsing heart & water droplet
    final heartScale = 1.0 + math.sin(phase * 2) * 0.14;
    _drawHeart(
      canvas,
      Offset(w * 0.24, h * 0.36 + math.cos(phase) * 7),
      16 * heartScale,
      const Color(0xFFF43F5E),
    );
    _drawDroplet(
      canvas,
      Offset(w * 0.77, h * 0.38 + math.sin(phase) * 8),
      14,
      const Color(0xFF0EA5E9),
    );
  }

  void _drawThriveScene(Canvas canvas, Size size, double phase) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.81;

    // Gentle expanding mindfulness halo behind central person
    final haloR = (w * 0.20) + math.sin(phase) * 14;
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.54),
      haloR,
      Paint()..color = const Color(0xFFF59E0B).withAlpha(isDark ? 45 : 65),
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.54),
      haloR * 0.72,
      Paint()..color = const Color(0xFF10B981).withAlpha(isDark ? 45 : 55),
    );

    // Central happy person celebrating / stretching arms skyward
    _drawCartoonPerson(
      canvas,
      centerBottom: Offset(w * 0.50, groundY - (math.sin(phase)).abs() * 6),
      scale: h / 255,
      shirtColor: const Color(0xFF8B5CF6),
      skinColor: const Color(0xFFF1C27D),
      hairColor: const Color(0xFF27272A),
      leftArmAngle: -2.2 + math.sin(phase) * 0.2,
      rightArmAngle: 2.2 - math.sin(phase) * 0.2,
      legSwing: 0.14,
    );

    // Floating hearts & stars around celebration
    _drawHeart(canvas, Offset(w * 0.24, h * 0.42 + math.sin(phase) * 9), 14, const Color(0xFFF43F5E));
    _drawHeart(canvas, Offset(w * 0.76, h * 0.44 + math.cos(phase) * 9), 13, const Color(0xFF10B981));
    _drawDroplet(canvas, Offset(w * 0.30, h * 0.26 + math.cos(phase) * 6), 11, const Color(0xFF0EA5E9));
  }

  void _drawCartoonPerson(
    Canvas canvas, {
    required Offset centerBottom,
    required double scale,
    required Color shirtColor,
    required Color skinColor,
    required Color hairColor,
    required double leftArmAngle,
    required double rightArmAngle,
    required double legSwing,
  }) {
    canvas.save();
    canvas.translate(centerBottom.dx, centerBottom.dy);
    canvas.scale(scale.clamp(0.65, 1.35));

    final legPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 42, height: 10),
      Paint()..color = Colors.black.withAlpha(32),
    );

    // Legs
    canvas.save();
    canvas.translate(-7, -38);
    canvas.rotate(legSwing);
    canvas.drawLine(Offset.zero, const Offset(0, 36), legPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(7, -38);
    canvas.rotate(-legSwing);
    canvas.drawLine(Offset.zero, const Offset(0, 36), legPaint);
    canvas.restore();

    // Arms (behind/beside torso)
    final armPaint = Paint()
      ..color = skinColor
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(-16, -72);
    canvas.rotate(leftArmAngle);
    canvas.drawLine(Offset.zero, const Offset(0, 30), armPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(16, -72);
    canvas.rotate(rightArmAngle);
    canvas.drawLine(Offset.zero, const Offset(0, 30), armPaint);
    canvas.restore();

    // Torso (rounded pill shirt)
    final torso = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-18, -78, 36, 44),
      const Radius.circular(14),
    );
    canvas.drawRRect(torso, Paint()..color = shirtColor);

    // Head
    canvas.drawCircle(const Offset(0, -98), 18, Paint()..color = skinColor);
    // Hair cap
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, -101), radius: 18.5),
      math.pi,
      math.pi,
      true,
      Paint()..color = hairColor,
    );
    // Happy eyes & smile
    final facePaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawCircle(const Offset(-6, -98), 2.2, facePaint);
    canvas.drawCircle(const Offset(6, -98), 2.2, facePaint);
    final smilePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, -93), width: 12, height: 8),
      0.15,
      math.pi - 0.3,
      false,
      smilePaint,
    );

    canvas.restore();
  }

  void _drawCloud(Canvas canvas, Offset center, double r, Paint paint) {
    canvas.drawCircle(center, r * 0.65, paint);
    canvas.drawCircle(Offset(center.dx - r * 0.55, center.dy + r * 0.14), r * 0.48, paint);
    canvas.drawCircle(Offset(center.dx + r * 0.55, center.dy + r * 0.12), r * 0.50, paint);
  }

  void _drawLeaf(Canvas canvas, Offset base, double angle, double size, Color color) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size * 0.45, -size * 0.45, 0, -size)
      ..quadraticBezierTo(-size * 0.45, -size * 0.45, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  void _drawHeart(Canvas canvas, Offset c, double s, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s * 0.45)
      ..cubicTo(c.dx - s, c.dy - s * 0.15, c.dx - s * 0.55, c.dy - s * 0.85, c.dx, c.dy - s * 0.25)
      ..cubicTo(c.dx + s * 0.55, c.dy - s * 0.85, c.dx + s, c.dy - s * 0.15, c.dx, c.dy + s * 0.45)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawDroplet(Canvas canvas, Offset c, double s, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + s * 0.9, c.dy + s * 0.15, c.dx, c.dy + s * 0.8)
      ..quadraticBezierTo(c.dx - s * 0.9, c.dy + s * 0.15, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _OnboardingScenePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.sceneType != sceneType ||
      oldDelegate.isDark != isDark ||
      oldDelegate.primary != primary;
}
