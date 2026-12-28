import 'dart:math' as math;
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/widgets/bloomi_overlays.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  static bool _isAuthInProgress = false;
  bool _isLocalLoading = false;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthUnauthenticatedState || authState is AuthInitialState) {
      _isAuthInProgress = false;
      _isLocalLoading = false;
    }
  }

  void _handleGetStarted() {
    setState(() => _isLocalLoading = true);
    _isAuthInProgress = true;

    context.read<AuthBloc>().add(
      const AuthSignInRequested(displayName: ''),
    );
  }

  void _showDisclaimerDialog() {
    BloomiDialog.show<void>(
      context,
      title: 'General Wellness Disclaimer',
      content:
          'Bloomi is a personal wellness and lifestyle tracking tool. It is NOT a medical device and is not intended to diagnose, treat, cure, or prevent any medical condition or disease. All calorie, nutrition, and health targets are estimates for informational purposes only. Always consult a qualified healthcare professional before making significant dietary or fitness changes.',
      confirmLabel: 'I Understand',
      onConfirm: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final authState = context.watch<AuthBloc>().state;
    final isAuthenticating =
        _isLocalLoading ||
        _isAuthInProgress ||
        authState is AuthLoadingState ||
        (authState is AuthAuthenticatedState && authState.user != null);

    final primaryColor = context.appPrimary;
    final deepAccent = isDark
        ? Color.lerp(primaryColor, Colors.white, 0.25)!
        : Color.lerp(primaryColor, AppColors.mintDark, 0.72)!;
    final buttonFg =
        ThemeData.estimateBrightnessForColor(primaryColor) == Brightness.dark
        ? Colors.white
        : AppColors.ink;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticatedState) {
          _isAuthInProgress = false;
          if (mounted) {
            setState(() => _isLocalLoading = false);
          }
          if (state.errorMessage != null && mounted) {
            BloomiToast.show(
              context,
              message: state.errorMessage!,
              icon: CupertinoIcons.info_circle,
            );
          }
        } else if (state is AuthAuthenticatedState) {
          _isAuthInProgress = true;
          final user = state.user!;
          if (user.isUnder18) {
            context.go('/under-18');
            return;
          }
          if (user.isFirstTimeUser) {
            context.go('/onboarding/intro');
            return;
          }
          if (user.isReinstall) {
            context.go('/onboarding/intro?mode=reinstall');
            return;
          }
          context.go('/home');
        }
      },
      child: Scaffold(
        backgroundColor: context.appBackground,
        body: Stack(
          children: [
            // Soft layered waves tinted with the app's primary color
            Positioned.fill(
              child: CustomPaint(
                painter: _WelcomeWavesPainter(
                  primaryColor: primaryColor,
                  deepAccent: deepAccent,
                  isDark: isDark,
                ),
              ),
            ),
            SafeArea(
              maintainBottomViewPadding: true,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final content = Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: AppSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Align(
                              alignment: Alignment.topRight,
                              child: IconButton(
                                onPressed: _showDisclaimerDialog,
                                tooltip: 'Wellness Disclaimer & Terms',
                                icon: Icon(
                                  CupertinoIcons.info_circle,
                                  size: 20,
                                  color: context.appSlate.withAlpha(170),
                                ),
                              ),
                            ),
                            const Spacer(flex: 2),

                            // Centered Leaf Logo + Brand Title + Tagline
                            _BloomiLeafMark(
                              size: 98,
                              primaryColor: primaryColor,
                              deepAccent: deepAccent,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Bloomi',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Baloo 2',
                                fontWeight: FontWeight.w800,
                                fontSize: 44,
                                letterSpacing: -0.6,
                                color: deepAccent,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Track. Improve. Thrive.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: context.appSlate,
                                letterSpacing: 0.1,
                              ),
                            ),

                            const Spacer(flex: 4),

                            // Lower Promise Headline + Primary Underline
                            Text(
                              'Your Health,\nOur Priority',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                height: 1.25,
                                color: deepAccent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 112,
                              height: 12,
                              child: CustomPaint(
                                painter: _SmileUnderlinePainter(
                                  color: primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 26),

                            // Full-width Primary CTA Pill Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: isAuthenticating
                                    ? null
                                    : _handleGetStarted,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: buttonFg,
                                  disabledBackgroundColor: primaryColor
                                      .withAlpha(160),
                                  elevation: 4,
                                  shadowColor: primaryColor.withAlpha(90),
                                  shape: const StadiumBorder(),
                                ),
                                child: isAuthenticating
                                    ? SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: buttonFg,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Get Started',
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              fontWeight: FontWeight.w800,
                                              fontSize: 17,
                                              color: buttonFg,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Icon(
                                            CupertinoIcons.arrow_right,
                                            size: 19,
                                            color: buttonFg,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );

                  if (constraints.maxHeight >= 560) {
                    return SizedBox(
                      height: constraints.maxHeight,
                      width: constraints.maxWidth,
                      child: content,
                    );
                  }
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 560),
                      child: SizedBox(
                        height: 560,
                        width: constraints.maxWidth,
                        child: content,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BloomiLeafMark extends StatelessWidget {
  const _BloomiLeafMark({
    required this.size,
    required this.primaryColor,
    required this.deepAccent,
  });

  final double size;
  final Color primaryColor;
  final Color deepAccent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withAlpha(75),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/app_logo_512.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => CustomPaint(
          painter: _BloomiLeafPainter(
            primaryColor: primaryColor,
            deepAccent: deepAccent,
          ),
        ),
      ),
    );
  }
}

class _BloomiLeafPainter extends CustomPainter {
  const _BloomiLeafPainter({
    required this.primaryColor,
    required this.deepAccent,
  });

  final Color primaryColor;
  final Color deepAccent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Right upright primary/deep leaf
    canvas.save();
    canvas.translate(w * 0.62, h * 0.56);
    canvas.rotate(0.42);
    final rightRect = Rect.fromCenter(
      center: Offset(0, -h * 0.22),
      width: w * 0.44,
      height: h * 0.74,
    );
    final rightLeaf = Path()
      ..moveTo(0, rightRect.bottom)
      ..quadraticBezierTo(
        rightRect.right,
        rightRect.center.dy,
        0,
        rightRect.top,
      )
      ..quadraticBezierTo(
        rightRect.left,
        rightRect.center.dy,
        0,
        rightRect.bottom,
      )
      ..close();
    final rightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [primaryColor, deepAccent],
      ).createShader(rightRect);
    canvas.drawPath(rightLeaf, rightPaint);
    canvas.restore();

    // Left softer primary-tinted leaf overlapping at stem base
    canvas.save();
    canvas.translate(w * 0.46, h * 0.78);
    canvas.rotate(-0.68);
    final leftRect = Rect.fromCenter(
      center: Offset(0, -h * 0.26),
      width: w * 0.42,
      height: h * 0.68,
    );
    final leftLeaf = Path()
      ..moveTo(0, leftRect.bottom)
      ..quadraticBezierTo(
        leftRect.right,
        leftRect.center.dy,
        0,
        leftRect.top,
      )
      ..quadraticBezierTo(
        leftRect.left,
        leftRect.center.dy,
        0,
        leftRect.bottom,
      )
      ..close();
    final leftPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(primaryColor, Colors.white, 0.35)!,
          primaryColor,
        ],
      ).createShader(leftRect);
    canvas.drawPath(leftLeaf, leftPaint);
    canvas.restore();

    // Overlapping heart accent
    canvas.save();
    canvas.translate(w * 0.50, h * 0.80);
    canvas.rotate(0.18);
    final centerRect = Rect.fromCenter(
      center: Offset(0, -h * 0.17),
      width: w * 0.20,
      height: h * 0.36,
    );
    final centerLeaf = Path()
      ..moveTo(0, centerRect.bottom)
      ..quadraticBezierTo(
        centerRect.right,
        centerRect.center.dy,
        0,
        centerRect.top,
      )
      ..quadraticBezierTo(
        centerRect.left,
        centerRect.center.dy,
        0,
        centerRect.bottom,
      )
      ..close();
    canvas.drawPath(centerLeaf, Paint()..color = deepAccent.withAlpha(185));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BloomiLeafPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.deepAccent != deepAccent;
}

