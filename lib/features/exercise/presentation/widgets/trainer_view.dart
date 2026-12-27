import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/features/exercise/domain/entities/trainer_types.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

/// Abstraction hiding the trainer animation renderer behind a clean interface
/// so the session engine (`WorkoutSessionBloc`) never imports `lottie`.
abstract class TrainerView extends Widget {
  const TrainerView({super.key});

  String get exerciseId;
  TrainerGender get gender;
  TrainerCameraView get cameraView;
  double get clipTimeSeconds;
  double get loopDurationSeconds;
  bool get isPlaying;
  List<String> get stepTexts;
}

/// Resolves the strict asset path for a trainer Lottie file with camera view.
/// Never returns another exercise's path.
String trainerLottieAssetPath(
  TrainerGender gender,
  String exerciseId, {
  TrainerCameraView cameraView = TrainerCameraView.front,
}) {
  return 'assets/trainer/${gender.name}/${cameraView.name}/$exerciseId.json';
}

/// Resolves the strict asset path for a Blender-rendered 3D PBR sprite sheet
/// (8 horizontal square frames per loop).
String trainerSpriteAssetPath(
  TrainerGender gender,
  String exerciseId, {
  TrainerCameraView cameraView = TrainerCameraView.front,
}) {
  return 'assets/trainer_3d/${gender.name}/${cameraView.name}/$exerciseId.png';
}

sealed class _LoadedTrainerAsset {
  const _LoadedTrainerAsset();
}

final class _LoadedSpriteSheet extends _LoadedTrainerAsset {
  const _LoadedSpriteSheet(this.image, this.frameCount);
  final ui.Image image;
  final int frameCount;
}

final class _LoadedLottie extends _LoadedTrainerAsset {
  const _LoadedLottie(this.composition);
  final LottieComposition composition;
}

/// Renders the highest-realism trainer animation available for the exact
/// `(gender, cameraView, exerciseId)` tuple:
///   1. First tries Blender 5.3 PBR 3D sprite sheet (`assets/trainer_3d/...png`).
///   2. Falls back to Rust 3D vector Lottie (`assets/trainer/...json`).
///   3. Never falls back to another exercise's animation.
class LottieTrainerView extends StatefulWidget implements TrainerView {
  const LottieTrainerView({
    super.key,
    required this.exerciseId,
    required this.gender,
    this.cameraView = TrainerCameraView.front,
    required this.clipTimeSeconds,
    required this.loopDurationSeconds,
    required this.isPlaying,
    required this.stepTexts,
    this.accentColor,
    this.compact = false,
  });

  @override
  final String exerciseId;
  @override
  final TrainerGender gender;
  @override
  final TrainerCameraView cameraView;
  @override
  final double clipTimeSeconds;
  @override
  final double loopDurationSeconds;
  @override
  final bool isPlaying;
  @override
  final List<String> stepTexts;

  final Color? accentColor;
  final bool compact;

  @override
  State<LottieTrainerView> createState() => _LottieTrainerViewState();
}

