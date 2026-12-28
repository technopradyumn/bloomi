import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/localization/app_languages.dart';
import 'package:bloomi/core/services/country_detection_service.dart';
import 'package:bloomi/core/widgets/pill_button.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloomi/features/onboarding/presentation/pages/onboarding_language_page.dart';
import 'package:bloomi/features/onboarding/presentation/widgets/onboarding_animated_scenes.dart';
import 'package:bloomi/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class IntroSlidesPage extends StatefulWidget {
  const IntroSlidesPage({super.key, this.onNext, this.onBack});

  final VoidCallback? onNext;
  final VoidCallback? onBack;

  @override
  State<IntroSlidesPage> createState() => _IntroSlidesPageState();
}

class _IntroSlidesPageState extends State<IntroSlidesPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<_SlideData> _slides = const [
    _SlideData(
      title: 'Real Portions You Understand',
      description:
          'Track your meals in everyday household measures: roti, katori, bowl, glass, or grams. No confusing guesswork.',
      sceneType: OnboardingSceneType.meals,
      cardColor: AppColors.mint,
    ),
    _SlideData(
      title: 'Move, Sync & Feel Energized',
      description:
          'Track your steps, sleep, heart rate, and workouts smoothly with live progress on your Home screen and widgets.',
      sceneType: OnboardingSceneType.active,
      cardColor: AppColors.sky,
    ),
    _SlideData(
      title: 'Gentle, Shame-Free Guidance',
      description:
          'No harsh red alarms or restrictive crash diets. Bloomi encourages you every step of the way with a kind daily plan.',
      sceneType: OnboardingSceneType.thrive,
      cardColor: AppColors.butter,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      if (widget.onNext != null) {
        widget.onNext!();
      } else {
        context.go('/onboarding/about-you');
      }
    }
  }

  void _goToLogin() {
    context.read<AuthBloc>().add(const AuthSignOutRequested());
    context.go('/sign-in');
  }

  void _handleBack() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      if (widget.onBack != null) {
        widget.onBack!();
      } else {
        _goToLogin();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: context.appBackground,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(CupertinoIcons.arrow_left, color: context.appInk),
            onPressed: _handleBack,
          ),
          actions: [
            BlocBuilder<SettingsBloc, SettingsState>(
              builder: (context, state) {
                final langCode = state is SettingsLoaded ? state.language : 'en';
                final detectedCountry = CountryDetectionService.getCachedOrInitialCountry();
                final lang = AppLanguage.supportedLanguages.firstWhere(
                  (l) => l.code.toLowerCase() == langCode.toLowerCase(),
                  orElse: () => AppLanguage(
                    code: langCode,
                    name: langCode,
                    nativeName: langCode,
                    region: '',
                    badge: langCode.toUpperCase(),
                  ),
                );

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: () => OnboardingLanguagePage.showLanguageSheet(context),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: context.appBorderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(detectedCountry.flag, style: const TextStyle(fontSize: 14)),
                              const SizedBox(width: 4),
                              Text(
                                lang.badge,
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: context.appInk,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(CupertinoIcons.chevron_down, size: 12, color: context.appSlate),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            TextButton(
              onPressed: () {
                if (widget.onNext != null) {
                  widget.onNext!();
                } else {
                  context.go('/onboarding/about-you');
                }
              },
              child: Text(
                'Skip',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: context.appSlate,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        body: SafeArea(
          maintainBottomViewPadding: true,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenSide,
                        AppSpacing.xs,
                        AppSpacing.screenSide,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: slide.cardColor.withAlpha(context.isDarkMode ? 80 : 120),
                                ),
                                boxShadow: context.appCardShadow,
                              ),
                              child: OnboardingAnimatedScene(
                                sceneType: slide.sceneType,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontWeight: FontWeight.w700,
                              fontSize: 27,
                              color: context.appInk,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: context.appSlate,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screenSide),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _slides.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentIndex == index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentIndex == index
                                ? AppColors.mint
                                : context.appDivider,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PillButton(
                      label: _currentIndex == _slides.length - 1
                          ? 'Get Started'
                          : 'Continue',
                      icon: CupertinoIcons.arrow_right,
                      fullWidth: true,
                      height: 54,
                      onPressed: _onNext,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.title,
    required this.description,
    required this.sceneType,
    required this.cardColor,
  });

  final String title;
  final String description;
  final OnboardingSceneType sceneType;
  final Color cardColor;
}