class _SmileUnderlinePainter extends CustomPainter {
  const _SmileUnderlinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mainStroke = Paint()
      ..color = color.withAlpha(220)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final path1 = Path()
      ..moveTo(size.width * 0.06, size.height * 0.55)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.05,
        size.width * 0.94,
        size.height * 0.35,
      );
    canvas.drawPath(path1, mainStroke);

    final subStroke = Paint()
      ..color = color.withAlpha(130)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final path2 = Path()
      ..moveTo(size.width * 0.28, size.height * 0.82)
      ..quadraticBezierTo(
        size.width * 0.58,
        size.height * 0.55,
        size.width * 0.84,
        size.height * 0.68,
      );
    canvas.drawPath(path2, subStroke);
  }

  @override
  bool shouldRepaint(covariant _SmileUnderlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _WelcomeWavesPainter extends CustomPainter {
  const _WelcomeWavesPainter({
    required this.primaryColor,
    required this.deepAccent,
    required this.isDark,
  });

  final Color primaryColor;
  final Color deepAccent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle soft arc behind top-center hero
    final topArcPaint = Paint()
      ..color = primaryColor.withAlpha(isDark ? 24 : 45)
      ..style = PaintingStyle.fill;
    final topArc = Path()
      ..moveTo(w * 0.08, 0)
      ..quadraticBezierTo(w * 0.65, h * 0.06, w * 0.88, h * 0.22)
      ..quadraticBezierTo(w * 0.45, h * 0.24, w * 0.04, h * 0.42)
      ..lineTo(0, h * 0.42)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(topArc, topArcPaint);

    // Back translucent wave across middle-lower canvas
    final backWave = Path()
      ..moveTo(0, h * 0.52)
      ..quadraticBezierTo(w * 0.28, h * 0.46, w * 0.60, h * 0.57)
      ..quadraticBezierTo(w * 0.82, h * 0.62, w, h * 0.50)
      ..lineTo(w, h * 0.70)
      ..quadraticBezierTo(w * 0.60, h * 0.77, 0, h * 0.71)
      ..close();
    canvas.drawPath(
      backWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor.withAlpha(isDark ? 55 : 85),
            primaryColor.withAlpha(isDark ? 18 : 28),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.46, w, h * 0.32)),
    );

    // Main flowing wave in the app's primary color
    final mainWave = Path()
      ..moveTo(0, h * 0.57)
      ..cubicTo(
        w * 0.28,
        h * 0.50,
        w * 0.66,
        h * 0.67,
        w,
        h * 0.55,
      )
      ..cubicTo(
        w * 0.74,
        h * 0.74,
        w * 0.32,
        h * 0.64,
        0,
        h * 0.73,
      )
      ..close();
    canvas.drawPath(
      mainWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            deepAccent.withAlpha(isDark ? 120 : 175),
            primaryColor.withAlpha(isDark ? 105 : 210),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.50, w, h * 0.25)),
    );

    // Bottom subtle corner radial glow
    final bottomGlow = Paint()
      ..color = primaryColor.withAlpha(isDark ? 20 : 48);
    canvas.drawCircle(
      Offset(w * 0.12, h * 0.96),
      math.max(w, h) * 0.28,
      bottomGlow,
    );
  }

  @override
  bool shouldRepaint(covariant _WelcomeWavesPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.deepAccent != deepAccent ||
      oldDelegate.isDark != isDark;
}
