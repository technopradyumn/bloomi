import 'dart:async';
import 'package:bloomi/core/localization/app_localizations.dart';
import 'package:bloomi/app/di/injection.dart';
import 'package:bloomi/core/constants/app_colors.dart';
import 'package:bloomi/core/constants/app_spacing.dart';
import 'package:bloomi/core/database/app_database.dart';
import 'package:bloomi/core/widgets/bloomi_pastel_ui.dart';
import 'package:bloomi/core/widgets/mascot/mascot_state.dart';
import 'package:bloomi/core/widgets/mascot/mascot_widget.dart';
import 'package:bloomi/features/auth/domain/repositories/auth_repository.dart';
import 'package:bloomi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:bloomi/features/plan/domain/repositories/plan_repository.dart';
import 'package:bloomi/features/profile/domain/repositories/profile_repository.dart';
import 'package:bloomi/services/billing/billing_service.dart';
import 'package:drift/drift.dart' as drift;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isPremium = false;
  double? _latestWeight;
  Target? _target;
  late final Stream<UserProfile?> _profileStream;
  late final Stream<Target?> _targetsStream;
  late final Stream<BodyEntry?> _weightStream;
  late final Stream<BodyEntry?> _waistStream;
  late final Stream<BodyEntry?> _hipStream;
  StreamSubscription<bool>? _premiumSub;

  @override
  void initState() {
    super.initState();
    final profileRepo = sl<ProfileRepository>();
    _profileStream = profileRepo.watchProfile();
    _targetsStream = profileRepo.watchTargets();
    _weightStream = profileRepo.watchLatestWeight();
    _waistStream = profileRepo.watchLatestWaist();
    _hipStream = profileRepo.watchLatestHip();
    _checkPremium();
    _premiumSub = sl<BillingService>().onPremiumChanged.listen((val) {
      if (mounted) setState(() => _isPremium = val);
    });
    _loadHealthStats();
  }

  @override
  void dispose() {
    _premiumSub?.cancel();
    super.dispose();
  }

  Future<void> _checkPremium() async {
    try {
      final prem = await sl<BillingService>().isPremium();
      if (mounted) {
        setState(() {
          _isPremium = prem;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isPremium = false);
    }
  }

  Future<void> _loadHealthStats() async {
    try {
      final db = sl<AppDatabase>();
      final uid = sl<AuthRepository>().currentUserId;
      final weightEntry = await (db.select(db.bodyEntries)
            ..where((b) =>
                b.userId.equals(uid) &
                b.type.equals('weight') &
                b.deleted.equals(false))
            ..orderBy([(b) => drift.OrderingTerm.desc(b.measuredAt)])
            ..limit(1))
          .getSingleOrNull();

      final target = await sl<PlanRepository>().getTargets();

      if (mounted) {
        setState(() {
          _latestWeight = weightEntry?.value;
          _target = target;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontWeight: FontWeight.w700,
            fontSize: 24,
            color: context.appInk,
          ),
        ),
        backgroundColor: context.appBackground,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              icon: BloomiIconBadge(
                icon: CupertinoIcons.settings,
                accent: context.isDarkMode
                    ? const Color(0xFF2DD4BF)
                    : const Color(0xFF0D9488),
                size: 36,
                iconSize: 18,
                borderRadius: 12,
              ),
              tooltip: context.tr('settings'),
              onPressed: () => context.push('/settings'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<UserProfile?>(
        stream: _profileStream,
        builder: (context, profileSnapshot) {
          final profile = profileSnapshot.data;
          return StreamBuilder<Target?>(
            stream: _targetsStream,
            builder: (context, targetSnapshot) {
              final target = targetSnapshot.data ?? _target;
              return StreamBuilder<BodyEntry?>(
                stream: _weightStream,
                builder: (context, weightSnapshot) {
                  final latestWeightEntry = weightSnapshot.data;
                  return StreamBuilder<BodyEntry?>(
                    stream: _waistStream,
                    builder: (context, waistSnapshot) {
                      final waistEntry = waistSnapshot.data;
                      return StreamBuilder<BodyEntry?>(
                        stream: _hipStream,
                        builder: (context, hipSnapshot) {
                          final hipEntry = hipSnapshot.data;
                          final rawName = (profile?.name ?? user?.displayName ?? '').trim();
                          final displayName = (rawName.isEmpty || rawName.toLowerCase() == 'friend')
                              ? 'Unknown'
                              : rawName;
                          final email = user?.email ?? 'Offline Account';

                          final rawHeightCm = profile?.heightCm ?? 165.0;
                          final heightCm = (rawHeightCm.isFinite && rawHeightCm > 0) ? rawHeightCm : 165.0;
                          final rawWeight = latestWeightEntry?.value ??
                              _latestWeight ??
                              target?.targetWeightKg ??
                              65.0;
                          final weight = (rawWeight.isFinite && rawWeight > 0) ? rawWeight : 65.0;
                          final targetWeight = target?.targetWeightKg ?? 60.0;
                          final isMale = (profile?.gender?.toLowerCase() ?? '') == 'male';
                          final defaultCalories = isMale ? 2000.0 : 1700.0;
                          final calories = target?.calories ?? defaultCalories;
                          final dietType = profile?.dietType ?? 'Vegetarian';

                          final heightM = heightCm / 100.0;
                          final rawBmi = heightM > 0 ? (weight / (heightM * heightM)) : 22.0;
                          final bmi = (rawBmi.isFinite && rawBmi > 0) ? rawBmi : 22.0;

                          String bmiCategory;
                          Color bmiColor;
                          if (bmi < 18.5) {
                            bmiCategory = 'Underweight';
                            bmiColor = AppColors.sky;
                          } else if (bmi < 25.0) {
                            bmiCategory = 'Healthy weight';
                            bmiColor = AppColors.mint;
                          } else if (bmi < 30.0) {
                            bmiCategory = 'Overweight';
                            bmiColor = AppColors.peach;
                          } else {
                            bmiCategory = 'High';
                            bmiColor = Theme.of(context).colorScheme.error;
                          }

                          // Calculate Waist-to-Hip Ratio (WHR)
                          double? whr;
                          String? whrCategory;
                          Color? whrColor;
                          if (waistEntry != null &&
                              hipEntry != null &&
                              hipEntry.value > 0) {
                            whr = waistEntry.value / hipEntry.value;
                            if (isMale) {
                              if (whr < 0.90) {
                                whrCategory = 'Low Risk (Healthy)';
                                whrColor = AppColors.mint;
                              } else if (whr <= 0.95) {
                                whrCategory = 'Moderate Risk';
                                whrColor = AppColors.peach;
                              } else {
                                whrCategory = 'High Risk';
                                whrColor = Theme.of(context).colorScheme.error;
                              }
                            } else {
                              if (whr < 0.80) {
                                whrCategory = 'Low Risk (Healthy)';
                                whrColor = AppColors.mint;
                              } else if (whr <= 0.85) {
                                whrCategory = 'Moderate Risk';
                                whrColor = AppColors.peach;
                              } else {
                                whrCategory = 'High Risk';
                                whrColor = Theme.of(context).colorScheme.error;
                              }
                            }
                          }

                          final weightDateStr = latestWeightEntry != null
                              ? DateFormat('MMM d, h:mm a').format(latestWeightEntry.measuredAt)
                              : 'Target: ${targetWeight.toStringAsFixed(1)} kg';

                          final waistDateStr = waistEntry != null
                              ? DateFormat('MMM d, h:mm a').format(waistEntry.measuredAt)
                              : 'Not logged yet';

                          final hipDateStr = hipEntry != null
                              ? DateFormat('MMM d, h:mm a').format(hipEntry.measuredAt)
                              : 'Not logged yet';

                          return ListView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.md,
                            ),
                            children: [
                              // User Identity Card
                              _buildUserHeaderCard(
                                displayName: displayName,
                                email: email,
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Premium Banner
                              if (!_isPremium) ...[
                                _buildPremiumBanner(),
                                const SizedBox(height: AppSpacing.md),
                              ],

                              // Health & Body Snapshot Header
                              const BloomiSectionHeader(
                                title: 'Health & Body Overview',
                                icon: CupertinoIcons.heart_fill,
                                accentLight: Color(0xFF0D9488),
                                accentDark: Color(0xFF2DD4BF),
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              Row(
                                children: [
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Weight',
                                      value: _isPremium ? '${weight.toStringAsFixed(1)} kg' : 'Premium',
                                      subtitle: _isPremium ? weightDateStr : 'Unlock weight tracking',
                                      icon: _isPremium ? CupertinoIcons.gauge : CupertinoIcons.lock_fill,
                                      color: AppColors.mint,
                                      isLocked: !_isPremium,
                                      onTap: () => context.push(_isPremium ? '/health/weight' : '/settings/premium'),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Live BMI',
                                      value: _isPremium ? bmi.toStringAsFixed(1) : 'Premium',
                                      subtitle: _isPremium ? bmiCategory : 'Unlock BMI insights',
                                      icon: _isPremium ? CupertinoIcons.waveform_path_ecg : CupertinoIcons.lock_fill,
                                      color: AppColors.lilac,
                                      badgeColor: _isPremium ? bmiColor : null,
                                      isLocked: !_isPremium,
                                      onTap: () => context.push(_isPremium ? '/profile/edit-body' : '/settings/premium'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              // Waist & Hip Measurements
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Waist',
                                      value: !_isPremium
                                          ? 'Premium'
                                          : (waistEntry != null
                                                ? '${waistEntry.value.toStringAsFixed(1)} ${waistEntry.unit}'
                                                : '-- cm'),
                                      subtitle: _isPremium ? waistDateStr : 'Unlock body log',
                                      icon: _isPremium ? CupertinoIcons.chart_bar_alt_fill : CupertinoIcons.lock_fill,
                                      color: AppColors.sky,
                                      isLocked: !_isPremium,
                                      onTap: () => context.push(
                                        _isPremium
                                            ? '/health/manual-body?type=circumference'
                                            : '/settings/premium',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Hip',
                                      value: !_isPremium
                                          ? 'Premium'
                                          : (hipEntry != null
                                                ? '${hipEntry.value.toStringAsFixed(1)} ${hipEntry.unit}'
                                                : '-- cm'),
                                      subtitle: _isPremium ? hipDateStr : 'Unlock body log',
                                      icon: _isPremium ? CupertinoIcons.chart_bar_circle : CupertinoIcons.lock_fill,
                                      color: AppColors.butter,
                                      isLocked: !_isPremium,
                                      onTap: () => context.push(
                                        _isPremium
                                            ? '/health/manual-body?type=circumference'
                                            : '/settings/premium',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              // Waist-to-Hip Ratio (WHR) Card
                              if (_isPremium && whr != null) ...[
                                InkWell(
                                  onTap: () => context.push('/health/manual-body?type=circumference'),
                                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                                  child: Container(
                                    padding: const EdgeInsets.all(AppSpacing.md),
                                    decoration: BoxDecoration(
                                      color: Color.alphaBlend(AppColors.mint.withAlpha(45), context.appSurface),
                                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                                      border: Border.all(color: AppColors.mint, width: 1.5),
                                      boxShadow: context.appCardShadow,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: context.appSurface,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Icon(CupertinoIcons.arrow_up_down_circle_fill, color: AppColors.mintDark, size: 22),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Waist-to-Hip Ratio (WHR)',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: context.appSlate,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Row(
                                                children: [
                                                  Text(
                                                    whr.toStringAsFixed(2),
                                                    style: TextStyle(
                                                      fontFamily: 'Baloo 2',
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 18,
                                                      color: context.appInk,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Flexible(
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: whrColor?.withAlpha(50) ?? Colors.transparent,
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(color: whrColor ?? Colors.transparent),
                                                      ),
                                                      child: Text(
                                                        whrCategory ?? '',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w700,
                                                          color: whrColor ?? context.appInk,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(CupertinoIcons.chevron_right, color: context.appSlate, size: 16),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],

                              Row(
                                children: [
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Daily Calories',
                                      value: '${calories.round()} kcal',
                                      subtitle: 'Target intake',
                                      icon: CupertinoIcons.flame_fill,
                                      color: AppColors.peach,
                                      onTap: () => context.push('/plan/goals'),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: _buildHealthCard(
                                      title: 'Diet & Food',
                                      value: dietType,
                                      subtitle: '${heightCm.round()} cm height',
                                      icon: CupertinoIcons.cart_fill,
                                      color: AppColors.butter,
                                      onTap: () => context.push('/profile/edit-lifestyle'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // DATA LOGS & HISTORY (Direct log entries access)
                              const BloomiSectionHeader(
                                title: 'My Tracked Data & Logs',
                                icon: CupertinoIcons.clock_fill,
                                accentLight: Color(0xFF0284C7),
                                accentDark: Color(0xFF38BDF8),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Open your personal history, view detailed records & log entries directly.',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.appSlate),
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              // 1. Food Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.bag_fill,
                                color: AppColors.mint,
                                title: 'Food & Meals Log',
                                subtitle: 'Breakfast, lunch, dinner & daily macro nutrition',
                                trailingLabel: 'Food Diary',
                                onTap: () => context.go('/food'),
                              ),

                              // 2. Water Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.drop_fill,
                                color: AppColors.sky,
                                title: 'Water & Hydration Tracker',
                                subtitle: 'Logged water glasses, volume & daily target',
                                trailingLabel: 'Water Log',
                                onTap: () => context.go('/food/water'),
                              ),

                              // 3. Weight & Body Metrics Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.gauge,
                                color: AppColors.butter,
                                title: 'Weight & Body Composition',
                                subtitle: 'Weigh-in logs, BMI timeline & progress charts',
                                trailingLabel: 'Weight Log',
                                isLocked: !_isPremium,
                                onTap: () => _isPremium
                                    ? context.go('/health/weight')
                                    : context.push('/settings/premium'),
                              ),

                              // 4. Waist, Hip & Body Measurements Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.chart_bar_alt_fill,
                                color: AppColors.mint,
                                title: 'Waist, Hip & Body Values',
                                subtitle: 'Circumference, blood pressure, glucose & temperature',
                                trailingLabel: 'Body Log',
                                isLocked: !_isPremium,
                                onTap: () => _isPremium
                                    ? context.go('/health/manual-body?type=circumference')
                                    : context.push('/settings/premium'),
                              ),

                              // 5. Sleep Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.moon_fill,
                                color: AppColors.lilac,
                                title: 'Sleep & Night Recovery',
                                subtitle: 'Sleep duration, quality score & rest metrics',
                                trailingLabel: 'Sleep Log',
                                isLocked: !_isPremium,
                                onTap: () => _isPremium
                                    ? context.go('/health/sleep')
                                    : context.push('/settings/premium'),
                              ),

                              // 6. Activity & Workouts Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.flame_fill,
                                color: AppColors.peach,
                                title: 'Workouts & Activity Log',
                                subtitle: 'Exercise duration, intensity & active calorie burn',
                                trailingLabel: 'Workouts',
                                isLocked: !_isPremium,
                                onTap: () => context.push(_isPremium ? '/health/workout' : '/settings/premium'),
                              ),

                              // 7. Surroundings Log
                              _buildDataLogCard(
                                icon: CupertinoIcons.sun_max_fill,
                                color: AppColors.sky,
                                title: 'Surroundings & Air Quality',
                                subtitle: 'Local AQI, UV index & weather hydration tips',
                                trailingLabel: 'Environment',
                                onTap: () => context.go('/surroundings'),
                              ),

                              const SizedBox(height: AppSpacing.xxl),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildUserHeaderCard({
    required String displayName,
    required String email,
  }) {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isPremium
              ? (isDark
                  ? const [Color(0xFF352815), Color(0xFF1E2228)]
                  : const [Color(0xFFFFF8E6), Color(0xFFFFFFFF)])
              : (isDark
                  ? const [Color(0xFF152924), Color(0xFF182430)]
                  : const [Color(0xFFEAF7F2), Color(0xFFECF6FD)]),
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: context.appCardShadow,
        border: Border.all(
          color: _isPremium
              ? const Color(0xFFF59E0B).withAlpha(150)
              : (isDark
                  ? AppColors.darkMint.withAlpha(60)
                  : AppColors.mint.withAlpha(110)),
          width: _isPremium ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Color.alphaBlend(
                      (_isPremium ? const Color(0xFFF59E0B) : AppColors.mint)
                          .withAlpha(56),
                      context.appSurface,
                    ),
                    child: const MascotWidget(
                      state: MascotState.happy,
                      size: 52,
                    ),
                  ),
                  if (_isPremium)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.appSurface,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.star_fill,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Baloo 2',
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                              color: context.appInk,
                            ),
                          ),
                        ),
                        if (_isPremium) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      email,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.appSlate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        await context.push('/settings/premium');
                        await _checkPremium();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _isPremium
                              ? (isDark
                                    ? const Color(0xFFF59E0B).withAlpha(45)
                                    : const Color(0xFFFEF3C7))
                              : Color.alphaBlend(
                                  AppColors.mint.withAlpha(51),
                                  context.appSurface,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: _isPremium
                              ? Border.all(
                                  color: const Color(0xFFF59E0B).withAlpha(160),
                                )
                              : null,
                        ),
                        child: Text(
                          _isPremium
                              ? '👑 Bloomi Premium'
                              : '🌸 Bloomi Member',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _isPremium
                                ? (isDark
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFF92400E))
                                : (isDark
                                      ? AppColors.darkMint
                                      : AppColors.mintDark),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(AppColors.mint.withAlpha(51), context.appSurface),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(CupertinoIcons.pencil, color: context.appInk, size: 18),
                ),
                tooltip: context.tr('profile_edit'),
                onPressed: () async {
                  await context.push('/profile/edit');
                  await _loadHealthStats();
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Color.alphaBlend(context.appBorderColor.withAlpha(102), context.appSurface),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Text('🌸', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Keep blooming, $displayName! Track each metric daily for optimal wellness.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.appInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    Color? badgeColor,
    bool isLocked = false,
    required VoidCallback onTap,
  }) {
    final isDark = context.isDarkMode;
    final iconBg = Color.alphaBlend(
      color.withAlpha(isDark ? 48 : 85),
      context.appSurface,
    );

    return Material(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? context.appBorderColor
                  : color.withAlpha(110),
              width: 1,
            ),
            boxShadow: context.appCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: context.appInk, size: 17),
                  ),
                  if (isLocked)
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: context.appBackground,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.appBorderColor),
                      ),
                      child: Icon(
                        CupertinoIcons.lock_fill,
                        size: 11,
                        color: context.appSlate,
                      ),
                    )
                  else if (badgeColor != null)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.appSlate,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Baloo 2',
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  height: 1.1,
                  color: isLocked ? context.appSlate : context.appInk,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.appSlate,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataLogCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String trailingLabel,
    bool isLocked = false,
    required VoidCallback onTap,
  }) {
    final isDark = context.isDarkMode;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: context.appCardShadow,
        border: Border.all(color: context.appBorderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      color.withAlpha(isDark ? 48 : 78),
                      context.appSurface,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: context.appInk, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: context.appInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.appSlate,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isLocked)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.appBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.appBorderColor),
                    ),
                    child: Icon(
                      CupertinoIcons.lock_fill,
                      size: 13,
                      color: context.appSlate,
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        color.withAlpha(isDark ? 45 : 65),
                        context.appSurface,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      trailingLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.appInk,
                      ),
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: context.appSlate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumBanner() {
    return InkWell(
      onTap: () async {
        await context.push('/settings/premium');
        await _checkPremium();
      },
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Color.alphaBlend(AppColors.butter.withAlpha(89), context.appSurface),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: AppColors.butter, width: 1.5),
        ),
        child: Row(
          children: [
            const Text('👑', style: TextStyle(fontSize: 26)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unlock Bloomi Premium',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: context.appInk,
                    ),
                  ),
                  Text(
                    'AI Coach, comprehensive home widgets & cloud backup',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.appSlate),
                  ),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, color: context.appInk),
          ],
        ),
      ),
    );
  }
}