class _LottieTrainerViewState extends State<LottieTrainerView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Future<_LoadedTrainerAsset?>? _assetFuture;
  String? _loadedKey;
  ui.Image? _ownedSpriteImage;

  String get _cacheKey =>
      '${widget.gender.name}/${widget.cameraView.name}/${widget.exerciseId}';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _loadCurrentAsset();
  }

  @override
  void didUpdateWidget(covariant LottieTrainerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_loadedKey != _cacheKey) {
      _loadCurrentAsset();
    }
    _syncControllerToClock();
  }

  void _disposeOwnedSprite() {
    _ownedSpriteImage?.dispose();
    _ownedSpriteImage = null;
  }

  void _loadCurrentAsset() {
    _disposeOwnedSprite();
    _loadedKey = _cacheKey;
    final spritePath = trainerSpriteAssetPath(
      widget.gender,
      widget.exerciseId,
      cameraView: widget.cameraView,
    );
    final lottiePath = trainerLottieAssetPath(
      widget.gender,
      widget.exerciseId,
      cameraView: widget.cameraView,
    );
    _assetFuture = _tryLoadBest(spritePath, lottiePath, _loadedKey!);
  }

  Future<_LoadedTrainerAsset?> _tryLoadBest(
    String spritePath,
    String lottiePath,
    String requestKey,
  ) async {
    // 1. Prefer photorealistic Blender 3D PBR sprite sheet
    try {
      final data = await rootBundle.load(spritePath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      final img = frame.image;
      if (_loadedKey != requestKey || !mounted) {
        img.dispose();
        return null;
      }
      final frameCount =
          img.height > 0 ? (img.width ~/ img.height).clamp(1, 32) : 1;
      _ownedSpriteImage = img;
      return _LoadedSpriteSheet(img, frameCount);
    } catch (_) {}

    // 2. Fallback to Rust-generated 3D Lottie
    try {
      final data = await rootBundle.load(lottiePath);
      final rawBytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      final bytes = (rawBytes.length >= 2 && rawBytes[0] == 0x1f && rawBytes[1] == 0x8b)
          ? Uint8List.fromList(gzip.decode(rawBytes))
          : rawBytes;
      final comp = await LottieComposition.fromByteData(
        ByteData.sublistView(bytes),
      );
      return _LoadedLottie(comp);
    } catch (_) {
      return null;
    }
  }

  double get _loopProgress {
    final loop =
        widget.loopDurationSeconds > 0 ? widget.loopDurationSeconds : 1.0;
    return ((widget.clipTimeSeconds % loop) / loop).clamp(0.0, 1.0);
  }

  void _syncControllerToClock() {
    _controller.value = _loopProgress;
  }

  @override
  void dispose() {
    _disposeOwnedSprite();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = widget.accentColor ??
        (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488));

    return FutureBuilder<_LoadedTrainerAsset?>(
      future: _assetFuture,
      builder: (context, snapshot) {
        final loaded = snapshot.data;

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _container(
            context,
            accent,
            const Center(child: CupertinoActivityIndicator(radius: 12)),
          );
        }

        if (loaded is _LoadedSpriteSheet) {
          final idx = ((_loopProgress * loaded.frameCount).floor())
              .clamp(0, loaded.frameCount - 1);
          return _container(
            context,
            accent,
            CustomPaint(
              painter: _SpriteFramePainter(
                image: loaded.image,
                frameIndex: idx,
                frameCount: loaded.frameCount,
              ),
              child: const SizedBox.expand(),
            ),
          );
        }

        if (loaded is _LoadedLottie) {
          _controller.duration = loaded.composition.duration;
          _syncControllerToClock();
          return _container(
            context,
            accent,
            Lottie(
              composition: loaded.composition,
              controller: _controller,
              fit: BoxFit.contain,
              animate: false,
            ),
          );
        }

        return _MissingAnimationFallback(
          exerciseId: widget.exerciseId,
          accent: accent,
          stepTexts: widget.stepTexts,
          compact: widget.compact,
        );
      },
    );
  }

  Widget _container(BuildContext context, Color accent, Widget child) {
    final isDark = context.isDarkMode;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            isDark ? const Color(0xFF132622) : const Color(0xFFEAF7F2),
            isDark ? const Color(0xFF182028) : const Color(0xFFFFFFFF),
          ],
        ),
        borderRadius: BorderRadius.circular(widget.compact ? 16 : 24),
        border: Border.all(
          color: accent.withAlpha(isDark ? 60 : 50),
        ),
        boxShadow: widget.compact ? null : context.appCardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.compact ? 16 : 24),
        child: child,
      ),
    );
  }
}

class _SpriteFramePainter extends CustomPainter {
  const _SpriteFramePainter({
    required this.image,
    required this.frameIndex,
    required this.frameCount,
  });

  final ui.Image image;
  final int frameIndex;
  final int frameCount;

  @override
  void paint(Canvas canvas, Size size) {
    final frameW = image.width / frameCount;
    final frameH = image.height.toDouble();
    final src = Rect.fromLTWH(frameIndex * frameW, 0, frameW, frameH);

    // Contain fit preserving aspect ratio
    final scale = (size.width / frameW).clamp(0.0, size.height / frameH);
    final dstW = frameW * scale;
    final dstH = frameH * scale;
    final dst = Rect.fromLTWH(
      (size.width - dstW) * 0.5,
      (size.height - dstH) * 0.5,
      dstW,
      dstH,
    );

    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _SpriteFramePainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.frameIndex != frameIndex ||
        oldDelegate.frameCount != frameCount;
  }
}

class _MissingAnimationFallback extends StatelessWidget {
  const _MissingAnimationFallback({
    required this.exerciseId,
    required this.accent,
    required this.stepTexts,
    required this.compact,
  });

  final String exerciseId;
  final Color accent;
  final List<String> stepTexts;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    if (compact) {
      return Container(
        decoration: BoxDecoration(
          color: accent.withAlpha(isDark ? 38 : 24),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withAlpha(isDark ? 65 : 48)),
        ),
        child: Center(
          child: Icon(
            CupertinoIcons.clock,
            size: 20,
            color: accent,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            isDark ? const Color(0xFF132622) : const Color(0xFFEAF7F2),
            isDark ? const Color(0xFF182028) : const Color(0xFFFFFFFF),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withAlpha(isDark ? 60 : 50)),
        boxShadow: context.appCardShadow,
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withAlpha(isDark ? 42 : 26),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.film,
                  size: 22,
                  color: accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.tr('ex_animation_coming_soon'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: context.appInk,
                ),
              ),
              if (stepTexts.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...List.generate(stepTexts.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      '${i + 1}. ${stepTexts[i]}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: context.appSlate,
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
